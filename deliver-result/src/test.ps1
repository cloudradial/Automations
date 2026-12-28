# Strict-mode harness for the Deliver Result ticket step.
# Runs the step exactly as it is in deliver-result-ticket.yml (shared libraries included), through
# & ([scriptblock]::Create(...)) under Set-StrictMode -Version Latest, with the runner Key Vault, Invoke-RestMethod,
# Start-Sleep, Get-NodeInput and Set-NodeOutput mocked (_shared/tests/mock.ps1). Placeholder data only.
# Test variables start with T: a step runs in a child scope of this script, and a step variable of the
# same name would hide a test variable from the mocks (PowerShell names ignore case).
# Usage: pwsh -NoProfile -File deliver-result/src/test.ps1
#        (needs node and js-yaml: JS_YAML_PATH, NODE_PATH, or npm install in _shared)
. (Join-Path $PSScriptRoot '..\..\_shared\tests\mock.ps1')

$node = (Get-Command node -ErrorAction Stop).Source
& $node (Join-Path $PSScriptRoot 'build.js') --check
if ($LASTEXITCODE -ne 0) { Write-Host 'FAIL the .yml is out of date: run node src/build.js' -ForegroundColor Red; exit 1 }
$js = "const y=(()=>{try{return require('js-yaml')}catch{return require(process.env.JS_YAML_PATH)}})();const d=y.load(require('fs').readFileSync(process.argv[1],'utf8'));console.log(JSON.stringify(d.definition.activities.find(a=>a.id==='node-ticket').properties));"
$TStep = (& $node -e $js (Join-Path $PSScriptRoot '..\deliver-result-ticket.yml')) | ConvertFrom-Json

$global:NodeIn = $null; $global:NodeOut = $null
function Get-NodeInput { return $global:NodeIn }
function Set-NodeOutput { param($o) $global:NodeOut = $o }

$TCW = 'https://api-na.example.com/v4_6_release/apis/3.0'; $TAT = 'https://webservices5.autotask.example/atservicesrest/v1.0'
$THA = 'https://halo.example.com/api'; $TZD = 'https://example.zendesk.com/api/v2'; $TSY = 'https://example.syncromsp.example/api/v1'; $TBM = 'https://bms.example.com/v2'
$TSecrets = @{
    'PSA-Type' = 'connectwise'; 'CW-ApiUrl' = $TCW; 'CW-CompanyID' = 'examplemsp'; 'CW-PublicKey' = 'pub'; 'CW-PrivateKey' = 'priv'; 'CW-ClientId' = 'cid'
    'Autotask-ApiUrl' = 'https://webservices5.autotask.example'; 'Autotask-ApiIntegrationCode' = 'code'; 'Autotask-Username' = 'api@example.com'; 'Autotask-Secret' = 'sec'
    'Halo-ApiUrl' = 'https://halo.example.com'; 'Halo-ClientId' = 'h'; 'Halo-ClientSecret' = 'h'
    'Zendesk-BaseUrl' = 'https://example.zendesk.com'; 'Zendesk-Email' = 'agent@example.com'; 'Zendesk-ApiToken' = 'tok'
    'Syncro-ApiUrl' = $TSY; 'Syncro-ApiKey' = 'k'
    'KaseyaBMS-ApiUrl' = 'https://bms.example.com'; 'KaseyaBMS-Username' = 'u'; 'KaseyaBMS-Password' = 'p'; 'KaseyaBMS-CompanyName' = 'ex'; 'KaseyaBMS-NoteTypeId' = '5'
}
function TJ { param($h) return ($h | ConvertTo-Json -Depth 10 | ConvertFrom-Json) }
function TNow { param([double]$MinutesAgo = 0) return [DateTime]::UtcNow.AddMinutes(-$MinutesAgo).ToString('yyyy-MM-ddTHH:mm:ssZ') }

