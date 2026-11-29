# Local manifest handshake. Secrets stay in the secrets directory.
# Evidence receives redacted fields only. Callback codes are not stored.
param([switch]$InstallOnly)
$ErrorActionPreference = "Stop"
$gh = "C:\Program Files\GitHub CLI\gh.exe"
$evidence = "C:\Project\ai_bot_trade_inf017\artifacts\issue-17\run-20261129-inf002-gate-01-sbx"
$secretDir = "C:\Project\ai_bot_trade_gate_sbx_secrets"
$prefix = "http://127.0.0.1:8791/"
New-Item -ItemType Directory -Force -Path $secretDir, (Join-Path $evidence "raw") | Out-Null
$utf8 = New-Object System.Text.UTF8Encoding $false
$state = -join ((1..32) | ForEach-Object { "{0:x2}" -f (Get-Random -Max 256) })
[System.IO.File]::WriteAllText((Join-Path $secretDir "manifest_state.txt"), $state, $utf8)
$manifest = @{
    name = "ABT Gate Sandbox SBX"
    description = "Issue 17 sandbox feasibility only. Not a production gate."
    url = "https://github.com/mjshahabadi/AI_Bot_Trade_Gate_Sandbox"
    redirect_url = "http://127.0.0.1:8791/callback"
    setup_url = "http://127.0.0.1:8791/setup"
    callback_urls = @("http://127.0.0.1:8791/callback")
    public = $false
    request_oauth_on_install = $false
    setup_on_update = $true
    default_events = @()
    hook_attributes = @{ url = "https://example.com/inf002-sbx-unused"; active = $false }
    default_permissions = @{
        checks = "write"
        contents = "write"
        pull_requests = "read"
    }
}
$manifestJson = $manifest | ConvertTo-Json -Depth 6 -Compress
[System.IO.File]::WriteAllText((Join-Path $evidence "raw\app_manifest_request.json"), ($manifest | ConvertTo-Json -Depth 6), $utf8)
$template = @'
<!DOCTYPE html>
<html><head><meta charset="utf-8"><title>Sandbox app registration</title></head>
<body>
<p>Issue 17 sandbox only. On the GitHub page, click Create GitHub App. Do not copy a key, secret, or token.</p>
<p>Then choose Only select repositories and select AI_Bot_Trade_Gate_Sandbox only. Do not select AI_Bot_Trade.</p>
<form id="f" method="post" action="https://github.com/settings/apps/new?state=__STATE__">
<input type="hidden" name="manifest" id="m">
</form>
<script>
document.getElementById("m").value = JSON.stringify(__MANIFEST__);
document.getElementById("f").submit();
</script>
</body></html>
'@
$html = $template.Replace("__STATE__", $state).Replace("__MANIFEST__", $manifestJson)
[System.IO.File]::WriteAllText((Join-Path $secretDir "register.html"), $html, $utf8)
$statusPath = Join-Path $evidence "raw\manifest_listener_status.txt"
function Write-Status([string]$Line) {
    [System.IO.File]::AppendAllText($statusPath, ((Get-Date).ToUniversalTime().ToString("o") + " " + $Line + "`n"), $utf8)
}
function Get-QueryMap([string]$Query) {
    $map = @{}
    $trimmed = $Query.TrimStart("?")
    if ([string]::IsNullOrWhiteSpace($trimmed)) { return $map }
    foreach ($pair in ($trimmed -split "&")) {
        if ([string]::IsNullOrWhiteSpace($pair)) { continue }
        $parts = $pair -split "=", 2
        $key = [uri]::UnescapeDataString($parts[0])
        $value = ""
        if ($parts.Count -gt 1) { $value = [uri]::UnescapeDataString($parts[1]) }
        $map[$key] = $value
    }
    return $map
}
function Send-Bytes($Context, [byte[]]$Body, [string]$ContentType) {
    $Context.Response.StatusCode = 200
    $Context.Response.ContentType = $ContentType
    $Context.Response.ContentLength64 = $Body.Length
    $Context.Response.OutputStream.Write($Body, 0, $Body.Length)
    $Context.Response.OutputStream.Close()
}
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add($prefix)
try { $listener.Start() } catch {
    Write-Status ("LISTEN_FAIL " + $_.Exception.Message)
    Write-Output "LISTEN_FAIL"
    exit 1
}
Write-Status "LISTEN_OK $prefix install_only=$InstallOnly"
Write-Output "LISTEN_OK"
if ($InstallOnly) {
    $installUrl = (Get-Content (Join-Path $evidence "raw\install_url.txt") -Raw).Trim()
    $guide = @"
<!DOCTYPE html>
<html><head><meta charset="utf-8"><title>Sandbox install</title></head>
<body>
<h1>Sandbox install only</h1>
<p>The previous installation granted All repositories and was removed before any test token was created.</p>
<p>On the GitHub page, choose <strong>Only select repositories</strong> and check only <strong>AI_Bot_Trade_Gate_Sandbox</strong>.</p>
<p>Do not select AI_Bot_Trade or All repositories. Do not copy a token.</p>
<p><a href="$installUrl">Open the install page</a></p>
</body></html>
"@
    $html = $guide
    [System.IO.File]::WriteAllText((Join-Path $secretDir "install_guide.html"), $guide, $utf8)
}
Start-Process $prefix | Out-Null
$deadline = (Get-Date).AddMinutes(50)
while ((Get-Date) -lt $deadline -and $listener.IsListening) {
    $ctxTask = $listener.GetContextAsync()
    while (-not $ctxTask.AsyncWaitHandle.WaitOne(1000)) {
        if ((Get-Date) -gt $deadline) { break }
    }
    if (-not $ctxTask.IsCompleted) { break }
    $ctx = $ctxTask.Result
    $path = $ctx.Request.Url.AbsolutePath
    $query = Get-QueryMap $ctx.Request.Url.Query
    if ($path -eq "/") {
        Send-Bytes $ctx ($utf8.GetBytes($html)) "text/html"
        Write-Status "GET /"
        continue
    }
    if ($path -eq "/callback") {
        $code = $query["code"]
        $gotState = $query["state"]
        if ($gotState -ne $state -or [string]::IsNullOrWhiteSpace($code)) {
            Send-Bytes $ctx ($utf8.GetBytes("State or code rejected. No secret was stored.")) "text/plain"
            Write-Status "CALLBACK_REJECTED"
            continue
        }
        $tmp = Join-Path $secretDir "conversion_raw.json"
        & $gh api --method POST ("/app-manifests/" + $code + "/conversions") | Out-File -FilePath $tmp -Encoding utf8
        $exit = $LASTEXITCODE
        if ($exit -ne 0 -or -not (Test-Path $tmp)) {
            Send-Bytes $ctx ($utf8.GetBytes("Exchange failed. No secret was copied to evidence.")) "text/plain"
            Write-Status "EXCHANGE_FAIL exit=$exit"
            continue
        }
        $raw = [System.IO.File]::ReadAllText($tmp)
        $obj = $null
        try { $obj = $raw | ConvertFrom-Json } catch { $obj = $null }
        if ($null -eq $obj -or $null -eq $obj.id -or [string]::IsNullOrWhiteSpace($obj.pem)) {
            Send-Bytes $ctx ($utf8.GetBytes("Exchange returned no usable app. No secret was copied to evidence.")) "text/plain"
            Write-Status "EXCHANGE_UNUSABLE"
            Remove-Item $tmp -Force -ErrorAction SilentlyContinue
            continue
        }
        $permNames = @()
        if ($null -ne $obj.permissions) { $permNames = @($obj.permissions.PSObject.Properties.Name) }
        $allowed = @("checks","contents","pull_requests","metadata")
        $extra = @($permNames | Where-Object { $allowed -notcontains $_ })
        $metadataOk = $true
        if ($null -ne $obj.permissions.metadata -and $obj.permissions.metadata -ne "read") { $metadataOk = $false }
        $levelsOk = ($obj.permissions.checks -eq "write" -and $obj.permissions.contents -eq "write" -and $obj.permissions.pull_requests -eq "read" -and $metadataOk)
        $eventCount = 0
        if ($null -ne $obj.events) { $eventCount = @($obj.events).Count }
        $secretObj = [ordered]@{
            id = $obj.id
            slug = $obj.slug
            client_id = $obj.client_id
            client_secret = $obj.client_secret
            webhook_secret = $obj.webhook_secret
            pem = $obj.pem
            html_url = $obj.html_url
        }
        [System.IO.File]::WriteAllText((Join-Path $secretDir "app_private.json"), ($secretObj | ConvertTo-Json -Depth 5), $utf8)
        $withinCeiling = [bool]($levelsOk -and $extra.Count -eq 0 -and $eventCount -eq 0)
        $redacted = [ordered]@{
            id = $obj.id
            slug = $obj.slug
            client_id = $obj.client_id
            html_url = $obj.html_url
            permissions = $obj.permissions
            events = $obj.events
            extra_permissions = $extra
            levels_ok = $withinCeiling
        }
        [System.IO.File]::WriteAllText((Join-Path $evidence "raw\app_redacted.json"), ($redacted | ConvertTo-Json -Depth 6), $utf8)
        Remove-Item $tmp -Force
        if ($withinCeiling) {
            $install = "https://github.com/apps/$($obj.slug)/installations/new"
            [System.IO.File]::WriteAllText((Join-Path $evidence "raw\install_url.txt"), ($install + "`n"), $utf8)
            Send-Bytes $ctx ($utf8.GetBytes("App recorded. On the install page choose Only select repositories and select AI_Bot_Trade_Gate_Sandbox only.")) "text/plain"
            Write-Status ("APP_OK id=$($obj.id) slug=$($obj.slug)")
            Start-Process $install | Out-Null
        } else {
            Send-Bytes $ctx ($utf8.GetBytes("App permissions are outside the approved ceiling. The install page was not opened.")) "text/plain"
            Write-Status ("APP_PERMISSION_STOP id=$($obj.id)")
        }
        continue
    }
    if ($path -eq "/setup") {
        $installId = $query["installation_id"]
        $action = $query["setup_action"]
        if ($installId -match '^\d+$') {
            [System.IO.File]::WriteAllText((Join-Path $evidence "raw\installation_id.txt"), ("installation_id=$installId`nsetup_action=$action`n"), $utf8)
            Send-Bytes $ctx ($utf8.GetBytes("Installation id recorded. You can close this window.")) "text/plain"
            Write-Status "INSTALL_RECORDED id=$installId action=$action"
            Start-Sleep -Seconds 1
            break
        }
        Send-Bytes $ctx ($utf8.GetBytes("Installation callback did not include an id.")) "text/plain"
        Write-Status "INSTALL_CALLBACK_EMPTY"
        continue
    }
    Send-Bytes $ctx ($utf8.GetBytes("not found")) "text/plain"
    Write-Status "OTHER $path"
}
$listener.Stop()
Write-Status "LISTEN_STOP"
Write-Output "LISTEN_STOP"
exit 0
