# Requires Windows PowerShell 5.1
# Local design fixtures for INF-002-GATE-01 R3.
# These fixtures do not call GitHub and do not prove ruleset enforcement.
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$CasesPath = Join-Path $Root "fixtures\cases.json"
$RulesPath = Join-Path $Root "proposed_rulesets_NOT_APPLIED.json"
$OutDir = Join-Path $Root "inspections"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

function Get-Sha256Text([string]$Text) {
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($Text)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $hash = $sha.ComputeHash($bytes)
    } finally {
        $sha.Dispose()
    }
    return ([System.BitConverter]::ToString($hash)).Replace("-", "").ToLowerInvariant()
}

function Get-VerdictObjects([string]$Body) {
    $found = @()
    $rx = [regex]'```json\s*(\{[\s\S]*?\})\s*```'
    foreach ($m in $rx.Matches($Body)) {
        $raw = $m.Groups[1].Value
        if ($raw -notmatch '"schema"\s*:\s*"cto-verdict-v1"') { continue }
        $names = [regex]::Matches($raw, '"([A-Za-z0-9_]+)"\s*:') | ForEach-Object { $_.Groups[1].Value }
        $dup = $names | Group-Object | Where-Object { $_.Count -gt 1 }
        if ($dup) { return @{ error = "AMBIGUOUS" } }
        try { $obj = $raw | ConvertFrom-Json } catch { return @{ error = "AMBIGUOUS" } }
        if ($obj.schema -eq "cto-verdict-v1") { $found += $obj }
    }
    return @{ error = $null; items = $found }
}

function Test-CommitId([string]$Value) {
    return $Value -match '^[0-9a-f]{40}$'
}

function Get-TechnicalVerdict($Review, $Binding, $Pinned) {
    if ($Review.login -ne $Pinned.login -or [int64]$Review.user_id -ne [int64]$Pinned.id -or $Review.node_id -ne $Pinned.node_id -or $Review.type -ne $Pinned.type) {
        return "WRONG_IDENTITY"
    }
    if ($Review.commit_id -ne $Binding.head_commit_id) { return "BINDING_MISMATCH" }
    $parsed = Get-VerdictObjects $Review.body
    if ($parsed.error) { return $parsed.error }
    $items = @($parsed.items)
    if ($items.Count -ne 1) { return "MISSING_OR_AMBIGUOUS" }
    $v = $items[0]
    $fields = @("schema","verdict","repo_id","repo_full_name","pr_number","head_commit_id","base_commit_id","policy_version","evidence_publication_commit_id","tested_source_commit_id")
    foreach ($name in $fields) {
        $value = $v.$name
        if ($null -eq $value -or [string]$value -eq "") { return "AMBIGUOUS" }
    }
    if ($v.verdict -notin @("ACCEPT","REJECT","INCONCLUSIVE")) { return "AMBIGUOUS" }
    if (-not (Test-CommitId $v.head_commit_id) -or -not (Test-CommitId $v.base_commit_id) -or -not (Test-CommitId $v.policy_version) -or -not (Test-CommitId $v.evidence_publication_commit_id) -or -not (Test-CommitId $v.tested_source_commit_id)) {
        return "AMBIGUOUS"
    }
    if ([int64]$v.repo_id -ne [int64]$Binding.repo_id) { return "BINDING_MISMATCH" }
    if ($v.repo_full_name -ne $Binding.repo_full_name) { return "BINDING_MISMATCH" }
    if ([int64]$v.pr_number -ne [int64]$Binding.pr_number) { return "BINDING_MISMATCH" }
    foreach ($name in @("head_commit_id","base_commit_id","policy_version","evidence_publication_commit_id","tested_source_commit_id")) {
        if ($v.$name -ne $Binding.$name) { return "BINDING_MISMATCH" }
    }
    return [string]$v.verdict
}

function Get-CtoGate($Review, $Owner, $Binding, $Pinned) {
    $technical = Get-TechnicalVerdict $Review $Binding $Pinned
    if ($technical -ne "ACCEPT") { return "FAIL" }
    if ($null -eq $Owner) { return "FAIL" }
    if ($Owner.decision -ne "ACKNOWLEDGE") { return "FAIL" }
    if ($Owner.PSObject.Properties.Name -contains "verdict") { return "FAIL" }
    $digest = Get-Sha256Text $Review.body
    if ($Owner.review_sha256 -ne $digest) { return "FAIL" }
    if ($Owner.review_id -ne $Review.review_id) { return "FAIL" }
    return "SUCCESS_ELIGIBLE"
}

