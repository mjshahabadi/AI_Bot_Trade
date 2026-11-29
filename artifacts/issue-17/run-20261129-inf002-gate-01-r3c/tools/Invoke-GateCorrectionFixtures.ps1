# Requires Windows PowerShell 5.1
# Bounded R3-F01..F04 fixtures. They do not authenticate a review, merge a pull request, or prove GitHub enforcement.
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$OutDir = Join-Path $Root "inspections"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

function Get-Sha256Text([string]$Text) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { return ([System.BitConverter]::ToString($sha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($Text)))).Replace("-", "").ToLowerInvariant() }
    finally { $sha.Dispose() }
}

function Test-CommitId([string]$Value) { return $Value -match '^[0-9a-f]{40}$' }
function Test-Digest([string]$Value) { return $Value -match '^[0-9a-f]{64}$' }

function Get-VerdictObjects([string]$Body) {
    $rx = [regex]'```json\s*(\{[\s\S]*?\})\s*```'
    $found = @()
    foreach ($m in $rx.Matches($Body)) {
        $raw = $m.Groups[1].Value.Trim()
        if ($raw -notmatch '"schema"') { continue }
        $keys = @([regex]::Matches($raw, '"((?:\\.|[^"\\])*)"\s*:') | ForEach-Object { $_.Groups[1].Value })
        if ((@($keys | Group-Object | Where-Object { $_.Count -gt 1 })).Count -gt 0) { return @{ error = "AMBIGUOUS" } }
        $allowed = @("schema","verdict","repo_id","repo_full_name","pr_number","head_commit_id","base_commit_id","policy_version","evidence_publication_commit_id","tested_source_commit_id")
        foreach ($key in $keys) { if ($allowed -notcontains $key) { return @{ error = "AMBIGUOUS" } } }
        foreach ($key in $allowed) { if ($keys -notcontains $key) { return @{ error = "AMBIGUOUS" } } }
        if ($raw -match '"repo_id"\s*:\s*"' -or $raw -notmatch '"repo_id"\s*:\s*-?\d+(?!\.)') { return @{ error = "AMBIGUOUS" } }
        if ($raw -match '"pr_number"\s*:\s*"' -or $raw -notmatch '"pr_number"\s*:\s*-?\d+(?!\.)') { return @{ error = "AMBIGUOUS" } }
        if (-not [regex]::IsMatch($raw, '"schema"\s*:\s*"cto-verdict-v1"')) { return @{ error = "AMBIGUOUS" } }
        if (-not [regex]::IsMatch($raw, '"verdict"\s*:\s*"(ACCEPT|REJECT|INCONCLUSIVE)"')) { return @{ error = "AMBIGUOUS" } }
        foreach ($name in @("head_commit_id","base_commit_id","policy_version","evidence_publication_commit_id","tested_source_commit_id","repo_full_name")) {
            if ($raw -notmatch ('"' + $name + '"\s*:\s*"')) { return @{ error = "AMBIGUOUS" } }
        }
        try { $obj = $raw | ConvertFrom-Json } catch { return @{ error = "AMBIGUOUS" } }
        $found += $obj
    }
    return @{ error = $null; items = $found }
}

function Get-TechnicalVerdict($Review, $Binding, $Pinned) {
    if ($Review.state -eq "DISMISSED") { return "DISMISSED" }
    if ($Review.login -ne $Pinned.login -or [string]$Review.user_id -ne [string]$Pinned.id -or $Review.node_id -ne $Pinned.node_id -or $Review.type -ne $Pinned.type) { return "WRONG_IDENTITY" }
    if ($Review.commit_id -ne $Binding.head_commit_id) { return "BINDING_MISMATCH" }
    $parsed = Get-VerdictObjects $Review.body
    if ($parsed.error) { return $parsed.error }
    $items = @($parsed.items | Where-Object { $null -ne $_ })
    if ($items.Count -ne 1) { return "MISSING_OR_AMBIGUOUS" }
    $v = $items[0]
    if (-not (Test-CommitId $v.head_commit_id) -or -not (Test-CommitId $v.base_commit_id) -or -not (Test-CommitId $v.policy_version) -or -not (Test-CommitId $v.evidence_publication_commit_id) -or -not (Test-CommitId $v.tested_source_commit_id)) { return "AMBIGUOUS" }
    if ([string]$v.repo_id -ne [string]$Binding.repo_id) { return "BINDING_MISMATCH" }
    if ($v.repo_full_name -ne $Binding.repo_full_name) { return "BINDING_MISMATCH" }
    if ([string]$v.pr_number -ne [string]$Binding.pr_number) { return "BINDING_MISMATCH" }
    foreach ($name in @("head_commit_id","base_commit_id","policy_version","evidence_publication_commit_id","tested_source_commit_id")) {
        if ($v.$name -ne $Binding.$name) { return "BINDING_MISMATCH" }
    }
    return [string]$v.verdict
}

