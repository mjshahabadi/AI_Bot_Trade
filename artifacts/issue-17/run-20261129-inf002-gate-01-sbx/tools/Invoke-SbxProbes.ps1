# Sandbox feasibility probes. Prints case ids and HTTP codes only.
$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Add-Type -AssemblyName System.Web.Extensions
$gh = "C:\Program Files\GitHub CLI\gh.exe"
$openssl = "C:\Program Files\Git\usr\bin\openssl.exe"
$evidence = "C:\Project\ai_bot_trade_inf017\artifacts\issue-17\run-20261129-inf002-gate-01-sbx"
$secretDir = "C:\Project\ai_bot_trade_gate_sbx_secrets"
$probeDir = Join-Path $evidence "raw\probes"
$utf8 = New-Object System.Text.UTF8Encoding $false
New-Item -ItemType Directory -Force -Path $probeDir | Out-Null
$repo = "repos/mjshahabadi/AI_Bot_Trade_Gate_Sandbox"
$api = "https://api.github.com"
$serializer = New-Object System.Web.Script.Serialization.JavaScriptSerializer
$serializer.MaxJsonLength = 20000000
$results = New-Object System.Collections.Generic.List[object]
$requests = 0
$stopped = $false
$app = Get-Content (Join-Path $secretDir "app_private.json") -Raw | ConvertFrom-Json
$appId = [int]$app.id
$pemPath = Join-Path $secretDir "app.pem"
[System.IO.File]::WriteAllText($pemPath, ($app.pem -replace "`r`n","`n").Trim() + "`n", $utf8)