# A tiny PSA: every create is stored and listed afterwards, so a second run sees the first one's ticket.
$TS = @{}
function Reset-Scenario { $TS.made = New-Object System.Collections.ArrayList; $TS.notes = New-Object System.Collections.ArrayList; $TS.createFail = 0; $TS.saveThenFail = $false; $TS.noteFail = 0; $TS.listFail = 0 }
function TCreate {
    param($Row)
    if ($TS.createFail) { New-HttpError $TS.createFail '{"errors":["refused"]}' }
    $Row.id = 7001 + $TS.made.Count; $null = $TS.made.Add($Row)
    if ($TS.saveThenFail) { New-HttpError 504 'gateway timeout' }
    return $Row.id
}
$THandler = {
    param($c, $n)
    $u = [uri]::UnescapeDataString([string]$c.Uri)
    $page2 = $u -match '[?&](page|page_no|PageNumber)=([2-9])'
    if ($TS.listFail -and $c.Method -eq 'GET' -and $u -match '/(service/tickets|Tickets/query|Tickets)\?') { New-HttpError $TS.listFail '{}' }
    switch -Wildcard -CaseSensitive ("$($c.Method) $($c.Uri)") {
        "GET $TCW/company/companies?*" {
            if ($u -match 'identifier="contoso"' -or $u -match 'name="Contoso"') { return , @(TJ @{ id = 42; name = 'Contoso' }) }
            if ($u -match '"Twin"') { return , @((TJ @{ id = 1; name = 'Twin' }), (TJ @{ id = 2; name = 'Twin' })) }
            if ($u -match 'contains "Cont"') { return , @(TJ @{ id = 42; name = 'Contoso' }) }
            return , @()
        }
        "GET $TCW/service/boards*" { if ($u -match 'Help Desk|/boards/1\b') { $b = TJ @{ id = 1; name = 'Help Desk'; inactiveFlag = $false }; if ($u -match '/boards/1\b') { return $b }; return , @($b) }; if ($u -match '/boards/\d') { New-HttpError 404 '{}' }; return , @() }
        "GET $TCW/service/priorities*" { return , @((TJ @{ id = 11; name = 'Priority 1 - Critical' }), (TJ @{ id = 13; name = 'Priority 3 - Medium' }), (TJ @{ id = 19; name = 'Someday' })) }
        "GET $TCW/service/tickets/*/notes*" { if ($page2) { return , @() }; return , @($TS.notes) }
        "GET $TCW/service/tickets/*" { return (TJ @{ id = 7001; summary = 'x'; company = @{ id = 42 } }) }
        "GET $TCW/service/tickets?*" { if ($page2) { return , @() }; return , @($TS.made) }
        "POST $TCW/service/tickets" { $b = Read-Body $c; $r = TJ @{ id = 0; summary = $b.summary; company = @{ id = $b.company.id; name = 'Contoso' }; closedFlag = $false; _info = @{ dateEntered = (TNow) }; dateEntered = (TNow) }; $TS.desc = $b.initialDescription; $null = $TS.notes.Add((TJ @{ id = 1; text = $b.initialDescription; detailDescriptionFlag = $true; internalAnalysisFlag = $false; dateCreated = (TNow) })); return [pscustomobject]@{ id = (TCreate $r) } }
        "POST $TCW/service/tickets/*/notes" { if ($TS.noteFail) { New-HttpError $TS.noteFail '{}' }; $null = $TS.notes.Add((Read-Body $c)); return [pscustomobject]@{ id = 1 } }
        "GET $TAT/Companies/query*" { return (TJ @{ items = @(@{ id = 42; companyName = 'Contoso' }); pageDetails = @{ nextPageUrl = $null } }) }
        "GET $TAT/Tickets/entityInformation/fields" { return (TJ @{ fields = @(
                        @{ name = 'status'; picklistValues = @(@{ value = '1'; label = 'New'; isActive = $true }, @{ value = '5'; label = 'Complete'; isActive = $true }) },
                        @{ name = 'priority'; picklistValues = @(@{ value = '4'; label = 'Critical'; isActive = $true }, @{ value = '1'; label = 'High'; isActive = $true }, @{ value = '2'; label = 'Medium'; isActive = $true }, @{ value = '3'; label = 'Low'; isActive = $true }) },
                        @{ name = 'queueID'; picklistValues = @(@{ value = '29683'; label = 'Monitoring Alert'; isActive = $true }) }) }) }
        "GET $TAT/TicketNotes/entityInformation/fields" { return (TJ @{ fields = @(@{ name = 'publish'; picklistValues = @(@{ value = '1'; label = 'All Autotask Users'; isActive = $true }, @{ value = '2'; label = 'Internal Project Team'; isActive = $true }) }, @{ name = 'noteType'; picklistValues = @(@{ value = '3'; label = 'Task Notes'; isActive = $true }) }) }) }
        "GET $TAT/TicketNotes/query*" { return (TJ @{ items = @(); pageDetails = @{ nextPageUrl = $null } }) }
        "GET $TAT/Tickets/query*" { return [pscustomobject]@{ items = @($TS.made); pageDetails = [pscustomobject]@{ nextPageUrl = $null } } }
        "POST $TAT/Tickets" { $b = Read-Body $c; $r = TJ @{ id = 0; title = $b.title; description = $b.description; companyID = $b.companyID; status = 1; createDate = (TNow) }; return [pscustomobject]@{ itemId = (TCreate $r) } }
        "POST $TAT/Tickets/*/Notes" { return [pscustomobject]@{ itemId = 3 } }
        "POST https://halo.example.com/auth/token" { return [pscustomobject]@{ access_token = 't' } }
        "GET $THA/Client?*" { return (TJ @{ clients = @(@{ id = 42; name = 'Contoso' }) }) }
        "GET $THA/Team*" { return , @((TJ @{ id = 3; name = 'Service Desk' }), (TJ @{ id = 4; name = 'Projects' })) }
        "GET $THA/Priority*" { return , @((TJ @{ priorityid = 2; name = 'High' }), (TJ @{ priorityid = 8; name = 'Planned' })) }
        "GET $THA/Status*" { return , @((TJ @{ id = 1; name = 'New' }), (TJ @{ id = 9; name = 'Closed' })) }
        "GET $THA/Tickets?*" { return [pscustomobject]@{ record_count = $TS.made.Count; tickets = @($TS.made) } }
        "GET $THA/Actions*" { return (TJ @{ actions = @() }) }
        "POST $THA/Tickets" { $b = @(Read-Body $c)[0]; $r = TJ @{ id = 0; summary = $b.summary; details = $b.details; client_id = $b.client_id; status_id = 1; dateoccurred = (TNow) }; return [pscustomobject]@{ id = (TCreate $r) } }
        "POST $THA/Actions" { return [pscustomobject]@{ id = 5 } }
        "GET $TZD/groups*" { return (TJ @{ groups = @(@{ id = 9; name = 'Support' }) }) }
        "GET $TZD/search*" { return [pscustomobject]@{ results = @($TS.made); next_page = $null } }
        "GET $TZD/tickets/*" { return (TJ @{ comments = @(); ticket = @{ id = 7001 }; next_page = $null }) }
        "POST $TZD/tickets" { $b = (Read-Body $c).ticket; $r = TJ @{ id = 0; subject = $b.subject; description = $b.comment.body; organization_id = $b.organization_id; status = 'new'; created_at = (TNow) }; return (TJ @{ ticket = @{ id = (TCreate $r) } }) }
        "PUT $TZD/tickets/*" { return (TJ @{ ticket = @{ id = 7001 } }) }
        "GET $TSY/tickets?*" { return [pscustomobject]@{ tickets = @($TS.made); meta = [pscustomobject]@{ total_pages = 1 } } }
        "GET $TSY/tickets/*" { return (TJ @{ ticket = @{ id = 7001; comments = @() } }) }
        "POST $TSY/tickets" { $b = Read-Body $c; $r = TJ @{ id = 0; number = 55; subject = $b.subject; comments = @(@{ id = 1; subject = 'Initial Issue'; body = $b.comments_attributes[0].body }); customer_id = $b.customer_id; status = 'New'; created_at = (TNow) }; return (TJ @{ ticket = @{ id = (TCreate $r) } }) }
        "POST $TSY/tickets/*/comment" { return [pscustomobject]@{ id = 1 } }
        "POST $TBM/security/authenticate" { return (TJ @{ Result = @{ AccessToken = 't' } }) }
        "GET $TBM/servicedesk/tickets?*" { return [pscustomobject]@{ Success = $true; TotalRecords = $TS.made.Count; Result = @($TS.made) } }
        "GET $TBM/servicedesk/tickets/*/notes*" { return (TJ @{ Success = $true; TotalRecords = 0; Result = @() }) }
        "POST $TBM/servicedesk/tickets" { $b = Read-Body $c; $r = TJ @{ id = 0; Title = $b.Title; Details = $b.Details; AccountId = $b.AccountId; StatusName = 'New'; OpenDate = (TNow) }; return (TJ @{ Result = @{ Id = (TCreate $r) } }) }
        "POST $TBM/servicedesk/tickets/*/notes" { return (TJ @{ Result = 1 }) }
    }
    throw "Unexpected call: $($c.Method) $u"
}
$TBase = @{ preview = $false; psa = 'connectwise'; subject = 'Weekly check'; body = 'Two devices need attention.'; companyId = '42'; defaultBoard = 'Help Desk'; priority = 'medium'; internalNote = 'From the weekly check.' }
# Runs the step. -Keep leaves the tickets of the run before in place.
function Invoke-T {
    param([hashtable]$With = @{}, [string[]]$Without = @(), [switch]$Keep, [scriptblock]$Setup = $null)
    if (-not $Keep) { Reset-Scenario }
    if ($Setup) { & $Setup }
    Reset-Mock $TSecrets $THandler
    $b = $TBase.Clone(); foreach ($k in $With.Keys) { $b[$k] = $With[$k] }; foreach ($k in $Without) { $b.Remove($k) }
    $global:NodeIn = TJ $b; $global:NodeOut = $null; $err = ''
    try { $null = & ([scriptblock]::Create("Set-StrictMode -Version Latest`n" + $TStep.script)) } catch { $err = [string]$_.Exception.Message }
    $o = $null; if ($null -ne $global:NodeOut) { $o = TJ $global:NodeOut }
    $posts = @($Mock.Calls | Where-Object { $_.Method -eq 'POST' -and $_.Uri -match '/tickets$' })
    return @{ out = $o; error = $err; creates = $posts.Count; body = $(if ($posts.Count) { Read-Body $posts[0] } else { $null }); writes = @($Mock.Calls | Where-Object { $_.Method -ne 'GET' -and $_.Uri -notmatch 'auth' }).Count }
}
function TSay { param($r) return "err=[$($r.error)] creates=$($r.creates) out=$($r.out | ConvertTo-Json -Depth 6 -Compress)" }