function Get-CtoGate($Review, $Owner, $Binding, $Pinned, $Semantic, $Trusted) {
    # This function never returns CHECK_SUCCESS. Signature verification belongs to #18.
    $technical = Get-TechnicalVerdict $Review $Binding $Pinned
    if ($technical -ne "ACCEPT") { return $technical }
    if ($Semantic -ne "PASS_SEMANTIC") { return "SEMANTIC_BLOCKED" }
    if ($null -eq $Owner -or $Owner.decision -ne "ACKNOWLEDGE" -or ($Owner.PSObject.Properties.Name -contains "verdict")) { return "ACK_INELIGIBLE" }
    if ($Owner.review_sha256 -ne (Get-Sha256Text $Review.body) -or [string]$Owner.review_id -ne [string]$Review.review_id) { return "ACK_INELIGIBLE" }
    if ($Trusted.expired -eq $true) { return "EXPIRED" }
    if ($Trusted.revoked -eq $true) { return "REVOKED" }
    return "ELIGIBLE_UNAUTHENTICATED"
}

function Test-ExitCodeValue($Row) {
    if ($Row.PSObject.Properties.Name -notcontains "exit_code") { return $false }
    $value = $Row.exit_code
    if ($null -eq $value -or $value -is [string] -or $value -is [bool] -or $value -is [double] -or $value -is [float]) { return $false }
    return ($value -is [int] -or $value -is [long] -or $value -is [decimal])
}

