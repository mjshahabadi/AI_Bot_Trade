# Confirm the test App installation sees only the sandbox repository.
# Prints ids and repository names. Does not print keys or tokens.
$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$openssl = "C:\Program Files\Git\usr\bin\openssl.exe"
$evidence = "C:\Project\ai_bot_trade_inf017\artifacts\issue-17\run-20261129-inf002-gate-01-sbx"
$secretDir = "C:\Project\ai_bot_trade_gate_sbx_secrets"
$utf8 = New-Object System.Text.UTF8Encoding $false
$app = Get-Content (Join-Path $secretDir "app_private.json") -Raw | ConvertFrom-Json
$pemPath = Join-Path $secretDir "app.pem"
[System.IO.File]::WriteAllText($pemPath, ($app.pem -replace "`r`n","`n").Trim() + "`n", $utf8)
function Convert-Base64Url([byte[]]$Bytes) {
    return ([Convert]::ToBase64String($Bytes)).TrimEnd("=").Replace("+","-").Replace("/","_")
}
function New-AppJwt([string]$AppId) {
    $now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $header = Convert-Base64Url ([Text.Encoding]::UTF8.GetBytes('{"alg":"RS256","typ":"JWT"}'))
    $payloadJson = '{"iat":' + ($now - 60) + ',"exp":' + ($now + 480) + ',"iss":"' + $AppId + '"}'
    $payload = Convert-Base64Url ([Text.Encoding]::UTF8.GetBytes($payloadJson))
    $data = "$header.$payload"
    $dataFile = Join-Path $secretDir "jwt_data.txt"
    $sigFile = Join-Path $secretDir "jwt_sig.bin"
    [System.IO.File]::WriteAllText($dataFile, $data, $utf8)
    & $openssl dgst -sha256 -sign $pemPath -out $sigFile $dataFile | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "openssl sign failed" }
    $sig = Convert-Base64Url ([System.IO.File]::ReadAllBytes($sigFile))
    Remove-Item $dataFile, $sigFile -Force
    return "$data.$sig"
}
function Invoke-Rest([string]$Method, [string]$Url, [string]$Bearer, [string]$Body) {
    $req = [System.Net.HttpWebRequest]::Create($Url)
    $req.Method = $Method
    $req.Accept = "application/vnd.github+json"
    $req.UserAgent = "ai-bot-trade-sbx-probe"
    $req.Headers.Add("Authorization", "Bearer $Bearer")
    $req.Headers.Add("X-GitHub-Api-Version", "2022-11-28")
    if (-not [string]::IsNullOrEmpty($Body)) {
        $bytes = $utf8.GetBytes($Body)
        $req.ContentType = "application/json"
        $req.ContentLength = $bytes.Length
        $stream = $req.GetRequestStream()
        $stream.Write($bytes, 0, $bytes.Length)
        $stream.Close()
    } elseif ($Method -eq "POST" -or $Method -eq "PUT" -or $Method -eq "PATCH" -or $Method -eq "DELETE") {
        $req.ContentLength = 0
    }
    $resp = $null
    try { $resp = $req.GetResponse() } catch [System.Net.WebException] { $resp = $_.Exception.Response }
    if ($null -eq $resp) { throw "no response $Method $Url" }
    $code = [int]$resp.StatusCode
    $reader = New-Object System.IO.StreamReader($resp.GetResponseStream())
    $text = $reader.ReadToEnd()
    $reader.Close(); $resp.Close()
    return @{ code = $code; body = $text }
}
$installId = 187168444
$jwt = New-AppJwt ([string]$app.id)
$inst = Invoke-Rest "GET" "https://api.github.com/app/installations/$installId" $jwt $null
[System.IO.File]::WriteAllText((Join-Path $evidence "raw\installation_get.json"), $inst.body, $utf8)
if ($inst.code -ne 200) { Write-Output "INSTALL_GET=$($inst.code)"; exit 2 }
$instObj = $inst.body | ConvertFrom-Json
Write-Output ("selection=" + $instObj.repository_selection + " target=" + $instObj.target_type + " account=" + $instObj.account.login)
if ($instObj.repository_selection -ne "selected") {
    $del = Invoke-Rest "DELETE" "https://api.github.com/app/installations/$installId" $jwt $null
    Write-Output "UNINSTALL_ALL selection=$($instObj.repository_selection) delete=$($del.code)"
    exit 3
}
$tokenResp = Invoke-Rest "POST" "https://api.github.com/app/installations/$installId/access_tokens" $jwt ""
if ($tokenResp.code -ne 201) { Write-Output "TOKEN=$($tokenResp.code)"; exit 4 }
$tokenObj = $tokenResp.body | ConvertFrom-Json
$redactedToken = [ordered]@{
    expires_at = $tokenObj.expires_at
    permissions = $tokenObj.permissions
    repository_selection = $tokenObj.repository_selection
}
[System.IO.File]::WriteAllText((Join-Path $evidence "raw\installation_token_redacted.json"), ($redactedToken | ConvertTo-Json -Depth 5), $utf8)
[System.IO.File]::WriteAllText((Join-Path $secretDir "installation_token.json"), (@{ token = $tokenObj.token; expires_at = $tokenObj.expires_at } | ConvertTo-Json), $utf8)
$repos = Invoke-Rest "GET" "https://api.github.com/installation/repositories?per_page=100" $tokenObj.token $null
if ($repos.code -ne 200) { Write-Output "REPOS=$($repos.code)"; exit 5 }
$repoObj = $repos.body | ConvertFrom-Json
$names = @($repoObj.repositories | ForEach-Object { "{0}:{1}" -f $_.id, $_.full_name })
[System.IO.File]::WriteAllText((Join-Path $evidence "raw\installation_repositories.txt"), (($names -join "`n") + "`n"), $utf8)
$ids = @($repoObj.repositories | ForEach-Object { [string]$_.id })
$onlySandbox = ($ids.Count -eq 1 -and $ids[0] -eq "1476762352")
Write-Output ("repo_count=" + $ids.Count + " repos=" + ($names -join ",") + " only_sandbox=" + $onlySandbox)
if (-not $onlySandbox) {
    $del = Invoke-Rest "DELETE" "https://api.github.com/app/installations/$installId" $jwt $null
    Write-Output "UNINSTALL_EXTRA delete=$($del.code)"
    exit 6
}
Write-Output "INSTALL_ISOLATED=PASS app=$($app.id) installation=$installId"
exit 0