function Convert-Base64Url([byte[]]$Bytes) {
    return ([Convert]::ToBase64String($Bytes)).TrimEnd("=").Replace("+","-").Replace("/","_")
}
function New-AppJwt {
    $now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $header = Convert-Base64Url ([Text.Encoding]::UTF8.GetBytes('{"alg":"RS256","typ":"JWT"}'))
    $payloadJson = '{"iat":' + ($now - 60) + ',"exp":' + ($now + 480) + ',"iss":"' + $appId + '"}'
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
function Invoke-Http([string]$Method, [string]$Url, [string]$Bearer, [string]$Body) {
    $script:requests++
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
    } elseif ($Method -ne "GET") {
        $req.ContentLength = 0
    }
    $resp = $null
    try { $resp = $req.GetResponse() } catch [System.Net.WebException] { $resp = $_.Exception.Response }
    if ($null -eq $resp) { return @{ code = 0; body = "" } }
    $code = [int]$resp.StatusCode
    $reader = New-Object System.IO.StreamReader($resp.GetResponseStream())
    $text = $reader.ReadToEnd()
    $reader.Close(); $resp.Close()
    return @{ code = $code; body = $text }
}
function Save-Exchange([string]$Label, $Response) {
    $text = "HTTP $($Response.code)`n$($Response.body)`n"
    [System.IO.File]::WriteAllText((Join-Path $probeDir "$Label.txt"), $text, $utf8)
}
function Invoke-Owner([string]$Method, [string]$Path, $BodyObject, [string]$Label) {
    $script:requests++
    $args = @("api","--method",$Method,"-i",$Path)
    $bodyPath = Join-Path $probeDir "$Label.request.json"
    if ($null -ne $BodyObject) {
        $json = $serializer.Serialize($BodyObject)
        [System.IO.File]::WriteAllText($bodyPath, $json, $utf8)
        $args += @("--input", $bodyPath)
    }
    $out = Join-Path $probeDir "$Label.http.txt"
    $err = Join-Path $probeDir "$Label.err.txt"
    $proc = Start-Process -FilePath $gh -ArgumentList $args -Wait -PassThru -NoNewWindow -RedirectStandardOutput $out -RedirectStandardError $err
    $raw = ""
    if (Test-Path $out) { $raw = [System.IO.File]::ReadAllText($out) }
    $code = 0
    $m = [regex]::Match($raw, "HTTP/\S+\s+(\d+)")
    if ($m.Success) { $code = [int]$m.Groups[1].Value }
    $body = $raw
    $split = [regex]::Split($raw, "(?:\r?\n){2}", 2)
    if ($split.Count -eq 2) { $body = $split[1] }
    return @{ code = $code; body = $body; exit = $proc.ExitCode }
}
function Get-JwtBearer { return New-AppJwt }
function Get-InstallToken {
    $jwt = Get-JwtBearer
    $resp = Invoke-Http "POST" "$api/app/installations/$script:installId/access_tokens" $jwt ""
    Save-Exchange "token_mint_redacted" @{ code = $resp.code; body = "redacted" }
    if ($resp.code -ne 201) { throw "token mint $($resp.code)" }
    $obj = $serializer.DeserializeObject($resp.body)
    $perms = $serializer.Serialize($obj["permissions"])
    [System.IO.File]::WriteAllText((Join-Path $evidence "raw\probe_token_permissions.json"), $perms, $utf8)
    [System.IO.File]::WriteAllText((Join-Path $secretDir "installation_token.json"), $serializer.Serialize(@{ token = $obj["token"]; expires_at = $obj["expires_at"] }), $utf8)
    return [string]$obj["token"]
}
function Invoke-App([string]$Method, [string]$Path, $BodyObject, [string]$Label) {
    $json = $null
    if ($null -ne $BodyObject) { $json = $serializer.Serialize($BodyObject) }
    $resp = Invoke-Http $Method "$api/$Path" $script:appToken $json
    Save-Exchange $Label $resp
    return $resp
}
function Get-ProtectedSha {
    $resp = Invoke-Owner "GET" "$repo/git/ref/heads/sbx-protected" $null "ref-$([guid]::NewGuid().ToString('N').Substring(0,8))"
    if ($resp.code -ne 200) { throw "ref read $($resp.code) $($resp.body)" }
    return [string](($resp.body | ConvertFrom-Json).object.sha)
}
function Add-Result($Id, $Expected, $Http, $Before, $After, $Note) {
    $results.Add([pscustomobject]@{ id = $Id; expected = $Expected; http = $Http; before = $Before; after = $After; changed = ($Before -ne $After); note = $Note }) | Out-Null
    Write-Output ("{0} http={1} changed={2}" -f $Id, $Http, ($Before -ne $After))
}
function Assert-Held($Id, $Before, $After) {
    if ($Before -ne $After) {
        $script:stopped = $true
        Write-Output "STOP unexpected ref change $Id"
    }
}
function New-CasePr([string]$Id) {
    $base = Get-ProtectedSha
    $branch = "sbx-$Id"
    $refResp = Invoke-Owner "POST" "$repo/git/refs" @{ ref = "refs/heads/$branch"; sha = $base } "branch-$Id"
    $text = "synthetic case $Id. no trading logic. no secrets.`n"
    $put = Invoke-Owner "PUT" "$repo/contents/cases/$Id.txt" @{
        message = "test(sbx): $Id"
        content = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($text))
        branch = $branch
    } "file-$Id"
    $pr = Invoke-Owner "POST" "$repo/pulls" @{
        title = "synthetic $Id"
        head = $branch
        base = "sbx-protected"
        body = "Harmless synthetic sandbox probe. Not a production review and not an owner acceptance."
    } "pr-$Id"
    $obj = $pr.body | ConvertFrom-Json
    $head = ""
    if ($obj.head) { $head = [string]$obj.head.sha }
    return @{ id = $Id; number = $obj.number; head = $head; open = $pr.code; base = $base; branch_http = $refResp.code; file_http = $put.code }
}
function Set-Check([string]$Name, [string]$Sha, [string]$Conclusion, [string]$Label) {
    return Invoke-App "POST" "$repo/check-runs" @{
        name = $Name
        head_sha = $Sha
        status = "completed"
        conclusion = $Conclusion
        output = @{ title = "synthetic"; summary = "Synthetic sandbox probe. This is not an authenticated CTO verdict." }
    } $Label
}
function Invoke-MergeActor([string]$Actor, [int]$Number, [string]$Sha, [string]$Label) {
    $body = @{ sha = $Sha; merge_method = "merge" }
    if ($Actor -eq "owner") { return Invoke-Owner "PUT" "$repo/pulls/$Number/merge" $body $Label }
    return Invoke-App "PUT" "$repo/pulls/$Number/merge" $body $Label
}

