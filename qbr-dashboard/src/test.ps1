# Strict-mode mock harness for the QBR Dashboard Refresh step, once per PSA.
# Runs the step embedded in ../qbr-dashboard.yml (run "node src/build.js" first) the way the runner does:
# & ([scriptblock]::Create(...)) under Set-StrictMode -Version Latest. Mocks the runner Key Vault, Invoke-RestMethod,
# Get-NodeInput and Set-NodeOutput. Every PSA reply is a GET; any PSA write fails the run.
# Placeholder data only (Contoso, Example MSP).
# Usage: pwsh -NoProfile -File qbr-dashboard/src/test.ps1   (needs node and js-yaml)
. (Join-Path $PSScriptRoot '..\..\_shared\tests\mock.ps1')

$yml = Join-Path $PSScriptRoot '..\qbr-dashboard.yml'
$js = @'
let y; try { y = require('js-yaml'); } catch { try { y = require(require('path').join(process.argv[2], 'node_modules', 'js-yaml')); } catch { y = require(process.env.JS_YAML_PATH); } }
const a = y.load(require('fs').readFileSync(process.argv[1], 'utf8')).definition.activities;
process.stdout.write(Buffer.from(a.find(x => x.id === 'qbr').properties.script).toString('base64'));
'@
$b64 = node -e $js $yml (Join-Path $PSScriptRoot '..\..\_shared')
if ($LASTEXITCODE -ne 0 -or -not $b64) { throw 'Could not read the step from qbr-dashboard.yml (is js-yaml available?).' }
$Step = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($b64))
Check 'built .yml: shared PSA libraries are injected' ($Step -match 'function Connect-Psa' -and $Step -match 'function Find-PsaTickets')
Check 'built .yml: no hard-coded ConnectWise secrets left' ($Step -notmatch "Sec @\('CW-")

function Get-NodeInput { return $global:QbrIn }
function Set-NodeOutput { param($o) $global:QbrOut = $o }
function ConvertTo-NodeJson { param($o) return ($o | ConvertTo-Json -Depth 30 | ConvertFrom-Json) }

$Now = (Get-Date).ToUniversalTime()
function Iso { param([double]$DaysAgo) return $Now.AddDays(-$DaysAgo).ToString('yyyy-MM-ddTHH:mm:ssZ') }
# 8 tickets created 10..80 days ago: the even ones closed a day later, the odd ones 5 days later.
$Tix = @(1..8 | ForEach-Object { @{ id = 100 + $_; created = (Iso ($_ * 10)); closed = (Iso ($_ * 10 - $(if ($_ % 2) { 5 } else { 1 }))); cat = $(if ($_ -le 5) { 'Email' } else { 'Printing' }) } })
$CrBase = 'https://api.example-msp.test'
$Secrets = @{ 'CloudRadial-BaseUrl' = $CrBase; 'CloudRadial-PublicKey' = 'pu'; 'CloudRadial-PrivateKey' = 'pr' }
$PsaSecrets = @{
    connectwise = @{ 'CW-ApiUrl' = 'https://cw.example-msp.test/v4_6_release/apis/3.0'; 'CW-CompanyID' = 'examplemsp'; 'CW-PublicKey' = 'pu'; 'CW-PrivateKey' = 'pr'; 'CW-ClientId' = 'cid' }
    autotask    = @{ 'PSA-Type' = 'autotask'; 'Autotask-ApiUrl' = 'https://at.example-msp.test'; 'Autotask-ApiIntegrationCode' = 'code'; 'Autotask-Username' = 'api@example-msp.test'; 'Autotask-Secret' = 's' }
    halopsa     = @{ 'PSA-Type' = 'halopsa'; 'Halo-ApiUrl' = 'https://halo.example-msp.test'; 'Halo-ClientId' = 'c'; 'Halo-ClientSecret' = 's' }
    kaseyabms   = @{ 'PSA-Type' = 'kaseyabms'; 'KaseyaBMS-ApiUrl' = 'https://bms.example-msp.test'; 'KaseyaBMS-Username' = 'u'; 'KaseyaBMS-Password' = 'p'; 'KaseyaBMS-CompanyName' = 'examplemsp' }
    syncro      = @{ 'PSA-Type' = 'syncro'; 'Syncro-ApiUrl' = 'https://examplemsp.syncromsp.test/api/v1'; 'Syncro-ApiKey' = 'k' }
    zendesk     = @{ 'PSA-Type' = 'zendesk'; 'Zendesk-BaseUrl' = 'https://examplemsp.zendesk.test'; 'Zendesk-Email' = 'agent@example-msp.test'; 'Zendesk-ApiToken' = 't' }
}
$global:QbrCo = @{ companyId = 7; name = 'Contoso Ltd'; psaKey = 0; psaIdentifier = '' }

