# Requires Windows PowerShell 5.1
# SHA-256 of the raw bytes from `git cat-file blob` for each inventory path at one commit.
# Inventory lines are repo-relative paths. Blank lines and lines starting with # are ignored.
# Output lines are "<64 lowercase hex><two spaces><path>".
# -Expected compares those digests to an existing manifest. A missing path or a different digest exits 1.
param(
    [Parameter(Mandatory = $true)][string]$Repo,
    [Parameter(Mandatory = $true)][string]$Commit,
    [Parameter(Mandatory = $true)][string]$Inventory,
    [Parameter(Mandatory = $true)][string]$Output,
    [string]$Expected = ""
)
$ErrorActionPreference = "Stop"

function Get-BlobSha256([string]$Repository, [string]$BlobId) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "git"
    $psi.Arguments = "-C `"$Repository`" cat-file blob $BlobId"
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $process = New-Object System.Diagnostics.Process
    $process.StartInfo = $psi
    [void]$process.Start()
    $memory = New-Object System.IO.MemoryStream
    $process.StandardOutput.BaseStream.CopyTo($memory)
    $stderr = $process.StandardError.ReadToEnd()
    $process.WaitForExit()
    if ($process.ExitCode -ne 0) { throw $stderr }
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $hash = $sha.ComputeHash($memory.ToArray())
    } finally {
        $sha.Dispose()
        $memory.Dispose()
    }
    return ([System.BitConverter]::ToString($hash)).Replace("-", "").ToLowerInvariant()
}

$lines = @(Get-Content -Path $Inventory | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith("#") })
$result = New-Object System.Collections.Generic.List[string]
foreach ($rel in $lines) {
    $rel = $rel -replace '\\', '/'
    $blob = & git -C $Repo rev-parse --verify "$Commit`:$rel"
    if ($LASTEXITCODE -ne 0 -or -not $blob) { throw "missing $rel at $Commit" }
    $digest = Get-BlobSha256 $Repo $blob.Trim()
    $result.Add("$digest  $rel")
}
[System.IO.File]::WriteAllText($Output, (($result -join "`n") + "`n"))

if ($Expected) {
    $want = @{}
    foreach ($row in @(Get-Content -Path $Expected | Where-Object { $_.Trim() })) {
        $parts = $row -split '\s+', 2
        $want[$parts[1].Replace('\','/')] = $parts[0].ToLowerInvariant()
    }
    $bad = 0
    foreach ($row in $result) {
        $parts = $row -split '\s+', 2
        $path = $parts[1]
        if (-not $want.ContainsKey($path)) { Write-Output "MISSING $path"; $bad++ ; continue }
        if ($want[$path] -ne $parts[0]) { Write-Output "DIFF $path"; $bad++ }
    }
    foreach ($path in $want.Keys) {
        $seen = $false
        foreach ($row in $result) { if ($row.EndsWith("  $path")) { $seen = $true } }
        if (-not $seen) { Write-Output "EXTRA $path"; $bad++ }
    }
    if ($bad -ne 0) { exit 1 }
    Write-Output ("verified={0} mismatches=0" -f $result.Count)
}
Write-Output ("wrote={0} paths={1}" -f $Output, $result.Count)
exit 0