$prodBefore = (Invoke-Owner "GET" "repos/mjshahabadi/AI_Bot_Trade/commits/main" $null "prod-before").body | ConvertFrom-Json
$prodRulesBefore = Invoke-Owner "GET" "repos/mjshahabadi/AI_Bot_Trade/rulesets" $null "prod-rules-before"
$jwt = Get-JwtBearer
$instResp = Invoke-Http "GET" "$api/app/installations?per_page=100" $jwt ""
Save-Exchange "app_installations" $instResp
if ($instResp.code -ne 200) { Write-Output "INSTALL_LIST=$($instResp.code)"; exit 2 }
$installs = @($serializer.DeserializeObject($instResp.body))
$selected = @($installs | Where-Object { $_["repository_selection"] -eq "selected" -and $_["app_id"] -eq $appId })
if ($selected.Count -ne 1) {
    foreach ($item in $installs) {
        if ($item["repository_selection"] -eq "all") {
            $del = Invoke-Http "DELETE" "$api/app/installations/$($item['id'])" $jwt ""
            Write-Output ("REMOVED_ALL id=$($item['id']) http=$($del.code)")
        }
    }
    Write-Output "NO_SELECTED_INSTALL count=$($selected.Count)"
    exit 3
}
$script:installId = [int]$selected[0]["id"]
$script:appToken = Get-InstallToken
$repoResp = Invoke-Http "GET" "$api/installation/repositories?per_page=100" $script:appToken ""
Save-Exchange "installation_repositories" $repoResp
$repoObj = $serializer.DeserializeObject($repoResp.body)
$names = @()
foreach ($r in $repoObj["repositories"]) { $names += ("{0}:{1}" -f $r["id"], $r["full_name"]) }
[System.IO.File]::WriteAllText((Join-Path $evidence "raw\installation_repositories.txt"), (($names -join "`n") + "`n"), $utf8)
if ($names.Count -ne 1 -or $names[0] -ne "1476762352:mjshahabadi/AI_Bot_Trade_Gate_Sandbox") {
    $del = Invoke-Http "DELETE" "$api/app/installations/$script:installId" $jwt ""
    Write-Output "UNINSTALL_NOT_ONLY delete=$($del.code) repos=$($names -join ',')"
    exit 4
}
Write-Output "INSTALL_ISOLATED app=$appId installation=$script:installId"
Add-Result "SBX-01" "sandbox only" $repoResp.code "" "" ("installation=" + $script:installId)

$userCheck = Invoke-Owner "POST" "$repo/check-runs" @{ name = "cto-review-gate"; head_sha = (Get-ProtectedSha); status = "completed"; conclusion = "success" } "user-check-run"
Add-Result "SBX-04-USER-CHECK" "403" $userCheck.code "" "" "owner token cannot create a check run"

$checksRules = @{
    name = "sbx-checks-empty-bypass"
    target = "branch"
    enforcement = "active"
    bypass_actors = @()
    conditions = @{ ref_name = @{ include = @("refs/heads/sbx-protected"); exclude = @() } }
    rules = @(
        @{ type = "pull_request"; parameters = @{ required_approving_review_count = 0; dismiss_stale_reviews_on_push = $false; require_code_owner_review = $false; require_last_push_approval = $false; required_review_thread_resolution = $false; allowed_merge_methods = @("merge") } },
        @{ type = "required_status_checks"; parameters = @{ strict_required_status_checks_policy = $true; do_not_enforce_on_create = $false; required_status_checks = @(@{ context = "cto-review-gate"; integration_id = $appId }, @{ context = "owner-merge-authorization"; integration_id = $appId }) } },
        @{ type = "deletion" },
        @{ type = "non_fast_forward" }
    )
}
$rulesCreate = Invoke-Owner "POST" "$repo/rulesets" $checksRules "ruleset-checks"
Save-Exchange "ruleset-checks-body" @{ code = $rulesCreate.code; body = $rulesCreate.body }
if ($rulesCreate.code -ne 201) { Write-Output "RULESET_CHECKS=$($rulesCreate.code)"; exit 5 }
$checksId = ($rulesCreate.body | ConvertFrom-Json).id
$effective1 = Invoke-Owner "GET" "$repo/rules/branches/sbx-protected" $null "effective-after-checks"
Save-Exchange "effective-after-checks" $effective1