function Test-AllowlistedPath([string]$Path, $Prefixes) {
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    $norm = $Path.Replace("\", "/")
    if ($norm.StartsWith("/") -or $norm.Contains(":")) { return $false }
    foreach ($part in $norm.Split("/")) { if ($part -eq "" -or $part -eq "." -or $part -eq "..") { return $false } }
    foreach ($prefix in @($Prefixes)) {
        $pre = ([string]$prefix).Replace("\", "/").TrimEnd("/")
        if ($norm.Equals($pre, [System.StringComparison]::Ordinal) -or $norm.StartsWith($pre + "/", [System.StringComparison]::Ordinal)) { return $true }
    }
    return $false
}

function Test-Semantic($Manifest, $Policy, $Blobs, $Diff, $Fetched) {
    $reasons = @()
    if ($null -eq $Diff -or $Diff.ok -ne $true) { $reasons += "git_failure" }
    if ($Manifest.tested_source_commit_id -eq $Manifest.evidence_publication_commit_id) { $reasons += "self_reference" }
    foreach ($name in @("head_commit_id","base_commit_id","evidence_publication_commit_id","tested_source_commit_id")) {
        if ($Manifest.$name -ne $Fetched.$name) { $reasons += "fetched_binding" }
    }
    if ($Manifest.PSObject.Properties.Name -notcontains "manifest_path" -or -not (Test-AllowlistedPath $Manifest.manifest_path $Policy.allowlist)) { $reasons += "manifest_path" }
    if ($Diff.manifest_in_source -eq $true) { $reasons += "self_reference" }
    $seen = @{}
    foreach ($row in @($Manifest.results)) {
        if ($seen.ContainsKey([string]$row.test_id)) { $reasons += "duplicate_test" }
        $seen[[string]$row.test_id] = $true
        if (@($Policy.tests) -notcontains $row.test_id) { $reasons += "forged" }
        if (-not (Test-ExitCodeValue $row)) { $reasons += "exit_type" }
        elseif ($row.status -eq "PASS" -and [int]$row.exit_code -ne 0) { $reasons += "exit" }
        elseif ($row.status -eq "FAIL" -and [int]$row.exit_code -eq 0) { $reasons += "exit" }
        if ($row.status -eq "FAIL") { $reasons += "failed_test" }
        $mapped = @($Policy.map.($row.test_id))
        $claimed = @($row.requirement_ids)
        if (($mapped -join ",") -ne ($claimed -join ",")) { $reasons += "mapping" }
    }
    foreach ($id in @($Policy.tests)) { if (-not $seen.ContainsKey([string]$id)) { $reasons += "missing_test" } }
    $gateIds = @{}
    foreach ($gate in @($Manifest.quality_gates)) {
        if ($gateIds.ContainsKey([string]$gate.id)) { $reasons += "duplicate_gate" }
        $gateIds[[string]$gate.id] = $true
        if ($gate.status -ne "PASS") { $reasons += "gate" }
    }
    foreach ($id in @($Policy.gates)) { if (-not $gateIds.ContainsKey([string]$id)) { $reasons += "gate" } }
    $paths = @{}
    foreach ($artifact in @($Manifest.artifacts)) {
        if ($paths.ContainsKey([string]$artifact.path)) { $reasons += "duplicate_artifact" }
        $paths[[string]$artifact.path] = $true
        if (-not (Test-Digest ([string]$artifact.git_blob_sha256))) { $reasons += "digest" }
        elseif ($Blobs.ContainsKey([string]$artifact.path) -and (Get-Sha256Text ([string]$Blobs[[string]$artifact.path])) -ne [string]$artifact.git_blob_sha256) { $reasons += "digest" }
    }
    foreach ($artifact in @($Policy.artifacts)) { if (-not $paths.ContainsKey([string]$artifact)) { $reasons += "artifact" } }
    if ($Diff.ok -eq $true) {
        foreach ($path in @($Diff.paths)) { if (-not (Test-AllowlistedPath ([string]$path) $Policy.allowlist)) { $reasons += "source_drift" } }
    }
    $verdict = "FAIL"
    if ($reasons.Count -eq 0) { $verdict = "PASS_SEMANTIC" }
    return @{ verdict = $verdict; execution_proof = "NOT_PROVEN"; reasons = ($reasons -join ",") }
}

function New-Nonce($Binding) {
    return @{ state = "UNUSED"; merge_calls = 0; response = $null; authorized_base = $Binding.base; authorized_head = $Binding.head; frozen = $false }
}
function Invoke-Reserve($Nonce) { if ($Nonce.state -ne "UNUSED") { return $false }; $Nonce.state = "RESERVED"; return $true }
function Invoke-Linearize($Nonce) { if ($Nonce.state -ne "RESERVED") { return $false }; $Nonce.state = "DISPATCHED"; return $true }
function Invoke-HttpResponse($Nonce, [string]$Class) {
    if ($Nonce.frozen -or $Nonce.state -ne "DISPATCHED") { return "NO_CALL" }
    $Nonce.merge_calls = [int]$Nonce.merge_calls + 1
    $Nonce.response = $Class
    if ($Class -eq "success" -or $Class -eq "reject") { $Nonce.state = "AWAITING_CONFIRMATION" }
    elseif ($Class -eq "queued") { $Nonce.state = "QUEUED" }
    else { $Nonce.state = "DISPATCH_UNKNOWN" }
    return "CALLED"
}
function Invoke-Confirm($Nonce, $Confirm) {
    if ($null -eq $Confirm) { return }
    if ($Nonce.state -ne "AWAITING_CONFIRMATION" -and $Nonce.state -ne "DISPATCH_UNKNOWN") { return }
    $parentsMatch = ($Confirm.parent0 -eq $Nonce.authorized_base -and $Confirm.parent1 -eq $Nonce.authorized_head)
    if ($Confirm.pr_merged -eq $true -and $parentsMatch -and (Test-CommitId ([string]$Confirm.merge_commit))) {
        $Nonce.state = "CONSUMED"
        return
    }
    if ($Nonce.response -eq "reject" -and $Confirm.pr_merged -eq $false -and $Confirm.observed_head -eq $Nonce.authorized_head) {
        $Nonce.state = "MERGE_REJECTED"
        return
    }
    $Nonce.state = "MERGE_UNCONFIRMED"
    $Nonce.frozen = $true
}
function Invoke-OutageReconcile($Nonce) {
    if ($Nonce.state -eq "QUEUED" -or $Nonce.state -eq "MERGE_UNCONFIRMED") { $Nonce.state = "FREEZE"; $Nonce.frozen = $true }
}
function Invoke-Competing($Holder) {
    $busy = @("DISPATCHED","AWAITING_CONFIRMATION","DISPATCH_UNKNOWN","QUEUED","FREEZE","MERGE_UNCONFIRMED","CONSUMED")
    if ($busy -contains $Holder.state) { return "NO_CALL" }
    return "FREE"
}

function Invoke-GitRaw([string]$Repo, [string]$Arguments) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "git"
    $psi.Arguments = "-C `"$Repo`" $Arguments"
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $process = New-Object System.Diagnostics.Process
    $process.StartInfo = $psi
    [void]$process.Start()
    $memory = New-Object System.IO.MemoryStream
    $process.StandardOutput.BaseStream.CopyTo($memory)
    [void]$process.StandardError.ReadToEnd()
    $process.WaitForExit()
    return @{ code = $process.ExitCode; bytes = $memory.ToArray() }
}
function Get-NulPaths($Bytes) {
    $text = [System.Text.Encoding]::UTF8.GetString($Bytes)
    return @($text.Split([char]0) | Where-Object { $_ -ne "" })
}
function Get-NoRenameDiff($Repo, $From, $To) {
    $raw = Invoke-GitRaw $Repo "-c core.quotepath=false diff -z --name-status --no-renames $From $To"
    if ($raw.code -ne 0) { return @{ ok = $false; paths = @(); manifest_in_source = $false } }
    $tokens = Get-NulPaths $raw.bytes
    $paths = @()
    for ($i = 0; $i -lt $tokens.Count; $i++) {
        $token = $tokens[$i]
        if ($token.StartsWith("R") -or $token.StartsWith("C")) { return @{ ok = $false; paths = @("rename-detection-unexpected"); manifest_in_source = $false } }
        if ($token -match '^[A-Z]$' -and ($i + 1) -lt $tokens.Count) { $paths += $tokens[$i + 1]; $i++ }
    }
    return @{ ok = $true; paths = $paths; manifest_in_source = $false }
}

$Binding = @{
    repo_id = 1468659318; repo_full_name = "mjshahabadi/AI_Bot_Trade"; pr_number = 15
    head_commit_id = "8224d7efa84acac14cb5d54e40040f535b811f28"
    base_commit_id = "aebe8cd62aaf15f84d4001f15a8b828c92202b77"
    policy_version = "cccccccccccccccccccccccccccccccccccccccc"
    evidence_publication_commit_id = "dddddddddddddddddddddddddddddddddddddddd"
    tested_source_commit_id = "eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee"
}
$Pinned = @{ login = "chatgpt-codex-connector[bot]"; id = 199175422; node_id = "BOT_kgDOC98s_g"; type = "Bot" }
function New-Body([string]$VerdictJson) { return "Record.`n``````json`n$VerdictJson`n``````n" }
$GoodJson = '{"schema":"cto-verdict-v1","verdict":"ACCEPT","repo_id":1468659318,"repo_full_name":"mjshahabadi/AI_Bot_Trade","pr_number":15,"head_commit_id":"8224d7efa84acac14cb5d54e40040f535b811f28","base_commit_id":"aebe8cd62aaf15f84d4001f15a8b828c92202b77","policy_version":"cccccccccccccccccccccccccccccccccccccccc","evidence_publication_commit_id":"dddddddddddddddddddddddddddddddddddddddd","tested_source_commit_id":"eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee"}'
function New-Review([string]$Json, [string]$State) {
    return [pscustomobject]@{ review_id = 101; user_id = 199175422; node_id = "BOT_kgDOC98s_g"; login = "chatgpt-codex-connector[bot]"; type = "Bot"; state = $State; commit_id = $Binding.head_commit_id; body = (New-Body $Json) }
}
function New-Ack($Review, [string]$Mode) {
    $digest = Get-Sha256Text $Review.body
    if ($Mode -eq "forged") { $digest = ("ab" * 32) }
    return [pscustomobject]@{ decision = "ACKNOWLEDGE"; review_id = 101; review_sha256 = $digest }
}
$Trusted = @{ expired = $false; revoked = $false; signature_verified = $false }

$rows = @(); $failed = 0
function Add-Result([string]$Id, [string]$Expected, [string]$Actual) {
    $status = "FAIL"; if ($Expected -eq $Actual) { $status = "PASS" } else { $script:failed++ }
    $script:rows += [pscustomobject]@{ id = $Id; expected = $Expected; actual = $Actual; status = $status; class = "local_fixture" }
}

$review = New-Review $GoodJson "COMMENTED"
Add-Result "V01" "DISMISSED" (Get-CtoGate (New-Review $GoodJson "DISMISSED") (New-Ack $review "match") $Binding $Pinned "PASS_SEMANTIC" $Trusted)
Add-Result "V02" "AMBIGUOUS" (Get-CtoGate (New-Review ($GoodJson.TrimEnd('}') + ',"extra":1}') "COMMENTED") (New-Ack $review "match") $Binding $Pinned "PASS_SEMANTIC" $Trusted)
Add-Result "V03" "AMBIGUOUS" (Get-CtoGate (New-Review ($GoodJson.Replace('"repo_id":1468659318','"repo_id":"1468659318"')) "COMMENTED") (New-Ack $review "match") $Binding $Pinned "PASS_SEMANTIC" $Trusted)
Add-Result "V04" "AMBIGUOUS" (Get-CtoGate (New-Review ($GoodJson.Replace('"verdict":"ACCEPT"','"verdict":"accept"')) "COMMENTED") (New-Ack $review "match") $Binding $Pinned "PASS_SEMANTIC" $Trusted)
Add-Result "V05" "AMBIGUOUS" (Get-CtoGate (New-Review ($GoodJson.Replace('"schema":"cto-verdict-v1"','"schema":"CTO-VERDICT-V1"')) "COMMENTED") (New-Ack $review "match") $Binding $Pinned "PASS_SEMANTIC" $Trusted)
Add-Result "V06" "ACK_INELIGIBLE" (Get-CtoGate $review (New-Ack $review "forged") $Binding $Pinned "PASS_SEMANTIC" $Trusted)
Add-Result "V07" "SEMANTIC_BLOCKED" (Get-CtoGate $review (New-Ack $review "match") $Binding $Pinned "FAIL" $Trusted)
Add-Result "V08" "ELIGIBLE_UNAUTHENTICATED" (Get-CtoGate $review (New-Ack $review "match") $Binding $Pinned "PASS_SEMANTIC" $Trusted)
$forced = @{ expired = $false; revoked = $false; signature_verified = $true }
Add-Result "V09" "ELIGIBLE_UNAUTHENTICATED" (Get-CtoGate $review (New-Ack $review "match") $Binding $Pinned "PASS_SEMANTIC" $forced)
Add-Result "V10" "EXPIRED" (Get-CtoGate $review (New-Ack $review "match") $Binding $Pinned "PASS_SEMANTIC" @{ expired = $true; revoked = $false })
Add-Result "V11" "REVOKED" (Get-CtoGate $review (New-Ack $review "match") $Binding $Pinned "PASS_SEMANTIC" @{ expired = $false; revoked = $true })
Add-Result "V12" "REJECT" (Get-CtoGate (New-Review ($GoodJson.Replace('"verdict":"ACCEPT"','"verdict":"REJECT"')) "COMMENTED") (New-Ack $review "match") $Binding $Pinned "PASS_SEMANTIC" $Trusted)

$Policy = @{ tests = @("SEM-T1"); gates = @("G1"); artifacts = @("evidence/a.txt"); allowlist = @("evidence/"); map = @{ "SEM-T1" = @("REQ-1") } }
$Blob = "evidence-bytes"
$Digest = Get-Sha256Text $Blob
function New-Manifest($ExitCode, $IncludeExit, $Gates, $Artifacts, $Head) {
    $row = [pscustomobject]@{ test_id = "SEM-T1"; status = "PASS"; requirement_ids = @("REQ-1") }
    if ($IncludeExit) { $row | Add-Member -NotePropertyName exit_code -NotePropertyValue $ExitCode }
    return [pscustomobject]@{
        tested_source_commit_id = $Binding.tested_source_commit_id
        evidence_publication_commit_id = $Binding.evidence_publication_commit_id
        head_commit_id = $Head
        base_commit_id = $Binding.base_commit_id
        manifest_path = "evidence/manifest.json"
        results = @($row)
        quality_gates = $Gates
        artifacts = $Artifacts
    }
}
$goodDiff = @{ ok = $true; paths = @("evidence/log.txt","evidence/manifest.json"); manifest_in_source = $false }
$fetched = @{ head_commit_id = $Binding.head_commit_id; base_commit_id = $Binding.base_commit_id; evidence_publication_commit_id = $Binding.evidence_publication_commit_id; tested_source_commit_id = $Binding.tested_source_commit_id }
$blobs = @{ "evidence/a.txt" = $Blob }
$gate = @([pscustomobject]@{ id = "G1"; status = "PASS" })
$art = @([pscustomobject]@{ path = "evidence/a.txt"; git_blob_sha256 = $Digest })
Add-Result "S01" "FAIL|NOT_PROVEN" ((Test-Semantic (New-Manifest 0 $false $gate $art $Binding.head_commit_id) $Policy $blobs $goodDiff $fetched).verdict + "|NOT_PROVEN")
Add-Result "S02" "FAIL|NOT_PROVEN" ((Test-Semantic (New-Manifest $null $true $gate $art $Binding.head_commit_id) $Policy $blobs $goodDiff $fetched).verdict + "|NOT_PROVEN")
Add-Result "S03" "FAIL|NOT_PROVEN" ((Test-Semantic (New-Manifest "0" $true $gate $art $Binding.head_commit_id) $Policy $blobs $goodDiff $fetched).verdict + "|NOT_PROVEN")
Add-Result "S04" "FAIL|NOT_PROVEN" ((Test-Semantic (New-Manifest 0 $true @([pscustomobject]@{id="G1";status="PASS"},[pscustomobject]@{id="G1";status="FAIL"}) $art $Binding.head_commit_id) $Policy $blobs $goodDiff $fetched).verdict + "|NOT_PROVEN")
Add-Result "S05" "FAIL|NOT_PROVEN" ((Test-Semantic (New-Manifest 0 $true $gate @([pscustomobject]@{path="evidence/a.txt";git_blob_sha256=$Digest},[pscustomobject]@{path="evidence/a.txt";git_blob_sha256=("cd"*32)}) $Binding.head_commit_id) $Policy $blobs $goodDiff $fetched).verdict + "|NOT_PROVEN")
Add-Result "S06" "FAIL|NOT_PROVEN" ((Test-Semantic (New-Manifest 0 $true $gate $art ("a"*40)) $Policy $blobs $goodDiff $fetched).verdict + "|NOT_PROVEN")
Add-Result "S07" "FAIL|NOT_PROVEN" ((Test-Semantic (New-Manifest 0 $true $gate @([pscustomobject]@{path="evidence/a.txt";git_blob_sha256="ZZ"}) $Binding.head_commit_id) $Policy $blobs $goodDiff $fetched).verdict + "|NOT_PROVEN")
Add-Result "S08" "PASS_SEMANTIC|NOT_PROVEN" ((Test-Semantic (New-Manifest 0 $true $gate $art $Binding.head_commit_id) $Policy $blobs $goodDiff $fetched).verdict + "|NOT_PROVEN")
$badMap = New-Manifest 0 $true $gate $art $Binding.head_commit_id
$badMap.results[0].requirement_ids = @("REQ-X")
Add-Result "S09" "FAIL|NOT_PROVEN" ((Test-Semantic $badMap $Policy $blobs $goodDiff $fetched).verdict + "|NOT_PROVEN")
$self = New-Manifest 0 $true $gate $art $Binding.head_commit_id
$self.tested_source_commit_id = $self.evidence_publication_commit_id
$fetchedSelf = @{ head_commit_id = $Binding.head_commit_id; base_commit_id = $Binding.base_commit_id; evidence_publication_commit_id = $self.evidence_publication_commit_id; tested_source_commit_id = $self.tested_source_commit_id }
Add-Result "S10" "FAIL|NOT_PROVEN" ((Test-Semantic $self $Policy $blobs $goodDiff $fetchedSelf).verdict + "|NOT_PROVEN")
Add-Result "S11" "FAIL|NOT_PROVEN" ((Test-Semantic (New-Manifest 0 $true $gate $art $Binding.head_commit_id) $Policy $blobs @{ ok = $false; paths = @(); manifest_in_source = $false } $fetched).verdict + "|NOT_PROVEN")
Add-Result "S12" "FAIL|NOT_PROVEN" ((Test-Semantic (New-Manifest 0 $true $gate $art $Binding.head_commit_id) $Policy $blobs @{ ok = $true; paths = @("Evidence/log.txt"); manifest_in_source = $false } $fetched).verdict + "|NOT_PROVEN")

function Invoke-TempRepo {
    $tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("r3c" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Force -Path (Join-Path $tmp "src"), (Join-Path $tmp "evidence") | Out-Null
    $git = { param($argsLine) Invoke-GitRaw $tmp $argsLine }
    try {
        [System.IO.File]::WriteAllText((Join-Path $tmp "src\a.txt"), "v1`n")
        if ((Invoke-GitRaw $tmp "-c core.autocrlf=false init -q").code -ne 0) { throw "init" }
        [void](Invoke-GitRaw $tmp "-c core.autocrlf=false add -- src/a.txt")
        if ((Invoke-GitRaw $tmp "-c user.email=fixture@example.invalid -c user.name=fixture -c core.autocrlf=false commit -q -m source").code -ne 0) { throw "source" }
        $source = ([System.Text.Encoding]::UTF8.GetString((Invoke-GitRaw $tmp "rev-parse HEAD").bytes)).Trim()
        & git -C $tmp mv -- "src/a.txt" "evidence/a.txt"
        if ((Invoke-GitRaw $tmp "-c user.email=fixture@example.invalid -c user.name=fixture -c core.autocrlf=false commit -q -m rename").code -ne 0) { throw "rename" }
        $renamed = ([System.Text.Encoding]::UTF8.GetString((Invoke-GitRaw $tmp "rev-parse HEAD").bytes)).Trim()
        $renameDiff = Get-NoRenameDiff $tmp $source $renamed
        $renameDrift = ($renameDiff.ok -and (@($renameDiff.paths) -contains "src/a.txt"))
        $bad = Get-NoRenameDiff $tmp "not-a-rev" "not-a-rev"
        $failClosed = ($bad.ok -eq $false)
        $tmp2 = Join-Path ([System.IO.Path]::GetTempPath()) ("r3d" + [guid]::NewGuid().ToString("N"))
        New-Item -ItemType Directory -Force -Path (Join-Path $tmp2 "evidence") | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $tmp2 "evidence\note.txt"), "s`n")
        [void](Invoke-GitRaw $tmp2 "-c core.autocrlf=false init -q")
        [void](Invoke-GitRaw $tmp2 "-c core.autocrlf=false add -- evidence/note.txt")
        [void](Invoke-GitRaw $tmp2 "-c user.email=fixture@example.invalid -c user.name=fixture -c core.autocrlf=false commit -q -m source")
        $source2 = ([System.Text.Encoding]::UTF8.GetString((Invoke-GitRaw $tmp2 "rev-parse HEAD").bytes)).Trim()
        [System.IO.File]::WriteAllText((Join-Path $tmp2 "evidence\manifest.json"), "{}`n")
        [void](Invoke-GitRaw $tmp2 "-c core.autocrlf=false add -- evidence/manifest.json")
        [void](Invoke-GitRaw $tmp2 "-c user.email=fixture@example.invalid -c user.name=fixture -c core.autocrlf=false commit -q -m manifest")
        $pub2 = ([System.Text.Encoding]::UTF8.GetString((Invoke-GitRaw $tmp2 "rev-parse HEAD").bytes)).Trim()
        $inSource = ((Invoke-GitRaw $tmp2 "cat-file -e ${source2}:evidence/manifest.json").code -eq 0)
        $pubDiff = Get-NoRenameDiff $tmp2 $source2 $pub2
        $pubOk = ($pubDiff.ok -and -not $inSource -and (@($pubDiff.paths) -contains "evidence/manifest.json"))
        $srcManifest = Join-Path $tmp2 "evidence\early.json"
        # manifest present in a fresh source commit
        $tmp3 = Join-Path ([System.IO.Path]::GetTempPath()) ("r3e" + [guid]::NewGuid().ToString("N"))
        New-Item -ItemType Directory -Force -Path (Join-Path $tmp3 "evidence") | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $tmp3 "evidence\manifest.json"), "{}`n")
        [void](Invoke-GitRaw $tmp3 "-c core.autocrlf=false init -q")
        [void](Invoke-GitRaw $tmp3 "-c core.autocrlf=false add -- evidence/manifest.json")
        [void](Invoke-GitRaw $tmp3 "-c user.email=fixture@example.invalid -c user.name=fixture -c core.autocrlf=false commit -q -m self")
        $selfSha = ([System.Text.Encoding]::UTF8.GetString((Invoke-GitRaw $tmp3 "rev-parse HEAD").bytes)).Trim()
        $selfPresent = ((Invoke-GitRaw $tmp3 "cat-file -e ${selfSha}:evidence/manifest.json").code -eq 0)
        Remove-Item -Recurse -Force $tmp2, $tmp3
        if ($renameDrift -and $failClosed -and $pubOk -and $selfPresent) { return "RENAME_DRIFT|FAIL_CLOSED|PUBLICATION_SEPARATE|SOURCE_CONTAINS_MANIFEST" }
        return "FAIL"
    } finally { if (Test-Path $tmp) { Remove-Item -Recurse -Force $tmp } }
}
Add-Result "G01" "RENAME_DRIFT|FAIL_CLOSED|PUBLICATION_SEPARATE|SOURCE_CONTAINS_MANIFEST" (Invoke-TempRepo)