function Set-Scenario {
    param([string]$Psa)
    $s = $Secrets.Clone(); if ($Psa) { foreach ($k in $PsaSecrets[$Psa].Keys) { $s[$k] = $PsaSecrets[$Psa][$k] } }
    Reset-Mock $s {
        param($c, $n)
        $u = [uri]::UnescapeDataString($c.Uri)
        if ($u -like "$CrBase/*") {
            if ($c.Method -ne 'GET') { throw "CloudRadial write in a preview: $($c.Method) $u" }
            if ($u -match '/v2/odata/company\?') { return (ConvertTo-NodeJson @{ value = @($global:QbrCo) }) }
            if ($u -match '/v2/odata/(feedback|user)\?') { return (ConvertTo-NodeJson @{ value = @() }) }
            if ($u -match '/v2/signaldevice') { return (ConvertTo-NodeJson @{ data = @() }) }
            throw "Unmocked CloudRadial call: $u"
        }
        $isAuth = ($u -like 'https://halo.example-msp.test/auth/token' -or $u -like 'https://bms.example-msp.test/v2/security/authenticate')
        if ($c.Method -ne 'GET' -and -not $isAuth) { throw "PSA write attempted: $($c.Method) $u" }
        if ($u -like 'https://cw.example-msp.test/*') {
            if ($u -match '/company/companies\?') { return (ConvertTo-NodeJson @(@{ id = 250; name = 'Contoso Ltd'; identifier = 'Contoso' })) }
            if ($u -notmatch 'company/id=250\b') { throw "ConnectWise call not filtered to company 250: $u" }
            if ($u -match '/service/tickets/count\?') { return [pscustomobject]@{ count = 4 } }
            if ($u -match '/service/tickets\?') {
                $closedQ = $u -match 'closedFlag=true'; $openQ = $u -match 'closedFlag=false'
                return (ConvertTo-NodeJson @($Tix | ForEach-Object { @{ id = $_.id; company = @{ id = 250 }; status = @{ name = $(if ($openQ) { 'New' } else { 'Closed' }) }; closedFlag = (-not $openQ); dateEntered = $_.created; closedDate = $(if ($openQ) { $null } else { $_.closed }); type = @{ name = $_.cat }; summary = 'x' } }))
            }
            if ($u -match '/project/projects\?') { return (ConvertTo-NodeJson @(@{ id = 1; name = 'Server refresh'; percentComplete = 0.4; estimatedEnd = (Iso -30); status = @{ name = 'In Progress' }; type = @{ name = 'Infrastructure' } })) }
        }
        if ($u -like 'https://at.example-msp.test/*') {
            if ($u -match '/Tickets/entityInformation/fields') { return (ConvertTo-NodeJson @{ fields = @(@{ name = 'status'; picklistValues = @(@{ value = 1; label = 'New'; isActive = $true }, @{ value = 5; label = 'Complete'; isActive = $true }) }, @{ name = 'issueType'; picklistValues = @(@{ value = 1; label = 'Email'; isActive = $true }, @{ value = 2; label = 'Printing'; isActive = $true }) }) }) }
            if ($u -match '/Projects/entityInformation/fields') { return (ConvertTo-NodeJson @{ fields = @(@{ name = 'status'; picklistValues = @(@{ value = 1; label = 'Active'; isActive = $true }, @{ value = 5; label = 'Complete'; isActive = $true }) }, @{ name = 'projectType'; picklistValues = @(@{ value = 2; label = 'Client'; isActive = $true }) }) }) }
            $search = ''; if ($u -match 'search=(\{.*\})') { $search = $Matches[1] }
            $j = $search | ConvertFrom-Json
            if (-not @($j.filter | Where-Object { $_.field -eq 'companyID' -and $_.value -eq 250 }).Count -and -not ($search -match '250')) { throw "Autotask call not filtered to company 250: $u" }
            if ($u -match '/Tickets/query/count') { return [pscustomobject]@{ queryCount = 4 } }
            if ($u -match '/Tickets/query\?') { $map = @{ Email = 1; Printing = 2 }; $closedQ = $search -match 'completedDate'; return (ConvertTo-NodeJson @{ items = @($Tix | ForEach-Object { @{ id = $_.id; companyID = 250; status = $(if ($closedQ) { 5 } else { 1 }); createDate = $_.created; completedDate = $(if ($closedQ) { $_.closed } else { $null }); issueType = $map[$_.cat]; title = 'x' } }); pageDetails = @{ nextPageUrl = $null } }) }
            if ($u -match '/Projects/query\?') { return (ConvertTo-NodeJson @{ items = @(@{ id = 1; projectName = 'Server refresh'; status = 1; completedPercentage = 40; endDateTime = (Iso -30); projectType = 2 }, @{ id = 2; projectName = 'Old move'; status = 5; completedPercentage = 100; endDateTime = (Iso 30); projectType = 2 }); pageDetails = @{ nextPageUrl = $null } }) }
        }
        if ($u -like 'https://halo.example-msp.test/*') {
            if ($u -like '*/auth/token') { return [pscustomobject]@{ access_token = 'halo-token' } }
            if ($u -notmatch 'client_id=250\b') { throw "HaloPSA call not filtered to client 250: $u" }
            if ($u -match '/Projects\?') { return (ConvertTo-NodeJson @{ record_count = 1; tickets = @(@{ id = 9; summary = 'Server refresh'; percentage_complete = 40; targetdate = (Iso -30); status_name = 'In Progress' }) }) }
            if ($u -match 'page_size=1&') { return [pscustomobject]@{ record_count = 4; tickets = @() } }
            $closedQ = $u -match 'closed_only=true|dateclosed'; $openQ = $u -match 'open_only=true'
            return (ConvertTo-NodeJson @{ record_count = 8; tickets = @($Tix | ForEach-Object { @{ id = $_.id; client_id = 250; dateoccurred = $_.created; datecleared = $(if ($openQ) { $null } else { $_.closed }); hasbeenclosed = (-not $openQ); status_name = 'x'; category_1 = $_.cat; summary = 'x' } }) })
        }
        if ($u -like 'https://bms.example-msp.test/*') {
            if ($u -like '*/security/authenticate') { return [pscustomobject]@{ Success = $true; Result = [pscustomobject]@{ AccessToken = 'bms-token' } } }
            if ($u -notmatch 'AccountIds=250\b') { throw "Kaseya BMS call not filtered to account 250: $u" }
            if ($u -match 'PageSize=1&') { return [pscustomobject]@{ Success = $true; TotalRecords = 4; Result = @() } }
            $openQ = $u -match 'ExcludeCompleted=true'
            return (ConvertTo-NodeJson @{ Success = $true; TotalRecords = 8; Result = @($Tix | ForEach-Object { @{ Id = $_.id; AccountId = 250; OpenDate = $_.created; CompletedDate = $(if ($openQ) { $null } else { $_.closed }); StatusName = $(if ($openQ) { 'New' } else { 'Completed' }); IssueTypeName = $_.cat; Title = 'x' } }) })
        }
        if ($u -like 'https://examplemsp.syncromsp.test/*') {
            if ($u -notmatch 'customer_id=250\b') { throw "Syncro call not filtered to customer 250: $u" }
            $openQ = $u -match 'Not Closed|status=New'
            return (ConvertTo-NodeJson @{ tickets = @($Tix | ForEach-Object { @{ id = $_.id; customer_id = 250; created_at = $_.created; resolved_at = $(if ($openQ) { $null } else { $_.closed }); status = $(if ($openQ) { 'New' } else { 'Resolved' }); problem_type = $_.cat; subject = 'x' } }); meta = @{ total_pages = 1; page = 1 } })
        }
        if ($u -like 'https://examplemsp.zendesk.test/*') {
            if ($u -match '/tickets/(\d+)/metrics') { $id = [int]$Matches[1]; $t = $Tix | Where-Object { $_.id -eq $id }; return (ConvertTo-NodeJson @{ ticket_metric = @{ solved_at = $t.closed } }) }
            if ($u -notmatch 'organization:250\b') { throw "Zendesk call not filtered to organization 250: $u" }
            if ($u -match '/search/count\?') { return [pscustomobject]@{ count = 4 } }
            $openQ = $u -match 'status<solved'
            return (ConvertTo-NodeJson @{ results = @($Tix | ForEach-Object { @{ id = $_.id; organization_id = 250; created_at = $_.created; status = $(if ($openQ) { 'open' } else { 'solved' }); type = $_.cat; subject = 'x' } }); next_page = $null })
        }
        throw "Unmocked call: $($c.Method) $u"
    }
}
function Invoke-Qbr {
    param($RunInput)
    $global:QbrIn = $RunInput; $global:QbrOut = $null
    $err = ''; try { & ([scriptblock]::Create("Set-StrictMode -Version Latest`n" + $Step)) } catch { $err = [string]$_.Exception.Message }
    return @{ out = $global:QbrOut; error = $err }
}

