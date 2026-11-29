# Requires Windows PowerShell 5.1
# Bounded-batch SHA-256 of git blob bytes. A matching batch is a developer recompute, not an independent PASS.
param(
    [Parameter(Mandatory = $true)][string]$Repo,
    [Parameter(Mandatory = $true)][string]$Commit,
    [Parameter(Mandatory = $true)][string]$Inventory,
    [Parameter(Mandatory = $true)][string]$Output,
    [int]$Skip = 0,
    [int]$Take = 10
)
$ErrorActionPreference = "Stop"
function Get-BlobSha256([string]$Repository, [string]$BlobId) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "git"; $psi.Arguments = "-C `"$Repository`" cat-file blob $BlobId"
    $psi.UseShellExecute = $false; $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
    $process = New-Object System.Diagnostics.Process; $process.StartInfo = $psi; [void]$process.Start()
    $memory = New-Object System.IO.MemoryStream
    $process.StandardOutput.BaseStream.CopyTo($memory)
    [void]$process.StandardError.ReadToEnd(); $process.WaitForExit()
    if ($process.ExitCode -ne 0) { throw "cat-file failed" }
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { return ([System.BitConverter]::ToString($sha.ComputeHash($memory.ToArray()))).Replace("-", "").ToLowerInvariant() }
    finally { $sha.Dispose(); $memory.Dispose() }
}
$lines = @(Get-Content $Inventory | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith("#") })
$slice = @($lines | Select-Object -Skip $Skip -First $Take)
$result = New-Object System.Collections.Generic.List[string]
foreach ($rel in $slice) {
    $rel = $rel.Replace("\", "/")
    $blob = (& git -C $Repo rev-parse --verify "${Commit}:$rel").Trim()
    if ($LASTEXITCODE -ne 0) { throw "missing $rel" }
    $result.Add("$(Get-BlobSha256 $Repo $blob)  $rel")
}
[System.IO.File]::WriteAllText($Output, (($result -join "`n") + "`n"), (New-Object System.Text.UTF8Encoding $false))
Write-Output ("batch_skip={0} batch_take={1} wrote={2} class=developer_recompute independent_verification=NOT_DONE" -f $Skip, $result.Count, $Output)
exit 0