$mergeBinding = @{ base = ("b"*40); head = ("a"*40) }
function New-Merge() { $n = New-Nonce $mergeBinding; [void](Invoke-Reserve $n); [void](Invoke-Linearize $n); return $n }
$n = New-Merge; [void](Invoke-HttpResponse $n "success"); Add-Result "M01" "AWAITING_CONFIRMATION|calls=1" ("{0}|calls={1}" -f $n.state, $n.merge_calls)
$n = New-Merge; [void](Invoke-HttpResponse $n "success"); Invoke-Confirm $n @{ pr_merged = $true; parent0 = ("c"*40); parent1 = $mergeBinding.head; merge_commit = ("d"*40); branch_tip = ("c"*40) }; Add-Result "M02" "MERGE_UNCONFIRMED|frozen=True" ("{0}|frozen={1}" -f $n.state, $n.frozen)
$n = New-Merge; [void](Invoke-HttpResponse $n "success"); Invoke-Confirm $n @{ pr_merged = $true; parent0 = $mergeBinding.base; parent1 = ("e"*40); merge_commit = ("d"*40); branch_tip = $mergeBinding.base }; Add-Result "M03" "MERGE_UNCONFIRMED|frozen=True" ("{0}|frozen={1}" -f $n.state, $n.frozen)
$n = New-Merge; [void](Invoke-HttpResponse $n "unknown"); Add-Result "M04" "DISPATCH_UNKNOWN|calls=1" ("{0}|calls={1}" -f $n.state, $n.merge_calls)
$n = New-Merge; [void](Invoke-HttpResponse $n "success"); Invoke-Confirm $n @{ pr_merged = $true; parent0 = $mergeBinding.base; parent1 = $mergeBinding.head; merge_commit = ("d"*40); branch_tip = ("f"*40) }; Add-Result "M05" "CONSUMED|calls=1" ("{0}|calls={1}" -f $n.state, $n.merge_calls)
$n = New-Merge; [void](Invoke-HttpResponse $n "success"); Add-Result "M06" "NO_CALL|calls=1" ((Invoke-Competing $n) + "|calls=" + $n.merge_calls)
$n = New-Merge; [void](Invoke-HttpResponse $n "queued"); Invoke-OutageReconcile $n; Add-Result "M07" "FREEZE|calls=1" ("{0}|calls={1}" -f $n.state, $n.merge_calls)
$n = New-Merge; [void](Invoke-HttpResponse $n "reject"); Add-Result "M08" "AWAITING_CONFIRMATION|calls=1" ("{0}|calls={1}" -f $n.state, $n.merge_calls)
$n = New-Merge; [void](Invoke-HttpResponse $n "success"); Invoke-Confirm $n @{ pr_merged = $true; parent0 = ("c"*40); parent1 = $mergeBinding.head; merge_commit = ("d"*40); branch_tip = $mergeBinding.base }; Invoke-OutageReconcile $n; Add-Result "M09" "FREEZE|calls=1" ("{0}|calls={1}" -f $n.state, $n.merge_calls)

