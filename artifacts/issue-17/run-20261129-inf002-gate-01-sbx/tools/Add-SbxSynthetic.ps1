# Add one synthetic file and the protected test branch on the sandbox repository only.
$ErrorActionPreference = "Stop"
$gh = "C:\Program Files\GitHub CLI\gh.exe"
$out = "C:\Project\ai_bot_trade_inf017\artifacts\issue-17\run-20261129-inf002-gate-01-sbx\raw"
$utf8 = New-Object System.Text.UTF8Encoding $false
$text = "INF-002-GATE-01-SBX synthetic harmless file. No trading logic. No secrets.`n"
$body = @{
    message = "test(sbx): add harmless synthetic marker (#17)"
    content = [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($text))
    branch = "main"
} | ConvertTo-Json
$bodyPath = Join-Path $out "synthetic_put_request.json"
[System.IO.File]::WriteAllText($bodyPath, $body, $utf8)
& $gh api --method PUT repos/mjshahabadi/AI_Bot_Trade_Gate_Sandbox/contents/SYNTHETIC.txt --input $bodyPath | Out-File -FilePath (Join-Path $out "synthetic_put_response.json") -Encoding utf8
if ($LASTEXITCODE -ne 0) { Write-Output "SYNTHETIC=FAIL"; exit 1 }
$sha = (& $gh api repos/mjshahabadi/AI_Bot_Trade_Gate_Sandbox/commits/main --jq ".sha").Trim()
$refBody = @{ ref = "refs/heads/sbx-protected"; sha = $sha } | ConvertTo-Json
$refPath = Join-Path $out "sbx_protected_ref_request.json"
[System.IO.File]::WriteAllText($refPath, $refBody, $utf8)
& $gh api --method POST repos/mjshahabadi/AI_Bot_Trade_Gate_Sandbox/git/refs --input $refPath | Out-File -FilePath (Join-Path $out "sbx_protected_ref_response.json") -Encoding utf8
if ($LASTEXITCODE -ne 0) { Write-Output "REF=FAIL sha=$sha"; exit 1 }
$prod = (& $gh api repos/mjshahabadi/AI_Bot_Trade/commits/main --jq ".sha").Trim()
$tree = & $gh api repos/mjshahabadi/AI_Bot_Trade_Gate_Sandbox/git/trees/main --jq "[.tree[].path] | join(\",\")"
[System.IO.File]::WriteAllText((Join-Path $out "sandbox_tree.txt"), "main_sha=$sha`nproduction_main=$prod`ntree=$tree`n", $utf8)
Write-Output "SYNTHETIC=PASS sha=$sha production_main=$prod tree=$tree"
exit 0