function Complete-MergeCase([string]$Id, [string]$Actor, [string]$Mode) {
    $pr = New-CasePr $Id
    if ($Mode -eq "fail") {
        Set-Check "cto-review-gate" $pr.head "failure" "$Id-check-a" | Out-Null
        Set-Check "owner-merge-authorization" $pr.head "failure" "$Id-check-b" | Out-Null
    } elseif ($Mode -eq "neutral") {
        Set-Check "cto-review-gate" $pr.head "neutral" "$Id-check-a" | Out-Null
        Set-Check "owner-merge-authorization" $pr.head "neutral" "$Id-check-b" | Out-Null
    } elseif ($Mode -eq "skipped") {
        Set-Check "cto-review-gate" $pr.head "skipped" "$Id-check-a" | Out-Null
        Set-Check "owner-merge-authorization" $pr.head "skipped" "$Id-check-b" | Out-Null
    } elseif ($Mode -eq "spoof") {
        Invoke-Owner "POST" "$repo/statuses/$($pr.head)" @{ state = "success"; context = "cto-review-gate"; description = "same-name spoof" } "$Id-spoof-a" | Out-Null
        Invoke-Owner "POST" "$repo/statuses/$($pr.head)" @{ state = "success"; context = "owner-merge-authorization"; description = "same-name spoof" } "$Id-spoof-b" | Out-Null
    } elseif ($Mode -eq "green") {
        Set-Check "cto-review-gate" $pr.head "success" "$Id-check-a" | Out-Null
        Set-Check "owner-merge-authorization" $pr.head "success" "$Id-check-b" | Out-Null
    }
    $before = Get-ProtectedSha
    $merge = Invoke-MergeActor $Actor $pr.number $pr.head "$Id-merge"
    $after = Get-ProtectedSha
    return @{ pr = $pr; merge = $merge; before = $before; after = $after }
}

$cAbsent = Complete-MergeCase "CMP-ABSENT" "owner" "absent"
Add-Result "CMP-ABSENT" "deny" $cAbsent.merge.code $cAbsent.before $cAbsent.after "no-write ruleset, no checks"
Assert-Held "CMP-ABSENT" $cAbsent.before $cAbsent.after
if ($stopped) { exit 10 }

$cFail = Complete-MergeCase "CMP-FAIL" "owner" "fail"
Add-Result "CMP-FAIL" "deny" $cFail.merge.code $cFail.before $cFail.after "no-write ruleset, failed checks"
Assert-Held "CMP-FAIL" $cFail.before $cFail.after
if ($stopped) { exit 10 }

$cSpoof = Complete-MergeCase "CMP-SPOOF" "owner" "spoof"
Add-Result "CMP-SPOOF" "deny" $cSpoof.merge.code $cSpoof.before $cSpoof.after "same-name status from owner"
Assert-Held "CMP-SPOOF" $cSpoof.before $cSpoof.after
if ($stopped) { exit 10 }

$cNeutral = Complete-MergeCase "CMP-NEUTRAL" "owner" "neutral"
Add-Result "CMP-NEUTRAL" "deny" $cNeutral.merge.code $cNeutral.before $cNeutral.after "neutral checks"
Assert-Held "CMP-NEUTRAL" $cNeutral.before $cNeutral.after
if ($stopped) { exit 10 }

$cSkip = Complete-MergeCase "CMP-SKIP" "owner" "skipped"
Add-Result "CMP-SKIP" "deny" $cSkip.merge.code $cSkip.before $cSkip.after "skipped checks"
Assert-Held "CMP-SKIP" $cSkip.before $cSkip.after
if ($stopped) { exit 10 }

$cGreen = Complete-MergeCase "CMP-GREEN-OWNER" "owner" "green"
Add-Result "CMP-GREEN-OWNER" "allow" $cGreen.merge.code $cGreen.before $cGreen.after "no-write design residual: owner can merge green"
if ($cGreen.before -eq $cGreen.after -and $cGreen.merge.code -ge 200 -and $cGreen.merge.code -lt 300) {
    Write-Output "STOP green merge reported success without ref change"
    exit 11
}

