# Stage 0 read-only preflight, then Stage 1 repository create only if every gate passes.
# Requires Windows PowerShell 5.1. Does not print credentials.
param(
    [Parameter(Mandatory = $true)][string]$OutDir
)
$ErrorActionPreference = "Stop"
$gh = "C:\Program Files\GitHub CLI\gh.exe"
$git = "C:\Program Files\Git\cmd\git.exe"
New-Item -ItemType Directory -Force -Path $OutDir, (Join-Path $OutDir "raw") | Out-Null

function Invoke-GhRaw([string[]]$GhArgs) {
    $stdoutFile = [System.IO.Path]::GetTempFileName()
    $stderrFile = [System.IO.Path]::GetTempFileName()
    try {
        $proc = Start-Process -FilePath $gh -ArgumentList $GhArgs -Wait -PassThru -NoNewWindow -RedirectStandardOutput $stdoutFile -RedirectStandardError $stderrFile
        $stdout = [System.IO.File]::ReadAllText($stdoutFile)
        $stderr = [System.IO.File]::ReadAllText($stderrFile)
        return @{ code = $proc.ExitCode; stdout = $stdout; stderr = $stderr }
    } finally {
        Remove-Item $stdoutFile, $stderrFile -Force -ErrorAction SilentlyContinue
    }
}

function Save-Text([string]$Name, [string]$Text) {
    $path = Join-Path $OutDir $Name
    $utf8 = New-Object System.Text.UTF8Encoding $false
    [System.IO.File]::WriteAllText($path, $Text, $utf8)
}

$utc = [DateTime]::UtcNow.ToString("o")
$gates = New-Object System.Collections.Generic.List[object]

$user = Invoke-GhRaw @("api","user","--jq","{login:.login,id:.id,type:.type,site_admin:.site_admin}")
Save-Text "raw\api_user.json" $user.stdout
$userObj = $user.stdout | ConvertFrom-Json
$gates.Add([pscustomobject]@{ id = "G-ACTOR"; pass = ($user.code -eq 0 -and $userObj.login -eq "mjshahabadi" -and $userObj.id -eq 32020042); detail = "login=$($userObj.login) id=$($userObj.id) type=$($userObj.type)" })

$hdr = Invoke-GhRaw @("api","-i","user")
$scopeLine = ($hdr.stdout -split "`n" | Where-Object { $_ -like "X-Oauth-Scopes:*" -or $_ -like "x-oauth-scopes:*" } | Select-Object -First 1)
$scopes = ""
if ($scopeLine) { $scopes = ($scopeLine -replace "^[^:]+:","").Trim() }
Save-Text "raw\oauth_scopes.txt" ("scopes=$scopes`n")
$gates.Add([pscustomobject]@{ id = "G-SCOPES"; pass = ($scopes -eq "gist, read:org, repo, workflow"); detail = $scopes })

$prod = Invoke-GhRaw @("api","repos/mjshahabadi/AI_Bot_Trade","--jq","{id:.id,node_id:.node_id,private:.private,visibility:.visibility,default_branch:.default_branch}")
Save-Text "raw\api_production_repo.json" $prod.stdout
$prodObj = $prod.stdout | ConvertFrom-Json

$sha = Invoke-GhRaw @("api","repos/mjshahabadi/AI_Bot_Trade/commits/main","--jq",".sha")
$mainSha = $sha.stdout.Trim()
Save-Text "raw\production_main_sha.txt" ($mainSha + "`n")
$gates.Add([pscustomobject]@{ id = "G-MAIN-SHA"; pass = ($mainSha -eq "d5fa8fe75747f85e6ed3d7f15e408457f4abd6bd"); detail = $mainSha })

$rules = Invoke-GhRaw @("api","repos/mjshahabadi/AI_Bot_Trade/rulesets")
Save-Text "raw\production_rulesets.json" $rules.stdout
$rulesPass = $false
try { $rulesPass = (($rules.stdout | ConvertFrom-Json).Count -eq 0) } catch { $rulesPass = $false }
$gates.Add([pscustomobject]@{ id = "G-PROD-RULES"; pass = ($rules.code -eq 0 -and $rulesPass); detail = "exit=$($rules.code)" })

$prot = Invoke-GhRaw @("api","repos/mjshahabadi/AI_Bot_Trade/branches/main/protection")
Save-Text "raw\production_branch_protection.txt" ("exit=$($prot.code)`n" + $prot.stdout + $prot.stderr)
$gates.Add([pscustomobject]@{ id = "G-PROD-PROTECTION"; pass = ($prot.stdout + $prot.stderr) -match "Branch not protected"; detail = "exit=$($prot.code)" })

$eval = Invoke-GhRaw @("api","repos/mjshahabadi/AI_Bot_Trade/rules/branches/main")
Save-Text "raw\production_branch_rules.json" ($eval.stdout + $eval.stderr)
$gates.Add([pscustomobject]@{ id = "G-PROD-BRANCH-RULES"; pass = ($eval.code -eq 0); detail = "exit=$($eval.code)" })

