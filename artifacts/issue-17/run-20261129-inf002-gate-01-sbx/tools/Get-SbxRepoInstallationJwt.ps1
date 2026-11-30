# JWT repository-installation lookups only. No access_tokens call.
$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$openssl = "C:\Program Files\Git\usr\bin\openssl.exe"
$gh = "C:\Program Files\GitHub CLI\gh.exe"
$evidence = "C:\Project\ai_bot_trade_inf017\artifacts\issue-17\run-20261129-inf002-gate-01-sbx"
$out = Join-Path $evidence "raw\recovery-jwt"
$secretDir = "C:\Project\ai_bot_trade_gate_sbx_secrets"
$utf8 = New-Object System.Text.UTF8Encoding $false
New-Item -ItemType Directory -Force -Path $out | Out-Null
$app = Get-Content (Join-Path $secretDir "app_private.json") -Raw | ConvertFrom-Json
$pemPath = Join-Path $secretDir "app.pem"
if (-not (Test-Path $pemPath)) {
    [System.IO.File]::WriteAllText($pemPath, ($app.pem -replace "`r`n","`n").Trim() + "`n", $utf8)
}
function Convert-Base64Url([byte[]]$Bytes) {
    return ([Convert]::ToBase64String($Bytes)).TrimEnd("=").Replace("+","-").Replace("/","_")
}
function Invoke-JwtGet([string]$Url) {
    $now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $header = Convert-Base64Url ([Text.Encoding]::UTF8.GetBytes('{"alg":"RS256","typ":"JWT"}'))
    $payload = Convert-Base64Url ([Text.Encoding]::UTF8.GetBytes(('{"iat":' + ($now - 60) + ',"exp":' + ($now + 240) + ',"iss":"5979469"}')))
    $data = "$header.$payload"
    $dataFile = Join-Path $secretDir "jwt_data.txt"
    $sigFile = Join-Path $secretDir "jwt_sig.bin"
    [System.IO.File]::WriteAllText($dataFile, $data, $utf8)
    & $openssl dgst -sha256 -sign $pemPath -out $sigFile $dataFile | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "openssl sign failed" }
    $jwt = "$data." + (Convert-Base64Url ([System.IO.File]::ReadAllBytes($sigFile)))
    Remove-Item $dataFile, $sigFile -Force
    $req = [System.Net.HttpWebRequest]::Create($Url)
    $req.Method = "GET"
    $req.Accept = "application/vnd.github+json"
    $req.UserAgent = "ai-bot-trade-sbx-jwt-lookup"
    $req.Headers.Add("Authorization", "Bearer $jwt")
    $req.Headers.Add("X-GitHub-Api-Version", "2022-11-28")
    $resp = $null
    try { $resp = $req.GetResponse() } catch [System.Net.WebException] { $resp = $_.Exception.Response }
    if ($null -eq $resp) { return @{ code = 0; body = "" } }
    $code = [int]$resp.StatusCode
    $reader = New-Object System.IO.StreamReader($resp.GetResponseStream())
    $text = $reader.ReadToEnd()
    $reader.Close(); $resp.Close()
    return @{ code = $code; body = $text }
}
function Save-Lookup([string]$LookupName, $Response) {
    $body = $Response.body
    if (-not [string]::IsNullOrWhiteSpace($body) -and $body.TrimStart().StartsWith("{")) {
        $obj = $body | ConvertFrom-Json
        foreach ($secretField in @("pem","private_key","client_secret","webhook_secret","token","access_token")) {
            if ($obj.PSObject.Properties.Name -contains $secretField) { $obj.PSObject.Properties.Remove($secretField) }
        }
        $body = $obj | ConvertTo-Json -Depth 8
    }
    [System.IO.File]::WriteAllText((Join-Path $out "$LookupName.txt"), ("HTTP $($Response.code)`n$body`n"), $utf8)
    Write-Output "$LookupName HTTP=$($Response.code)"
}
Save-Lookup "app" (Invoke-JwtGet "https://api.github.com/app")
Save-Lookup "installations" (Invoke-JwtGet "https://api.github.com/app/installations?per_page=100")
Save-Lookup "sandbox-installation" (Invoke-JwtGet "https://api.github.com/repos/mjshahabadi/AI_Bot_Trade_Gate_Sandbox/installation")
Save-Lookup "production-installation" (Invoke-JwtGet "https://api.github.com/repos/mjshahabadi/AI_Bot_Trade/installation")
$sha = (& $gh api repos/mjshahabadi/AI_Bot_Trade/commits/main --jq ".sha").Trim()
$rules = (& $gh api repos/mjshahabadi/AI_Bot_Trade/rulesets --jq "length").Trim()
[System.IO.File]::WriteAllText((Join-Path $out "production-owner-read.txt"), "sha=$sha`nrulesets=$rules`nutc=$([DateTime]::UtcNow.ToString('o'))`nactor=owner-oauth-not-app`n", $utf8)
Write-Output "production_sha=$sha rulesets=$rules token_issued=false"
exit 0
