# Read installation metadata with the App JWT only. Does not mint an installation token.
$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$openssl = "C:\Program Files\Git\usr\bin\openssl.exe"
$gh = "C:\Program Files\GitHub CLI\gh.exe"
$evidence = "C:\Project\ai_bot_trade_inf017\artifacts\issue-17\run-20261129-inf002-gate-01-sbx"
$secretDir = "C:\Project\ai_bot_trade_gate_sbx_secrets"
$utf8 = New-Object System.Text.UTF8Encoding $false
$app = Get-Content (Join-Path $secretDir "app_private.json") -Raw | ConvertFrom-Json
$pemPath = Join-Path $secretDir "app.pem"
[System.IO.File]::WriteAllText($pemPath, ($app.pem -replace "`r`n","`n").Trim() + "`n", $utf8)
function Convert-Base64Url([byte[]]$Bytes) {
    return ([Convert]::ToBase64String($Bytes)).TrimEnd("=").Replace("+","-").Replace("/","_")
}
$now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
$header = Convert-Base64Url ([Text.Encoding]::UTF8.GetBytes('{"alg":"RS256","typ":"JWT"}'))
$payload = Convert-Base64Url ([Text.Encoding]::UTF8.GetBytes(('{"iat":' + ($now - 60) + ',"exp":' + ($now + 480) + ',"iss":"' + $app.id + '"}')))
$data = "$header.$payload"
$dataFile = Join-Path $secretDir "jwt_data.txt"
$sigFile = Join-Path $secretDir "jwt_sig.bin"
[System.IO.File]::WriteAllText($dataFile, $data, $utf8)
& $openssl dgst -sha256 -sign $pemPath -out $sigFile $dataFile | Out-Null
if ($LASTEXITCODE -ne 0) { throw "openssl sign failed" }
$jwt = "$data." + (Convert-Base64Url ([System.IO.File]::ReadAllBytes($sigFile)))
Remove-Item $dataFile, $sigFile -Force
$req = [System.Net.HttpWebRequest]::Create("https://api.github.com/app/installations?per_page=100")
$req.Method = "GET"
$req.Accept = "application/vnd.github+json"
$req.UserAgent = "ai-bot-trade-sbx-probe"
$req.Headers.Add("Authorization", "Bearer $jwt")
$req.Headers.Add("X-GitHub-Api-Version", "2022-11-28")
$resp = $null
try { $resp = $req.GetResponse() } catch [System.Net.WebException] { $resp = $_.Exception.Response }
$code = [int]$resp.StatusCode
$reader = New-Object System.IO.StreamReader($resp.GetResponseStream())
$text = $reader.ReadToEnd()
$reader.Close(); $resp.Close()
[System.IO.File]::WriteAllText((Join-Path $evidence "raw\installations_jwt.json"), $text, $utf8)
Write-Output "HTTP=$code"
if ($code -ne 200) { exit 2 }
$items = @($text | ConvertFrom-Json)
if ($text.Trim() -eq "[]" -or $null -eq ($text | ConvertFrom-Json)) { Write-Output "COUNT=0"; exit 0 }
foreach ($item in @($text | ConvertFrom-Json)) {
    Write-Output ("id={0} app_id={1} selection={2} account={3} target={4}" -f $item.id, $item.app_id, $item.repository_selection, $item.account.login, $item.target_type)
}
exit 0