$repos = Invoke-GhRaw @("api","user/repos?per_page=100&affiliation=owner","--jq",".[].full_name")
Save-Text "raw\owner_repo_names.txt" $repos.stdout
$names = @($repos.stdout -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$collision = $names -contains "mjshahabadi/AI_Bot_Trade_Gate_Sandbox"
$gates.Add([pscustomobject]@{ id = "G-NO-SANDBOX"; pass = (-not $collision); detail = "owner_repo_count=$($names.Count) collision=$collision" })

$search = Invoke-GhRaw @("api","search/repositories?q=AI_Bot_Trade_Gate_Sandbox+in:name","--jq",".total_count")
Save-Text "raw\sandbox_name_search.txt" $search.stdout
$gates.Add([pscustomobject]@{ id = "G-SEARCH"; pass = ($search.stdout.Trim() -eq "0"); detail = "total=$($search.stdout.Trim())" })

$orgs = Invoke-GhRaw @("api","user/orgs")
Save-Text "raw\user_orgs.json" $orgs.stdout
$orgCount = -1
try {
    $parsedOrgs = $orgs.stdout | ConvertFrom-Json
    if ($null -eq $parsedOrgs) { $orgCount = 0 }
    else { $orgCount = @($parsedOrgs).Count }
} catch { $orgCount = -1 }
$gates.Add([pscustomobject]@{ id = "G-NO-ORG"; pass = ($orgCount -eq 0); detail = "org_count=$orgCount" })

$evidence = & $git -C "C:\Project\ai_bot_trade_inf017" rev-parse HEAD
Save-Text "raw\evidence_head.txt" ($evidence.Trim() + "`n")
$gates.Add([pscustomobject]@{ id = "G-EVIDENCE-HEAD"; pass = ($evidence.Trim() -eq "37e86647548caeec84ddf67eecb281670c64a4e5"); detail = $evidence.Trim() })

$i18 = Invoke-GhRaw @("api","repos/mjshahabadi/AI_Bot_Trade/issues/18","--jq","{number:.number,state:.state,title:.title}")
$i19 = Invoke-GhRaw @("api","repos/mjshahabadi/AI_Bot_Trade/issues/19","--jq","{number:.number,state:.state,title:.title}")
Save-Text "raw\issue18.json" $i18.stdout
Save-Text "raw\issue19.json" $i19.stdout

$billing = Invoke-GhRaw @("api","users/mjshahabadi/settings/billing/actions")
Save-Text "raw\billing_actions.txt" ("exit=$($billing.code)`n" + $billing.stdout + $billing.stderr)

$tool = @(
    "utc=$utc"
    "gh=$( & $gh --version | Select-Object -First 1 )"
    "git=$( & $git --version )"
    "host=$env:COMPUTERNAME"
    "ps=$($PSVersionTable.PSVersion)"
) -join "`n"
Save-Text "raw\tool_versions.txt" ($tool + "`n")

$allPass = -not ($gates | Where-Object { -not $_.pass })
$gateJson = $gates | ConvertTo-Json -Depth 4
Save-Text "raw\preflight_gates.json" ($gateJson + "`n")

$decision = @"
# Stage 0 preflight

UTC: $utc
Actor: $($userObj.login) id $($userObj.id) ($($userObj.type))
OAuth scopes: $scopes
Production repository id: $($prodObj.id) visibility=$($prodObj.visibility)
Production main: $mainSha
Evidence HEAD: $($evidence.Trim())
Owner repositories inventoried: $($names.Count)
Sandbox name present: $collision
Public name search total: $($search.stdout.Trim())
Organizations: $orgCount
Billing actions API: exit $($billing.code) (user scope absent; scope was not expanded)
Desktop display capture: failed twice (BitBlt invalid handle). Authenticated billing page was not read.
IDE browser: unauthenticated GET of the sandbox URL returned GitHub Page not found.
Ruleset capability relied on: GET /repos/mjshahabadi/AI_Bot_Trade/rulesets succeeded. Public-repository rulesets are documented for GitHub Free. This run creates only a public repository and does not start Actions, Codespaces, Packages, a trial, or a paid API.
All gates pass: $allPass

"@
Save-Text "00_stage0_preflight.md" $decision

if (-not $allPass) {
    Write-Output "STAGE0=FAIL"
    $gates | ForEach-Object { Write-Output ("{0} pass={1} {2}" -f $_.id, $_.pass, $_.detail) }
    exit 2
}

Write-Output "STAGE0=PASS"
$createBody = Join-Path $OutDir "raw\sandbox_create_request.json"
$createJson = @{
    name = "AI_Bot_Trade_Gate_Sandbox"
    description = "INF-002 Issue 17 isolated feasibility sandbox. Synthetic files only. Not production."
    private = $false
    auto_init = $true
    has_issues = $false
    has_wiki = $false
    has_projects = $false
    has_discussions = $false
} | ConvertTo-Json
Save-Text "raw\sandbox_create_request.json" ($createJson + "`n")
$create = Invoke-GhRaw @("api","--method","POST","/user/repos","--input",$createBody)
Save-Text "raw\sandbox_create.json" $create.stdout
if ($create.code -ne 0) {
    Save-Text "raw\sandbox_create_err.txt" $create.stderr
    Write-Output "STAGE1_REPO=FAIL exit=$($create.code)"
    exit 3
}
$repo = $create.stdout | ConvertFrom-Json
$readme = Invoke-GhRaw @("api","repos/mjshahabadi/AI_Bot_Trade_Gate_Sandbox/commits/main","--jq",".sha")
Save-Text "raw\sandbox_initial_sha.txt" ($readme.stdout.Trim() + "`n")
$summary = @"
repository=$($repo.full_name)
id=$($repo.id)
node_id=$($repo.node_id)
private=$($repo.private)
visibility=$($repo.visibility)
default_branch=$($repo.default_branch)
initial_sha=$($readme.stdout.Trim())
"@
Save-Text "raw\sandbox_identity.txt" ($summary + "`n")
Write-Output "STAGE1_REPO=PASS id=$($repo.id) sha=$($readme.stdout.Trim())"
exit 0
