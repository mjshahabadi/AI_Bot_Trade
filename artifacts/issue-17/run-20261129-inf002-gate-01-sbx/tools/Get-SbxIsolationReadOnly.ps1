# Authenticated read-only installation discovery. Never calls access_tokens.
$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$openssl = "C:\Program Files\Git\usr\bin\openssl.exe"
$gh = "C:\Program Files\GitHub CLI\gh.exe"
$evidence = "C:\Project\ai_bot_trade_inf017\artifacts\issue-17\run-20261129-inf002-gate-01-sbx"
$out = Join-Path $evidence "raw\isolation-discovery"
$secretDir = "C:\Project\ai_bot_trade_gate_sbx_secrets"
$utf8 = New-Object System.Text.UTF8Encoding $false
New-Item -ItemType Directory -Force -Path $out | Out-Null
$app = Get-Content (Join-Path $secretDir "app_private.json") -Raw | ConvertFrom-Json
$pemPath = Join-Path $secretDir "app.pem"
[System.IO.File]::WriteAllText($pemPath, ($app.pem -replace "`r`n","`n").Trim() + "`n", $utf8)
function Convert-Base64Url([byte[]]$Bytes) {
    return ([Convert]::ToBase64String($Bytes)).TrimEnd("=").Replace("+","-").Replace("/","_")
}
function Redact-Json([string]$Text) {
    if ([string]::IsNullOrWhiteSpace($Text)) { return $Text }
    try { $obj = $Text | ConvertFrom-Json } catch { return "NON_JSON" }
    foreach ($name in @("pem","private_key","client_secret","webhook_secret","token","access_token")) {
        if ($obj.PSObject.Properties.Name -contains $name) { $obj.PSObject.Properties.Remove($name) }
    }
    return ($obj | ConvertTo-Json -Depth 6)
}
function Invoke-Jwt([string]$Method, [string]$Url) {
    $now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $header = Convert-Base64Url ([Text.Encoding]::UTF8.GetBytes('{"alg":"RS256","typ":"JWT"}'))
    $payload = Convert-Base64Url ([Text.Encoding]::UTF8.GetBytes(('{"iat":' + ($now - 60) + ',"exp":' + ($now + 300) + ',"iss":"' + $app.id + '"}')))
    $data = "$header.$payload"
    $dataFile = Join-Path $secretDir "jwt_data.txt"
    $sigFile = Join-Path $secretDir "jwt_sig.bin"
    [System.IO.File]::WriteAllText($dataFile, $data, $utf8)
    & $openssl dgst -sha256 -sign $pemPath -out $sigFile $dataFile | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "openssl sign failed" }
    $jwt = "$data." + (Convert-Base64Url ([System.IO.File]::ReadAllBytes($sigFile)))
    Remove-Item $dataFile, $sigFile -Force
    $req = [System.Net.HttpWebRequest]::Create($Url)
    $req.Method = $Method
    $req.Accept = "application/vnd.github+json"
    $req.UserAgent = "ai-bot-trade-sbx-readonly"
    $req.Headers.Add("Authorization", "Bearer $jwt")
    $req.Headers.Add("X-GitHub-Api-Version", "2022-11-28")
    if ($Method -ne "GET") { throw "only GET is allowed in this discovery" }
    $resp = $null
    try { $resp = $req.GetResponse() } catch [System.Net.WebException] { $resp = $_.Exception.Response }
    if ($null -eq $resp) { return @{ code = 0; body = "" } }
    $code = [int]$resp.StatusCode
    $reader = New-Object System.IO.StreamReader($resp.GetResponseStream())
    $text = $reader.ReadToEnd()
    $reader.Close(); $resp.Close()
    return @{ code = $code; body = $text }
}
function Save-Call([string]$Name, $Response) {
    $body = Redact-Json $Response.body
    [System.IO.File]::WriteAllText((Join-Path $out "$Name.txt"), ("HTTP $($Response.code)`n$body`n"), $utf8)
    Write-Output "$Name HTTP=$($Response.code)"
}
$appResp = Invoke-Jwt "GET" "https://api.github.com/app"
Save-Call "app" $appResp
$inst = Invoke-Jwt "GET" "https://api.github.com/app/installations?per_page=100"
Save-Call "installations" $inst
$hook = Invoke-Jwt "GET" "https://api.github.com/app/hook"
Save-Call "hook" $hook
$ids = @()
if ($inst.code -eq 200 -and $inst.body.Trim() -ne "[]") {
    foreach ($item in @($inst.body | ConvertFrom-Json)) {
        $ids += [string]$item.id
        $one = Invoke-Jwt "GET" "https://api.github.com/app/installations/$($item.id)"
        Save-Call "installation-$($item.id)" $one
        $repos = Invoke-Jwt "GET" "https://api.github.com/app/installations/$($item.id)/repositories"
        Save-Call "jwt-repos-$($item.id)" $repos
    }
}
Write-Output ("installation_ids=" + ($(if ($ids.Count) { $ids -join "," } else { "none" })))
$userInst = & $gh api -i user/installations 2>&1 | Out-String
[System.IO.File]::WriteAllText((Join-Path $out "user_installations.http.txt"), $userInst, $utf8)
Write-Output "user_installations_captured=yes"
foreach ($id in $ids) {
    $userRepos = & $gh api -i "user/installations/$id/repositories?per_page=100" 2>&1 | Out-String
    [System.IO.File]::WriteAllText((Join-Path $out "user_repos_$id.http.txt"), $userRepos, $utf8)
    $status = "unknown"
    $m = [regex]::Match($userRepos, "HTTP/\S+\s+(\d+)")
    if ($m.Success) { $status = $m.Groups[1].Value }
    Write-Output "user_repos_$id HTTP=$status"
}
$prod = & $gh api repos/mjshahabadi/AI_Bot_Trade/commits/main --jq ".sha"
$rules = & $gh api repos/mjshahabadi/AI_Bot_Trade/rulesets --jq "length"
[System.IO.File]::WriteAllText((Join-Path $out "production.txt"), ("sha=$($prod.Trim())`nrulesets=$($rules.Trim())`n"), $utf8)
Write-Output "production_sha=$($prod.Trim()) rulesets=$($rules.Trim())"
Write-Output "token_issued=false"
exit 0