foreach ($psa in @('connectwise', 'autotask', 'halopsa', 'kaseyabms', 'syncro', 'zendesk')) {
    Set-Scenario $psa
    $r = Invoke-Qbr ([pscustomobject]@{ companyId = 7; psaCompanyId = 250; confirm = $false })
    $o = $r.out; $T = $(if ($o) { $o.tokens } else { @{} })
    $w = $(if ($o) { @($o.warnings) | Where-Object { $_ -notmatch '^Datto RMM' } } else { @() })
    Check "$($psa): runs to a preview" ($o -and $o.status -eq 'preview' -and -not $r.error) "$($r.error) $(if ($o) { $o.message })"
    Check "$($psa): uses that PSA and company 250" ($o.psa -eq $psa -and $o.psaCompanyId -eq '250') "$($o.psa) $($o.psaCompanyId)"
    Check "$($psa): no PSA warnings" (@($w).Count -eq 0) (@($w) -join ' | ')
    Check "$($psa): six months of ticket counts" ((@(1..6 | Where-Object { $T["CHTktMonth$_"] }).Count -eq 6) -and ($T.CHTktCreated1 -ne '')) (($T.Keys | Where-Object { $_ -like 'CHTkt*' } | Sort-Object | ForEach-Object { "$_=$($T[$_])" }) -join ' ')
    Check "$($psa): resolve times from closed tickets" ([int]$T.CHSlaPct -eq 50 -and $T.CHFirstResponse -ne '–') "sla=$($T.CHSlaPct) med=$($T.CHFirstResponse) $($T.CHNoteSla)"
    Check "$($psa): top ticket types" ($T.CHCatName1 -eq 'Email' -and $T.CHCatName2 -eq 'Printing') "$($T.CHCatName1) $($T.CHCatName2)"
    if ($psa -in @('connectwise', 'autotask', 'halopsa')) { Check "$($psa): open project shown with progress and due date" ($T.CHProjName1 -eq 'Server refresh' -and $T.CHProjPct1 -eq '40' -and $T.CHProjDue1 -and $T.CHProjName2 -eq '') "$($T.CHProjName1) $($T.CHProjPct1) $($T.CHProjDue1) / $($T.CHProjName2)" }
    else { Check "$($psa): projects widget says the PSA isn't read" ($T.CHProjName1 -match "Projects aren't read from") $T.CHProjName1 }
    Check "$($psa): no writes anywhere" (@($Mock.Calls | Where-Object { $_.Method -ne 'GET' -and $_.Uri -notmatch '/auth/token|/security/authenticate|/auth/oauth/token' }).Count -eq 0) (Show-Calls)
}

# ---- No PSA set up: the run still finishes, with one plain warning ----
Set-Scenario ''
$r = Invoke-Qbr ([pscustomobject]@{ companyId = 7; confirm = $false })
Check 'no PSA: still a preview' ($r.out -and $r.out.status -eq 'preview') $r.error
Check 'no PSA: says so once' (@($r.out.warnings | Where-Object { $_ -match 'No PSA is set up' }).Count -eq 1) (@($r.out.warnings) -join ' | ')

# ---- No psaCompanyId: matched by exact name in the PSA (ConnectWise) ----
Set-Scenario 'connectwise'
$r = Invoke-Qbr ([pscustomobject]@{ companyId = 7; confirm = $false })
Check 'name match: finds company 250 by exact name' ($r.out.psaCompanyId -eq '250' -and $r.out.psaMatchedBy -match 'exact name') "$($r.out.psaCompanyId) $($r.out.psaMatchedBy) $(@($r.out.warnings) -join ' | ')"

Write-Host "`n$($TestTally.pass) passed, $($TestTally.fail) failed"
if ($TestTally.fail) { exit 1 }