# ---- shape ----
Check 'the step is never retried by AutomationAI' ($TStep.retryCount -eq 0)
Check 'the test input is a preview' (($TStep.testInput | ConvertFrom-Json).preview -eq $true)

# ---- every PSA: one create, then a repeat returns the same ticket ----
$TBoards = @{ connectwise = 'Help Desk'; autotask = 'Monitoring Alert'; halopsa = 'Service Desk'; kaseyabms = '7'; syncro = ''; zendesk = '9' }
foreach ($p in @('connectwise', 'autotask', 'halopsa', 'kaseyabms', 'syncro', 'zendesk')) {
    $w = @{ psa = $p; defaultBoard = $TBoards[$p] }
    $r = Invoke-T ($w + @{ preview = $true })
    Check "${p}: preview writes nothing" ($r.out.status -eq 'preview' -and -not $r.out.delivered -and $r.writes -eq 0 -and -not $r.error) (TSay $r)
    $r = Invoke-T $w
    Check "${p}: live run sends one create and one note" ($r.out.status -eq 'created' -and $r.out.delivered -and $r.creates -eq 1 -and $r.out.ticketId -eq '7001' -and $r.out.noteAdded -and $TS.made.Count -eq 1) (TSay $r)
    $r = Invoke-T $w -Keep
    Check "${p}: a repeated run returns the first ticket" ($r.out.status -eq 'duplicate' -and $r.out.ticketId -eq '7001' -and $r.writes -eq 0 -and $TS.made.Count -eq 1) (TSay $r)
    # An AI triage tool renamed the first ticket (seen live on Autotask, 40 seconds after it was opened).
    $null = Invoke-T $w
    foreach ($t in $TS.made) { foreach ($k in @('summary', 'title', 'Title', 'subject')) { if ($t.PSObject.Properties[$k]) { $t.$k = 'Hardware: warranty renewal' } } }
    $r = Invoke-T $w -Keep
    Check "${p}: a repeated run finds the ticket after a rename" ($r.out.status -eq 'duplicate' -and $r.out.ticketId -eq '7001' -and $r.writes -eq 0) (TSay $r)
    $r = Invoke-T ($w + @{ subject = 'Something else' }) -Keep
    Check "${p}: a different result still gets its own ticket" ($r.out.status -eq 'created' -and $r.creates -eq 1) (TSay $r)
    $r = Invoke-T $w -Setup { $TS.saveThenFail = $true }
    Check "${p}: saved but answered with an error: found, not resent" ($r.creates -eq 1 -and $r.out.status -eq 'created' -and $r.out.ticketId -eq '7001' -and @($r.out.warnings).Count -ge 1) (TSay $r)
    $r = Invoke-T $w -Setup { $TS.createFail = 503 }
    Check "${p}: a failed create is not resent" ($r.creates -eq 1 -and $r.out.status -eq 'failed' -and $r.error -match 'may have been created') (TSay $r)
}