function New-Nonce() {
    return @{ state = "UNUSED"; merge_calls = 0; revoke_requested = $false }
}

function Invoke-Reserve($Nonce) {
    if ($Nonce.state -ne "UNUSED") { return $false }
    $Nonce.state = "RESERVED"
    return $true
}

function Invoke-Revoke($Nonce) {
    if ($Nonce.state -eq "UNUSED" -or $Nonce.state -eq "RESERVED") {
        $Nonce.state = "REVOKED"
        return
    }
    if ($Nonce.state -eq "DISPATCHED" -or $Nonce.state -eq "DISPATCH_UNKNOWN") {
        $Nonce.revoke_requested = $true
    }
}

function Invoke-Linearize($Nonce, [bool]$ChecksOk) {
    if ($Nonce.state -ne "RESERVED") { return $false }
    if (-not $ChecksOk) {
        $Nonce.state = "REVOKED"
        return $false
    }
    $Nonce.state = "DISPATCHED"
    return $true
}

function Invoke-MergeHttp($Nonce, [string]$Outcome) {
    if ($Nonce.state -ne "DISPATCHED") { return "NO_CALL" }
    $Nonce.merge_calls = [int]$Nonce.merge_calls + 1
    if ($Outcome -eq "success") { $Nonce.state = "CONSUMED"; return "CALLED" }
    if ($Outcome -eq "reject") { $Nonce.state = "MERGE_REJECTED"; return "CALLED" }
    $Nonce.state = "DISPATCH_UNKNOWN"
    return "CALLED"
}

function Invoke-Crash($Nonce) {
    if ($Nonce.state -eq "DISPATCHED") { $Nonce.state = "DISPATCH_UNKNOWN" }
}

function Invoke-Recover($Nonce, [string]$Observed) {
    if ($Nonce.state -ne "DISPATCH_UNKNOWN") { return }
    if ($Observed -eq "merged") { $Nonce.state = "CONSUMED"; return }
    if ($Observed -eq "definitive_reject") { $Nonce.state = "MERGE_REJECTED"; return }
    if ($Observed -eq "merged_wrong_base") { $Nonce.state = "MERGE_UNCONFIRMED"; return }
}