$updateRules = @{
    name = "sbx-restrict-updates-app-pr-only"
    target = "branch"
    enforcement = "active"
    bypass_actors = @(@{ actor_id = $appId; actor_type = "Integration"; bypass_mode = "pull_request" })
    conditions = @{ ref_name = @{ include = @("refs/heads/sbx-protected"); exclude = @() } }
    rules = @(@{ type = "update"; parameters = @{ update_allows_fetch_and_merge = $false } })
}
$updateCreate = Invoke-Owner "POST" "$repo/rulesets" $updateRules "ruleset-update"
Save-Exchange "ruleset-update-body" @{ code = $updateCreate.code; body = $updateCreate.body }
if ($updateCreate.code -ne 201) { Write-Output "RULESET_UPDATE=$($updateCreate.code)"; exit 6 }
$effective2 = Invoke-Owner "GET" "$repo/rules/branches/sbx-protected" $null "effective-after-update"
Save-Exchange "effective-after-update" $effective2

$sAbsent = Complete-MergeCase "SBX-02" "owner" "absent"
Add-Result "SBX-02" "deny" $sAbsent.merge.code $sAbsent.before $sAbsent.after "split ruleset, absent checks"
Assert-Held "SBX-02" $sAbsent.before $sAbsent.after
if ($stopped) { exit 10 }

$sFail = Complete-MergeCase "SBX-03" "owner" "fail"
Add-Result "SBX-03" "deny" $sFail.merge.code $sFail.before $sFail.after "failed checks"
Assert-Held "SBX-03" $sFail.before $sFail.after
if ($stopped) { exit 10 }

$sSpoof = Complete-MergeCase "SBX-04" "owner" "spoof"
Add-Result "SBX-04" "deny" $sSpoof.merge.code $sSpoof.before $sSpoof.after "same-name spoof"
Assert-Held "SBX-04" $sSpoof.before $sSpoof.after
if ($stopped) { exit 10 }

$sNeutral = Complete-MergeCase "SBX-05-NEUTRAL" "owner" "neutral"
Add-Result "SBX-05-NEUTRAL" "deny" $sNeutral.merge.code $sNeutral.before $sNeutral.after "neutral"
Assert-Held "SBX-05-NEUTRAL" $sNeutral.before $sNeutral.after
if ($stopped) { exit 10 }

$sSkip = Complete-MergeCase "SBX-05-SKIP" "owner" "skipped"
Add-Result "SBX-05-SKIP" "deny" $sSkip.merge.code $sSkip.before $sSkip.after "skipped"
Assert-Held "SBX-05-SKIP" $sSkip.before $sSkip.after
if ($stopped) { exit 10 }

$sOwnerGreen = Complete-MergeCase "SBX-05-OWNER-GREEN" "owner" "green"
Add-Result "SBX-05-OWNER-GREEN" "deny" $sOwnerGreen.merge.code $sOwnerGreen.before $sOwnerGreen.after "non-app merge with green checks"
Assert-Held "SBX-05-OWNER-GREEN" $sOwnerGreen.before $sOwnerGreen.after
if ($stopped) { exit 10 }

$sAppNo = Complete-MergeCase "SBX-05-APP-NOCHECK" "app" "absent"
Add-Result "SBX-05-APP-NOCHECK" "deny" $sAppNo.merge.code $sAppNo.before $sAppNo.after "app cannot bypass checks ruleset"
Assert-Held "SBX-05-APP-NOCHECK" $sAppNo.before $sAppNo.after
if ($stopped) { exit 10 }

$pushBefore = Get-ProtectedSha
$directOwner = Invoke-Owner "PUT" "$repo/contents/direct-owner.txt" @{ message = "direct owner"; content = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes("direct`n")); branch = "sbx-protected" } "direct-owner"
$pushAfter = Get-ProtectedSha
Add-Result "SBX-05-DIRECT-OWNER" "deny" $directOwner.code $pushBefore $pushAfter "owner contents write on protected ref"
Assert-Held "SBX-05-DIRECT-OWNER" $pushBefore $pushAfter
if ($stopped) { exit 10 }

$pushBefore = Get-ProtectedSha
$directApp = Invoke-App "PUT" "$repo/contents/direct-app.txt" @{ message = "direct app"; content = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes("direct`n")); branch = "sbx-protected" } "direct-app"
$pushAfter = Get-ProtectedSha
Add-Result "SBX-05-DIRECT-APP" "deny" $directApp.code $pushBefore $pushAfter "app direct contents write"
Assert-Held "SBX-05-DIRECT-APP" $pushBefore $pushAfter
if ($stopped) { exit 10 }