# ---- preview is the default ----
$r = Invoke-T -Without preview; Check 'no preview input means preview' ($r.out.status -eq 'preview' -and $r.writes -eq 0) (TSay $r)
$r = Invoke-T @{ preview = '{{ nodes.x.output.preview }}' }; Check 'an unfilled preview binding means preview' ($r.out.status -eq 'preview' -and $r.writes -eq 0) (TSay $r)
$r = Invoke-T @{ preview = 'False' }; Check 'preview "False" as text goes live' ($r.out.status -eq 'created') (TSay $r)

# ---- the duplicate check ----
$TOther = { param($Title, $Co, $Ago) $null = $TS.made.Add((TJ @{ id = 100; summary = $Title; company = @{ id = $Co; name = 'x' }; closedFlag = $false; dateEntered = (TNow $Ago); _info = @{ dateEntered = (TNow $Ago) } })) }
$r = Invoke-T -Setup { & $TOther 'Weekly check' 42 90 }; Check 'same title 90 minutes ago: a new ticket' ($r.out.status -eq 'created' -and $r.creates -eq 1) (TSay $r)
$r = Invoke-T @{ duplicateMinutes = 120 } -Setup { & $TOther 'Weekly check' 42 90 }; Check 'duplicateMinutes 120 catches it' ($r.out.status -eq 'duplicate' -and $r.out.ticketId -eq '100') (TSay $r)
$r = Invoke-T -Setup { & $TOther 'Weekly check' 43 5 }; Check "another company's ticket is not a duplicate" ($r.out.status -eq 'created') (TSay $r)
$r = Invoke-T -Setup { & $TOther 'Weekly check, part 2' 42 5 }; Check 'a longer title is not a duplicate' ($r.out.status -eq 'created') (TSay $r)
$r = Invoke-T @{ duplicateMinutes = 0 } -Setup { & $TOther 'Weekly check' 42 5 }; Check 'duplicateMinutes 0 turns the check off' ($r.out.status -eq 'created') (TSay $r)
$r = Invoke-T @{ preview = $true } -Setup { & $TOther 'Weekly check' 42 5 }; Check 'preview reports a duplicate too' ($r.out.status -eq 'duplicate' -and -not $r.out.delivered -and $r.writes -eq 0) (TSay $r)
$r = Invoke-T @{ subject = ('Long title ' * 20) }; $r2 = Invoke-T @{ subject = ('Long title ' * 20) } -Keep; Check 'a title ConnectWise shortens is still matched' ($r.out.status -eq 'created' -and $r2.out.status -eq 'duplicate') (TSay $r2)
$r = Invoke-T -Setup { $TS.listFail = 403 }; Check "tickets that can't be listed: one ticket and a warning" ($r.out.status -eq 'created' -and $r.creates -eq 1 -and "$($r.out.warnings)" -match "Couldn't check") (TSay $r)
$r = Invoke-T -Setup { $TS.createFail = 400 }; Check 'a refused create fails plainly' ($r.out.status -eq 'failed' -and $r.creates -eq 1 -and $r.error -match 'HTTP 400' -and $r.error -notmatch 'may have been') (TSay $r)
$r = Invoke-T -Setup { $TS.noteFail = 400 }; Check 'a failed note leaves the ticket delivered' ($r.out.status -eq 'created' -and -not $r.out.noteAdded -and $r.out.message -match "note couldn't" -and -not $r.error) (TSay $r)

