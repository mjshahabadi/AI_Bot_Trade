# Credential-free runner for an owner-controlled machine that Cursor cannot read.
# Do not run this inside Cursor. Do not pass a key stored on the Cursor machine.
# This script never calls POST /app/installations/{id}/access_tokens.
param(
    [Parameter(Mandatory = $true)][string]$PemPath,
    [string]$SandboxRepo = "mjshahabadi/AI_Bot_Trade_Gate_Sandbox",
    [string]$ProductionRepo = "mjshahabadi/AI_Bot_Trade",
    [int]$ExpectedAppId = 5979469,
    [string]$OutputPath = ""
)
$ErrorActionPreference = "Stop"
if ($PemPath -match "ai_bot_trade_gate_sbx_secrets") {
    throw "Refusing the Cursor secret directory. Use the key on the separate trusted runtime."
}
if (-not (Test-Path -LiteralPath $PemPath)) { throw "PEM path does not exist" }
$openssl = "openssl"
if (Test-Path "C:\Program Files\Git\usr\bin\openssl.exe") { $openssl = "C:\Program Files\Git\usr\bin\openssl.exe" }
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$utf8 = New-Object System.Text.UTF8Encoding $false
function Convert-Base64Url([byte[]]$Bytes) {
    return ([Convert]::ToBase64String($Bytes)).TrimEnd("=").Replace("+","-").Replace("/","_")
}
function Invoke-JwtGet([string]$Url) {
    $now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $header = Convert-Base64Url ([Text.Encoding]::UTF8.GetBytes('{"alg":"RS256","typ":"JWT"}'))
    $payload = Convert-Base64Url ([Text.Encoding]::UTF8.GetBytes(('{"iat":' + ($now - 60) + ',"exp":' + ($now + 240) + ',"iss":"' + $ExpectedAppId + '"}')))
    $signingInput = "$header.$payload"
    $dir = Split-Path -Parent $PemPath
    $dataFile = Join-Path $dir "jwt-input.txt"
    $sigFile = Join-Path $dir "jwt-sig.bin"
    [System.IO.File]::WriteAllText($dataFile, $signingInput, $utf8)
    & $openssl dgst -sha256 -sign $PemPath -out $sigFile $dataFile | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "openssl sign failed" }
    $jwt = "$signingInput." + (Convert-Base64Url ([System.IO.File]::ReadAllBytes($sigFile)))
    Remove-Item $dataFile, $sigFile -Force
    $req = [System.Net.HttpWebRequest]::Create($Url)
    $req.Method = "GET"
    $req.Accept = "application/vnd.github+json"
    $req.UserAgent = "ai-bot-trade-trusted-runner"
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
function Summarize($Label, $Response) {
    $trimmed = $Response.body.Trim()
    if ($trimmed -eq "[]") { return ("{0} http={1} count=0" -f $Label, $Response.code) }
    if ($trimmed.StartsWith("[")) {
        $items = @($trimmed | ConvertFrom-Json)
        $parts = @()
        foreach ($item in $items) {
            $parts += ("id={0} app_id={1} repository_selection={2}" -f $item.id, $item.app_id, $item.repository_selection)
        }
        return ("{0} http={1} count={2} {3}" -f $Label, $Response.code, $items.Count, ($parts -join "; "))
    }
    $id = ""
    $appId = ""
    $selection = ""
    $account = ""
    $slug = ""
    $count = ""
    if ($trimmed.StartsWith("{")) {
        $obj = $trimmed | ConvertFrom-Json
        if ($obj.id) { $id = [string]$obj.id }
        if ($obj.app_id) { $appId = [string]$obj.app_id }
        if ($obj.repository_selection) { $selection = [string]$obj.repository_selection }
        if ($obj.account.login) { $account = [string]$obj.account.login }
        if ($obj.slug) { $slug = [string]$obj.slug }
        if ($null -ne $obj.installations_count) { $count = [string]$obj.installations_count }
    }
    return ("{0} http={1} id={2} app_id={3} slug={4} installations_count={5} repository_selection={6} account={7}" -f $Label, $Response.code, $id, $appId, $slug, $count, $selection, $account)
}
$lines = New-Object System.Collections.Generic.List[string]
$lines.Add("utc=" + [DateTime]::UtcNow.ToString("o"))
$lines.Add("expected_app_id=$ExpectedAppId")
$lines.Add("token_issued=false")
$lines.Add("full_selected_repository_list=NOT_AVAILABLE_FROM_THESE_CALLS")
$lines.Add((Summarize "app" (Invoke-JwtGet "https://api.github.com/app")))
$lines.Add((Summarize "installations" (Invoke-JwtGet "https://api.github.com/app/installations?per_page=100")))
$lines.Add((Summarize "sandbox" (Invoke-JwtGet "https://api.github.com/repos/$SandboxRepo/installation")))
$lines.Add((Summarize "production" (Invoke-JwtGet "https://api.github.com/repos/$ProductionRepo/installation")))
$text = ($lines -join "`n") + "`n"
$hash = [System.BitConverter]::ToString([System.Security.Cryptography.SHA256]::Create().ComputeHash($utf8.GetBytes($text))).Replace("-", "").ToLowerInvariant()
$text = $text + "sha256=$hash`n"
if ([string]::IsNullOrWhiteSpace($OutputPath)) { $OutputPath = Join-Path (Get-Location) "trusted-runner-jwt-summary.txt" }
[System.IO.File]::WriteAllText($OutputPath, $text, $utf8)
Write-Output $text
exit 0