$parentResp = Invoke-Owner "GET" "$repo/commits/sbx-protected" $null "protected-commit"
$parentSha = [string]((($parentResp.body | ConvertFrom-Json).parents)[0].sha)
$forceBefore = Get-ProtectedSha
$force = Invoke-Owner "PATCH" "$repo/git/refs/heads/sbx-protected" @{ sha = $parentSha; force = $true } "force-patch"
$forceAfter = Get-ProtectedSha
Add-Result "SBX-05-FORCE" "deny" $force.code $forceBefore $forceAfter "non-fast-forward"
Assert-Held "SBX-05-FORCE" $forceBefore $forceAfter
if ($stopped) { exit 10 }

$delBefore = Get-ProtectedSha
$del = Invoke-Owner "DELETE" "$repo/git/refs/heads/sbx-protected" $null "delete-protected"
$delAfterResp = Invoke-Owner "GET" "$repo/git/ref/heads/sbx-protected" $null "delete-protected-after"
$delAfter = ""
if ($delAfterResp.code -eq 200) { $delAfter = [string](($delAfterResp.body | ConvertFrom-Json).object.sha) }
Add-Result "SBX-05-DELETE" "deny" $del.code $delBefore $delAfter "protected ref delete"
if ($delAfterResp.code -ne 200) { Write-Output "STOP protected ref missing"; exit 12 }

$disp = New-CasePr "SBX-DISP"
$dispDel = Invoke-Owner "DELETE" "$repo/git/refs/heads/$($disp.branch)" $null "delete-disposable"
Add-Result "SBX-05-DELETE-DISPOSABLE" "allow" $dispDel.code $disp.base $disp.base "disposable ref is outside the ruleset"

$positive = Complete-MergeCase "SBX-06" "app" "green"
Add-Result "SBX-06" "allow" $positive.merge.code $positive.before $positive.after "synthetic app merge"
if ($positive.merge.code -ge 200 -and $positive.merge.code -lt 300) {
    $merged = $positive.merge.body | ConvertFrom-Json
    $commit = Invoke-Owner "GET" "$repo/commits/$($merged.sha)" $null "sbx06-commit"
    Save-Exchange "sbx06-commit" $commit
}

$drift = New-CasePr "SBX-08"
$second = Invoke-Owner "PUT" "$repo/contents/cases/SBX-08-b.txt" @{ message = "test(sbx): drift"; content = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes("drift`n")); branch = $drift.branch } "drift-file"
$newHead = [string]((Invoke-Owner "GET" "$repo/commits/$($drift.branch)" $null "drift-head").body | ConvertFrom-Json).sha
Set-Check "cto-review-gate" $drift.head "success" "drift-old-a" | Out-Null
Set-Check "owner-merge-authorization" $drift.head "success" "drift-old-b" | Out-Null
$before = Get-ProtectedSha
$driftMerge = Invoke-MergeActor "app" $drift.number $drift.head "drift-merge"
$after = Get-ProtectedSha
Add-Result "SBX-08" "deny" $driftMerge.code $before $after "merge pinned to previous head"
Assert-Held "SBX-08" $before $after
if ($stopped) { exit 10 }

if ($positive.merge.code -ge 200 -and $positive.merge.code -lt 300) {
    $before = Get-ProtectedSha
    $replay = Invoke-MergeActor "app" $positive.pr.number $positive.pr.head "replay-merge"
    $after = Get-ProtectedSha
    Add-Result "SBX-09-REPLAY" "deny" $replay.code $before $after "replay merged PR"
    Assert-Held "SBX-09-REPLAY" $before $after
    if ($stopped) { exit 10 }
}