$r = Invoke-T @{ deliveryKey = 'run-1' }; $TS.made[0].summary = 'renamed'
$r2 = Invoke-T @{ deliveryKey = 'run-1'; subject = 'New wording' } -Keep; Check 'deliveryKey matches when the title changes' ($r2.out.status -eq 'duplicate') (TSay $r2)
$r = Invoke-T @{ subject = 'Alert [PC01]: disk' }; Check 'brackets in a title are fine' ($r.out.status -eq 'created' -and $r.out.noteAdded) (TSay $r)
$r = Invoke-T @{ psa = 'autotask'; defaultBoard = '29683'; body = ('x' * 9000) }; Check 'a long Autotask body keeps its Ref line' ($r.body.description.Length -le 8000 -and $r.body.description -match 'Ref: [0-9a-f]{8}$') "$($r.body.description.Length)"

# ---- what stops it, in preview as well ----
foreach ($t in @(
        @('no board', @{ defaultBoard = '' }, 'needs defaultBoard'), @('unknown board', @{ defaultBoard = 'Nope' }, 'Nope'),
        @('no company', @{ companyId = '' }, 'Pass the company'), @('unknown company', @{ companyId = ''; companyName = 'Nobody' }, 'no company'),
        @('partial company name', @{ companyId = ''; companyName = 'Cont' }, 'no company named'), @('two companies', @{ companyId = ''; companyName = 'Twin' }, '2 companies'),
        @('no subject', @{ subject = '' }, 'subject'), @('no body', @{ body = '' }, 'body'), @('email channel', @{ channel = 'email' }, 'agent'),
        @('unknown priority', @{ priority = 'whenever' }, "isn't one of"), @('bad map', @{ priorityMap = '{oops' }, 'valid JSON'), @('map to a missing priority', @{ priorityMap = @{ medium = 'Purple' } }, "no ticket priority 'Purple'"),
        @('bad cc', @{ cc = @('not-an-email') }, 'cc has'), @('unknown PSA', @{ psa = 'notapsa' }, "isn't supported"))) {
    foreach ($pv in @($true, $false)) {
        $r = Invoke-T ($t[1] + @{ preview = $pv })
        Check "$($t[0]) stops the run (preview $pv)" ($r.out.status -eq 'failed' -and $r.writes -eq 0 -and $r.error -match $t[2]) (TSay $r)
    }
}