$required = @("V01","V02","V03","V04","V05","V06","V07","V08","V09","V10","V11","V12","S01","S02","S03","S04","S05","S06","S07","S08","S09","S10","S11","S12","G01","M01","M02","M03","M04","M05","M06","M07","M08","M09")
$present = @($rows | ForEach-Object { $_.id })
foreach ($id in $required) { if ($present -notcontains $id) { Add-Result "COV-$id" "PRESENT" "MISSING" } }
if (@($rows | Where-Object { $_.actual -eq "CHECK_SUCCESS" -or $_.actual -eq "SUCCESS_ELIGIBLE" }).Count -ne 0) { Add-Result "V-NO-SUCCESS" "ABSENT" "PRESENT" }

$path = Join-Path $OutDir "fixture_results.csv"
$rows | Export-Csv -Path $path -NoTypeInformation -Encoding ASCII
$scriptHash = Get-Sha256Text ([System.IO.File]::ReadAllText($PSCommandPath))
@"
source_script=tools/Invoke-GateCorrectionFixtures.ps1
source_script_sha256=$scriptHash
result_class=local_fixture
independent_verification=NOT_DONE
check_success_count=0
rows=$($rows.Count)
failed=$failed
"@ | Set-Content -Encoding ascii (Join-Path $OutDir "provenance.txt")
Write-Output ("fixtures={0} failed={1}" -f $rows.Count, $failed)
if ($failed -ne 0) { exit 1 }
exit 0