function Test-AllowlistedPath([string]$Path, $Prefixes) {
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    $norm = $Path.Replace("\", "/")
    if ($norm.StartsWith("/") -or $norm.Contains(":")) { return $false }
    foreach ($part in $norm.Split("/")) {
        if ($part -eq "" -or $part -eq "." -or $part -eq "..") { return $false }
    }
    foreach ($prefix in @($Prefixes)) {
        $pre = ([string]$prefix).Replace("\", "/").TrimEnd("/")
        if ($norm -eq $pre -or $norm.StartsWith($pre + "/")) { return $true }
    }
    return $false
}

function Get-DocumentPosture($Doc) {
    $reasons = New-Object System.Collections.Generic.List[string]
    foreach ($set in @($Doc.authorized_ruleset, $Doc.conditional_restrict_updates_ruleset)) {
        if ($null -eq $set) { continue }
        $hasChecks = $false
        $hasUpdate = $false
        foreach ($rule in @($set.rules)) {
            if ($rule.type -eq "required_status_checks") {
                $hasChecks = $true
                foreach ($item in @($rule.parameters.required_status_checks)) {
                    if ($null -ne $item.integration_id -and [string]$item.integration_id -eq "0") { $reasons.Add("integration_zero") }
                    $applicable = $false
                    if ($set.PSObject.Properties.Name -contains "applicable") { $applicable = [bool]$set.applicable }
                    if ($applicable -and ($null -eq $item.integration_id)) { $reasons.Add("integration_unbound") }
                }
            }
            if ($rule.type -eq "update") {
                $hasUpdate = $true
                if ($null -eq $rule.parameters -or $null -eq $rule.PSObject.Properties.Name) { $reasons.Add("update_param") }
                elseif ($null -eq $rule.parameters.PSObject.Properties["update_allows_fetch_and_merge"]) { $reasons.Add("update_param") }
            }
        }
        $bypassCount = @($set.bypass_actors).Count
        if ($hasChecks -and $bypassCount -gt 0) { $reasons.Add("checks_bypass") }
        if ($hasChecks -and $hasUpdate -and $bypassCount -gt 0) { $reasons.Add("combined") }
        foreach ($actor in @($set.bypass_actors)) {
            if ($null -ne $actor.actor_id -and [string]$actor.actor_id -eq "0") { $reasons.Add("actor_zero") }
        }
    }
    if ($reasons.Count -gt 0) { return "REJECT" }
    if ($Doc.do_not_post -eq $true) { return "NOT_APPLICABLE" }
    return "WOULD_POST"
}

function Test-Semantic($Manifest, $Policy, $Blobs, $DiffPaths) {
    $reasons = @()
    $requiredTests = @($Policy.tests)
    $seen = @{}
    foreach ($row in @($Manifest.results)) {
        if ($seen.ContainsKey($row.test_id)) { $reasons += "duplicate" }
        $seen[$row.test_id] = $true
        if ($requiredTests -notcontains $row.test_id) { $reasons += "forged" }
        if ($row.status -notin @("PASS","FAIL")) { $reasons += "status" }
        if ($row.status -eq "PASS" -and [int]$row.exit_code -ne 0) { $reasons += "exit" }
        if ($row.status -eq "FAIL" -and [int]$row.exit_code -eq 0) { $reasons += "exit" }
        if ($row.status -eq "FAIL") { $reasons += "failed_test" }
    }
    foreach ($id in $requiredTests) {
        if (-not $seen.ContainsKey($id)) { $reasons += "missing_test" }
    }
    foreach ($req in $Policy.requirements.PSObject.Properties) {
        foreach ($id in @($req.Value)) {
            $row = @($Manifest.results) | Where-Object { $_.test_id -eq $id } | Select-Object -First 1
            if ($null -eq $row -or $row.status -ne "PASS") { $reasons += "uncovered" }
        }
    }
    if (@($Manifest.blocking_findings).Count -ne 0) { $reasons += "finding" }
    foreach ($gate in @($Policy.gates)) {
        $match = @($Manifest.quality_gates) | Where-Object { $_.id -eq $gate } | Select-Object -First 1
        if ($null -eq $match -or $match.status -ne "PASS") { $reasons += "gate" }
    }
    if ($Manifest.head_commit_id -ne $Manifest.evidence_publication_commit_id) { $reasons += "publication" }
    foreach ($name in @("tested_source_commit_id","evidence_publication_commit_id","head_commit_id","base_commit_id")) {
        if (-not (Test-CommitId ([string]$Manifest.$name))) { $reasons += "identifier" }
    }
    $manifestAllow = $null
    if ($Manifest.PSObject.Properties.Name -contains "allowlist") { $manifestAllow = $Manifest.allowlist }
    foreach ($path in @($DiffPaths)) {
        if (-not (Test-AllowlistedPath ([string]$path) $Policy.allowlist)) { $reasons += "source_drift" }
        if ($null -ne $manifestAllow -and (Test-AllowlistedPath ([string]$path) $manifestAllow) -and -not (Test-AllowlistedPath ([string]$path) $Policy.allowlist)) {
            $reasons += "policy_override"
        }
    }
    foreach ($artifact in @($Policy.artifacts)) {
        $listed = @($Manifest.artifacts) | Where-Object { $_.path -eq $artifact } | Select-Object -First 1
        if ($null -eq $listed) { $reasons += "artifact" ; continue }
        $actual = $Blobs.$artifact
        if ($null -eq $actual) { $reasons += "artifact" ; continue }
        $digest = Get-Sha256Text $actual
        if ($listed.git_blob_sha256 -ne $digest) { $reasons += "digest" }
    }
    $provenance = $Manifest.provenance
    foreach ($name in @("runner_host","utc_start","utc_end")) {
        if ($null -eq $provenance -or $null -eq $provenance.$name -or [string]$provenance.$name -eq "") { $reasons += "provenance" }
    }
    $verdict = "FAIL"
    if ($reasons.Count -eq 0) { $verdict = "PASS_SEMANTIC" }
    return @{ verdict = $verdict; execution_proof = "NOT_PROVEN"; reasons = $reasons }
}

$doc = Get-Content -Raw -Path $CasesPath | ConvertFrom-Json
$rules = Get-Content -Raw -Path $RulesPath | ConvertFrom-Json
$rows = @()
$failed = 0

function Add-Result([string]$Id, [string]$Expected, [string]$Actual) {
    $script:rows += [pscustomobject]@{ id = $Id; expected = $Expected; actual = $Actual; status = $(if ($Expected -eq $Actual) { "PASS" } else { "FAIL" }) }
    if ($Expected -ne $Actual) { $script:failed++ }
}

foreach ($case in @($doc.verdict_cases)) {
    $owner = $case.owner
    if ($null -ne $owner -and $owner.review_sha256 -eq "MATCH") {
        $owner.review_sha256 = Get-Sha256Text $case.review.body
    }
    if ($null -ne $owner -and $owner.review_sha256 -eq "MISMATCH") {
        $owner.review_sha256 = ("0" * 64)
    }
    $actual = Get-CtoGate $case.review $owner $doc.binding $doc.pinned
    Add-Result $case.id $case.expected $actual
}

foreach ($case in @($doc.transition_cases)) {
    $nonce = New-Nonce
    $callsBeforeRecover = 0
    foreach ($step in @($case.steps)) {
        switch ($step.op) {
            "reserve" { [void](Invoke-Reserve $nonce) }
            "revoke" { Invoke-Revoke $nonce }
            "linearize" { [void](Invoke-Linearize $nonce ([bool]$step.checks_ok)) }
            "http" { [void](Invoke-MergeHttp $nonce $step.outcome) }
            "crash" { Invoke-Crash $nonce }
            "recover" { Invoke-Recover $nonce $step.observed }
            "lock_blocked" {
                $holder = New-Nonce
                [void](Invoke-Reserve $holder)
                [void](Invoke-Linearize $holder $true)
                if ($holder.state -ne "DISPATCHED" -and $holder.state -ne "DISPATCH_UNKNOWN") {
                    [void](Invoke-Linearize $nonce $true)
                }
            }
        }
    }
    $actual = "{0}|calls={1}" -f $nonce.state, $nonce.merge_calls
    Add-Result $case.id $case.expected $actual
}

foreach ($case in @($doc.semantic_cases)) {
    $blobMap = @{}
    foreach ($blob in @($case.blobs)) { $blobMap[$blob.path] = [string]$blob.bytes }
    foreach ($artifact in @($case.manifest.artifacts)) {
        if ($artifact.git_blob_sha256 -eq "MATCH") {
            $artifact.git_blob_sha256 = Get-Sha256Text ([string]$blobMap[$artifact.path])
        }
        if ($artifact.git_blob_sha256 -eq "MISMATCH") {
            $artifact.git_blob_sha256 = ("ab" * 32)
        }
    }
    $result = Test-Semantic $case.manifest $doc.policy $blobMap $case.diff_paths
    $actual = "{0}|{1}" -f $result.verdict, $result.execution_proof
    Add-Result $case.id $case.expected $actual
}

$checksBypass = @($rules.authorized_ruleset.bypass_actors).Count
Add-Result "SCH-001" "0" ([string]$checksBypass)
$actor = $rules.conditional_restrict_updates_ruleset.bypass_actors[0]
Add-Result "SCH-002" "null" $(if ($null -eq $actor.actor_id) { "null" } else { [string]$actor.actor_id })
Add-Result "SCH-003" "False" ([string]$rules.permissions_authorized.contents_write)
$update = @($rules.conditional_restrict_updates_ruleset.rules) | Where-Object { $_.type -eq "update" } | Select-Object -First 1
$hasFlag = $null -ne $update.parameters.update_allows_fetch_and_merge
Add-Result "SCH-004" "True" ([string]$hasFlag)
Add-Result "SCH-005" "False" ([string]$rules.conditional_restrict_updates_ruleset.applicable)
Add-Result "SCH-006" "False" ([string]$rules.authorized_ruleset.applicable)
$integrationZero = $false
foreach ($check in @($rules.authorized_ruleset.rules)) {
    if ($check.type -ne "required_status_checks") { continue }
    foreach ($item in @($check.parameters.required_status_checks)) {
        if ($item.integration_id -eq 0) { $integrationZero = $true }
    }
}
Add-Result "SCH-007" "False" ([string]$integrationZero)
Add-Result "SCH-008" "NOT_APPLICABLE" (Get-DocumentPosture $rules)

function New-BadSketch([string]$Kind) {
    $base = Get-Content -Raw -Path $RulesPath | ConvertFrom-Json
    if ($Kind -eq "actor_zero") { $base.conditional_restrict_updates_ruleset.bypass_actors[0].actor_id = 0 }
    if ($Kind -eq "checks_bypass") {
        $base.authorized_ruleset.bypass_actors = @([pscustomobject]@{ actor_id = 1; actor_type = "Integration"; bypass_mode = "pull_request" })
    }
    if ($Kind -eq "combined") {
        $base.authorized_ruleset.rules += [pscustomobject]@{ type = "update"; parameters = [pscustomobject]@{ update_allows_fetch_and_merge = $false } }
        $base.authorized_ruleset.bypass_actors = @([pscustomobject]@{ actor_id = 1; actor_type = "Integration"; bypass_mode = "pull_request" })
    }
    if ($Kind -eq "update_param") { $base.conditional_restrict_updates_ruleset.rules = @([pscustomobject]@{ type = "update" }) }
    if ($Kind -eq "integration_zero") {
        $base.authorized_ruleset.rules[1].parameters.required_status_checks[0].integration_id = 0
    }
    return $base
}

Add-Result "SCH-N1" "REJECT" (Get-DocumentPosture (New-BadSketch "actor_zero"))
Add-Result "SCH-N2" "REJECT" (Get-DocumentPosture (New-BadSketch "checks_bypass"))
Add-Result "SCH-N3" "REJECT" (Get-DocumentPosture (New-BadSketch "combined"))
Add-Result "SCH-N4" "REJECT" (Get-DocumentPosture (New-BadSketch "update_param"))
Add-Result "SCH-N5" "REJECT" (Get-DocumentPosture (New-BadSketch "integration_zero"))

function Invoke-TempGitEquivalence {
    $tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("r3git" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Force -Path (Join-Path $tmp "src") | Out-Null
    New-Item -ItemType Directory -Force -Path (Join-Path $tmp "evidence") | Out-Null
    try {
        [System.IO.File]::WriteAllText((Join-Path $tmp "src\a.txt"), "v1`n")
        & git -C $tmp -c core.autocrlf=false init -q
        if ($LASTEXITCODE -ne 0) { throw "git init failed" }
        & git -C $tmp -c core.autocrlf=false add -- "src/a.txt"
        & git -C $tmp -c user.email=fixture@example.invalid -c user.name=fixture -c core.autocrlf=false commit -q -m "source"
        if ($LASTEXITCODE -ne 0) { throw "source commit failed" }
        $source = (& git -C $tmp rev-parse HEAD).Trim()
        [System.IO.File]::WriteAllText((Join-Path $tmp "evidence\log.txt"), "e`n")
        & git -C $tmp -c core.autocrlf=false add -- "evidence/log.txt"
        & git -C $tmp -c user.email=fixture@example.invalid -c user.name=fixture -c core.autocrlf=false commit -q -m "evidence"
        if ($LASTEXITCODE -ne 0) { throw "evidence commit failed" }
        $pub = (& git -C $tmp rev-parse HEAD).Trim()
        $allowedDiff = @(& git -C $tmp diff --name-only $source $pub)
        $allowedBad = @($allowedDiff | Where-Object { -not (Test-AllowlistedPath $_ @("evidence/")) })
        $allowOk = ($allowedBad.Count -eq 0 -and $allowedDiff.Count -ge 1 -and $source -ne $pub)
        [System.IO.File]::WriteAllText((Join-Path $tmp "src\a.txt"), "v2`n")
        & git -C $tmp -c core.autocrlf=false add -- "src/a.txt"
        & git -C $tmp -c user.email=fixture@example.invalid -c user.name=fixture -c core.autocrlf=false commit -q -m "drift"
        if ($LASTEXITCODE -ne 0) { throw "drift commit failed" }
        $drift = (& git -C $tmp rev-parse HEAD).Trim()
        $driftDiff = @(& git -C $tmp diff --name-only $source $drift)
        $driftHit = @($driftDiff | Where-Object { $_ -replace '\\','/' -eq "src/a.txt" })
        $driftOk = ($driftHit.Count -eq 1)
        if ($allowOk -and $driftOk) { return "ALLOW_ONLY|DRIFT_DETECTED" }
        return "FAIL"
    } finally {
        if (Test-Path $tmp) { Remove-Item -Recurse -Force $tmp }
    }
}

Add-Result "GIT-001" "ALLOW_ONLY|DRIFT_DETECTED" (Invoke-TempGitEquivalence)

$path = Join-Path $OutDir "fixture_results.csv"
$rows | Export-Csv -Path $path -NoTypeInformation -Encoding ASCII
Write-Output ("fixtures={0} failed={1} csv={2}" -f $rows.Count, $failed, $path)
if ($failed -ne 0) { exit 1 }
exit 0