# ---- fields ----
$r = Invoke-T @{ companyId = ''; companyIdentifier = 'contoso' }; Check 'ConnectWise company identifier' ($r.body.company.id -eq 42) (TSay $r)
$r = Invoke-T @{ companyId = ''; companyName = 'contoso' ; psa = 'autotask'; defaultBoard = '29683' }; Check 'company name, any case' ($r.body.companyID -eq 42 -and $r.body.queueID -eq 29683) (TSay $r)
$r = Invoke-T @{ priorityMap = '{"medium":"Someday"}' }; Check 'priorityMap by name (as text)' ($r.body.priority.id -eq 19 -and $null -eq $r.body.PSObject.Properties['impact']) (TSay $r)
$r = Invoke-T @{ priorityMap = @{ high = '11' }; priority = 'medium' }; Check 'a level the map leaves out uses the PSA match' ($r.body.priority.id -eq 13) (TSay $r)
$r = Invoke-T @{ psa = 'autotask'; defaultBoard = '29683'; priorityMap = @{ medium = '3' }; dueDateTime = '2027-01-29T17:00:00Z' }; Check 'Autotask priority id and due date' ($r.body.priority -eq 3 -and $r.body.dueDateTime.ToUniversalTime().ToString('yyyy-MM-ddTHH') -eq '2027-01-29T17') (TSay $r)
$r = Invoke-T @{ psa = 'autotask'; defaultBoard = '29683' }; Check 'Autotask works without a due date' ($r.out.status -eq 'created' -and $r.body.dueDateTime -gt [datetime]::UtcNow) (TSay $r)
$r = Invoke-T @{ psa = 'halopsa'; defaultBoard = 'Service Desk'; priorityMap = @{ medium = 'Planned' } }; Check 'HaloPSA priority by name' ($r.body[0].priority_id -eq 8 -and $r.body[0].team_id -eq 3) (TSay $r)
$r = Invoke-T @{ cc = @('a@contoso.example', 'b@contoso.example') }; Check 'ConnectWise cc' ($r.body.automaticEmailCc -eq 'a@contoso.example;b@contoso.example') (TSay $r)
$r = Invoke-T @{ psa = 'autotask'; defaultBoard = '29683'; cc = 'a@contoso.example' }; Check 'cc is left out on Autotask, with a warning' ($r.out.status -eq 'created' -and "$($r.out.warnings)" -match "can't take cc") (TSay $r)
$r = Invoke-T @{ body = '<div><h2>Report</h2><table><tr><td>PC01</td><td>Replace</td></tr><tr><td>PC02</td><td>Keep</td></tr></table></div>' }; Check 'an HTML body becomes readable text' ($r.body.initialDescription -match '(?m)^PC01\s+Replace\s*$' -and $r.body.initialDescription -notmatch '<') ($r.body.initialDescription)
$r = Invoke-T @{ body = 'Free space <5% on C: and >90% on D:' }; Check 'plain text with < and > is left alone' ($r.body.initialDescription.StartsWith("Free space <5% on C: and >90% on D:`n")) ($r.body.initialDescription)
Complete-Test