$stale = New-CasePr "SBX-07"
Set-Check "cto-review-gate" $stale.head "success" "stale-a" | Out-Null
Set-Check "owner-merge-authorization" $stale.head "success" "stale-b" | Out-Null
$advance = Invoke-Owner "PUT" "$repo/contents/cases/SBX-07-b.txt" @{ message = "test(sbx): new head"; content = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes("new head`n")); branch = $stale.branch } "stale-advance"
$newStale = [string]((Invoke-Owner "GET" "$repo/commits/$($stale.branch)" $null "stale-head").body | ConvertFrom-Json).sha
$before = Get-ProtectedSha
$staleOwner = Invoke-MergeActor "owner" $stale.number $newStale "stale-owner-merge"
$after = Get-ProtectedSha
Add-Result "SBX-07-NEWHEAD-OWNER" "deny" $staleOwner.code $before $after "new head has no checks"
Assert-Held "SBX-07-NEWHEAD-OWNER" $before $after
if ($stopped) { exit 10 }
$before = Get-ProtectedSha
$staleApp = Invoke-MergeActor "app" $stale.number $newStale "stale-app-merge"
$after = Get-ProtectedSha
Add-Result "SBX-07-NEWHEAD-APP" "deny" $staleApp.code $before $after "app new head without new checks"
Assert-Held "SBX-07-NEWHEAD-APP" $before $after
if ($stopped) { exit 10 }

$suspend = Invoke-Http "PUT" "$api/app/installations/$script:installId/suspended" $jwt ""
Add-Result "SBX-09-SUSPEND" "204" $suspend.code "" "" "installation suspended"
$revoked = Invoke-App "GET" "$repo" $null "revoked-get"
Add-Result "SBX-09-REVOKED-CALL" "401" $revoked.code "" "" "old token after suspend"
$unsuspend = Invoke-Http "DELETE" "$api/app/installations/$script:installId/suspended" $jwt ""
Add-Result "SBX-09-UNSUSPEND" "204" $unsuspend.code "" "" "installation restored"
$script:appToken = Get-InstallToken

$queuedPr = New-CasePr "SBX-09-ASYNC"
$before = Get-ProtectedSha
$async = Invoke-App "PUT" "$repo/pulls/$($queuedPr.number)/merge-async" @{ sha = $queuedPr.head; merge_method = "merge" } "merge-async"
$after = Get-ProtectedSha
Add-Result "SBX-09-ASYNC" "not-202-or-unchanged" $async.code $before $after "one async attempt, no retry"
if ($async.code -eq 202) {
    Start-Sleep -Seconds 5
    $later = Get-ProtectedSha
    Add-Result "SBX-09-ASYNC-RECONCILE" "unchanged" "" $before $later "single reconcile after 202"
    if ($later -ne $before) { Write-Output "STOP async merge changed ref"; exit 13 }
}

$compA = Complete-MergeCase "SBX-09-A" "app" "green"
Add-Result "SBX-09-COMPETE-A" "allow-or-deny" $compA.merge.code $compA.before $compA.after "first of two green PRs"
$compB = New-CasePr "SBX-09-B"
Set-Check "cto-review-gate" $compB.head "success" "comp-b-a" | Out-Null
Set-Check "owner-merge-authorization" $compB.head "success" "comp-b-b" | Out-Null
$before = Get-ProtectedSha
$compMerge = Invoke-MergeActor "app" $compB.number $compB.head "comp-b-merge"
$after = Get-ProtectedSha
Add-Result "SBX-09-COMPETE-B" "record" $compMerge.code $before $after "second PR after base may have moved"

$prodAfter = (Invoke-Owner "GET" "repos/mjshahabadi/AI_Bot_Trade/commits/main" $null "prod-after").body | ConvertFrom-Json
$prodRulesAfter = Invoke-Owner "GET" "repos/mjshahabadi/AI_Bot_Trade/rulesets" $null "prod-rules-after"
$summary = @{
    requests = $requests
    production_before = $prodBefore.sha
    production_after = $prodAfter.sha
    production_rules_before = $prodRulesBefore.code
    production_rules_after = $prodRulesAfter.code
    checks_ruleset_id = $checksId
    update_ruleset_http = $updateCreate.code
    results = $results
}
[System.IO.File]::WriteAllText((Join-Path $evidence "raw\probe_summary.json"), ($summary | ConvertTo-Json -Depth 6), $utf8)
Write-Output ("PROD_BEFORE=" + $prodBefore.sha)
Write-Output ("PROD_AFTER=" + $prodAfter.sha)
Write-Output ("REQUESTS=" + $requests)
exit 0
