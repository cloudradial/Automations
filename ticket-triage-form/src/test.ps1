<#
.SYNOPSIS
Tests how Ticket Triage (Form) finds its settings, reads the ticket and sets the status.

.DESCRIPTION
Runs the "read" and "apply" steps exactly as they are in ticket-triage-form.yml, with the runner Key Vault, ConnectWise
and CloudRadial mocked. Covers the client's own TicketTriageSettings token, the partner-wide one, the defaults, the
ticket facts sent to the AI, and the changes sent to ConnectWise. The AI step is not covered: its answer is a fixed
string. Placeholder data only (Contoso, Example MSP).
Test variables start with T, so a step variable of the same name can't hide them from the mocks.

.EXAMPLE
PS> pwsh -NoProfile -File ticket-triage-form/src/test.ps1

.NOTES
Needs node and js-yaml: JS_YAML_PATH, NODE_PATH, or npm install in _shared.
#>
. (Join-Path $PSScriptRoot '..\..\_shared\tests\mock.ps1')

$node = (Get-Command node -ErrorAction Stop).Source
& $node (Join-Path $PSScriptRoot 'build.js') --check
if ($LASTEXITCODE -ne 0) { Write-Host 'FAIL the .yml is out of date: run node src/build.js' -ForegroundColor Red; exit 1 }
$yml = Join-Path $PSScriptRoot '..\ticket-triage-form.yml'
$js = "const y=(()=>{try{return require('js-yaml')}catch{return require(process.env.JS_YAML_PATH||require('path').resolve('$($Shared.Replace('\', '/'))/node_modules/js-yaml'))}})();const d=y.load(require('fs').readFileSync(process.argv[1],'utf8'));const a=d.definition.activities.find(x=>x.type==='powershell-script'&&x.properties.script.includes('NODE: Read the ticket and board'));const b=d.definition.activities.find(x=>x.type==='powershell-script'&&x.properties.script.includes('NODE: Apply the triage'));console.log(JSON.stringify({s:a.properties.script,p:b.properties.script}));"
$TBoth = (& $node -e $js $yml) | ConvertFrom-Json; $TStep = $TBoth.s; $TApply = $TBoth.p

$global:NodeIn = $null; $global:NodeOut = $null
function Get-NodeInput { return $global:NodeIn }
function Set-NodeOutput { param($o) $global:NodeOut = $o }
# The steps use this to find the ConnectWise API host and to send changes. Changes are kept in TSent.
$global:TSent = [System.Collections.Generic.List[object]]::new()
function Invoke-WebRequest {
    [CmdletBinding()] param($Method, $Uri, $Headers, $ContentType, $Body, $MaximumRedirection, [switch]$SkipHttpErrorCheck)
    if ($Method -ne 'Get') { $global:TSent.Add([pscustomobject]@{ method = $Method; uri = $Uri; body = ($Body | ConvertFrom-Json) }); return [pscustomobject]@{ Content = '{"id":4242}'; StatusCode = 200; Headers = @{} } }
    return [pscustomobject]@{ Content = '[]'; StatusCode = 200; Headers = @{} }
}

$TCR = 'https://api.example.cloudradial.test'; $TCW = 'https://cw.example.com/v4_6_release/apis/3.0'
$TSecrets = @{ 'CW-ApiUrl' = $TCW; 'CW-CompanyID' = 'examplemsp'; 'CW-PublicKey' = 'pub'; 'CW-PrivateKey' = 'priv'; 'CW-ClientId' = 'cid'; 'CloudRadial-BaseUrl' = $TCR; 'CloudRadial-PublicKey' = 'pub'; 'CloudRadial-PrivateKey' = 'priv' }
$TPartner = '{"board":"Partner Board","priority":"Priority 2 - High","aiType":false,"note":false}'
$TClient = '{"board":"Client Board","priority":"Priority 4 - Low","aiType":true,"note":true}'
$TOData = "$TCR/v2/odata/token*"; $TDirect = "$TCR/v2/token/*"

# client: the client's token value; partner: the partner-wide value ($null answers 404); bare: reply without { data }.
function Reset-TScenario {
    param([hashtable]$With = @{})
    $global:TS = @{ client = $null; partner = $null; bare = $false; partnerError = 0; clientError = 0; ticketBoardId = 3; ticketStatus = 'New' }
    foreach ($k in $With.Keys) { $global:TS[$k] = $With[$k] }
    Reset-Mock $TSecrets $THandler
}
$THandler = {
    param($c, $n)
    $S = $global:TS; $u = [uri]::UnescapeDataString($c.Uri); $k = "$($c.Method) $u"
    switch -Wildcard ($k) {
        "GET $TCR/v2/odata/token[?]*" {   # company tokens only: the API never lists partner-wide ones here
            if ($S.clientError) { New-HttpError $S.clientError '' }
            if ($null -ne $S.client -and $u -like '*companyId eq 7') { return [pscustomobject]@{ value = @([pscustomobject]@{ companyId = 7; name = 'TicketTriageSettings'; value = $S.client }) } }
            return [pscustomobject]@{ value = @() }
        }
        "GET $TCR/v2/token/TicketTriageSettings[?]companyId=0" {
            if ($S.partnerError) { New-HttpError $S.partnerError '' }
            if ($null -eq $S.partner) { New-HttpError 404 '' }
            $tok = [pscustomobject]@{ companyId = 0; token = 'TicketTriageSettings'; value = $S.partner; type = 1 }
            if ($S.bare) { return $tok }
            return [pscustomobject]@{ data = $tok; success = $true }
        }
        "GET $TCW/service/tickets/4242" { return [pscustomobject]@{ id = 4242; summary = 'Printer offline'; board = [pscustomobject]@{ id = $S.ticketBoardId; name = 'Opened Board' }; status = [pscustomobject]@{ id = 99; name = $S.ticketStatus }; company = [pscustomobject]@{ name = 'Contoso' }; contactName = 'Sam Example' } }
        "GET $TCW/service/tickets/4242/notes[?]*" { return , @([pscustomobject]@{ id = 1; text = 'The printer shows offline.' }) }
        "GET $TCW/service/boards[?]*" { $null = $u -match 'name="([^"]+)"'; return , @([pscustomobject]@{ id = 3; name = $Matches[1] }) }
        "GET $TCW/service/boards/3/typeSubTypeItemAssociations[?]*" { return , @([pscustomobject]@{ type = [pscustomobject]@{ id = 1; name = 'Printer' }; subType = [pscustomobject]@{ id = 2; name = 'Offline' } }) }
        "GET $TCW/service/boards/3/types[?]*" { return , @([pscustomobject]@{ id = 1; name = 'Printer' }) }
        "GET $TCW/service/boards/3/subtypes[?]*" { return , @() }
        "GET $TCW/service/boards/3/statuses[?]*" { return , @([pscustomobject]@{ id = 5; name = 'New'; defaultFlag = $true }, [pscustomobject]@{ id = 6; name = 'In Progress'; defaultFlag = $false }) }
        "GET $TCW/service/priorities[?]*" { return , @(@('Priority 2 - High', 'Priority 3 - Medium', 'Priority 4 - Low') | ForEach-Object { [pscustomobject]@{ id = [int]($_ -replace '\D', ''); name = $_ } }) }
    }
    throw "Unexpected call in test: $k"
}
function Invoke-TRead {
    param($CompanyId = 7)
    $body = @{ ticket = @{ id = 4242; subject = 'Printer/Scanner Issue' } }
    if ($null -ne $CompanyId) { $body.company = @{ id = $CompanyId } }
    $global:NodeIn = @{ trigger = ($body | ConvertTo-Json -Depth 5 | ConvertFrom-Json) }; $global:NodeOut = $null; $err = ''
    try { & ([scriptblock]::Create("Set-StrictMode -Version Latest`n" + $TStep)) } catch { $err = [string]$_.Exception.Message }
    $o = if ($null -ne $global:NodeOut) { $global:NodeOut | ConvertTo-Json -Depth 8 | ConvertFrom-Json } else { [pscustomobject]@{ status = ''; settingsSource = ''; boardName = ''; priorityName = ''; aiType = $null; addNote = $null } }
    return @{ out = $o; error = $err }
}
function Test-TUsed { param($R, [string]$Source, [string]$Board, [string]$Priority, [bool]$Ai, [bool]$Note)
    $o = $R.out; return (-not $R.error -and $o.status -eq 'ready' -and $o.settingsSource -like $Source -and $o.boardName -eq $Board -and $o.priorityName -eq $Priority -and $o.aiType -eq $Ai -and $o.addNote -eq $Note) }
function Show-T { param($R) return "$($R.error) $($R.out | ConvertTo-Json -Compress -Depth 5) $(Show-Calls)" }

Reset-TScenario @{ partner = $TPartner }
$r = Invoke-TRead
Check 'partner settings, reply wrapped in data: used when the client has none' (Test-TUsed $r 'partner settings' 'Partner Board' 'Priority 2 - High' $false $false) (Show-T $r)
Check 'the client lookup still runs first' (@(Get-Calls 'GET' $TOData).Count -eq 1 -and @(Get-Calls 'GET' $TDirect).Count -eq 1) (Show-Calls)

Reset-TScenario @{ partner = $TPartner; bare = $true }
$r = Invoke-TRead
Check 'partner settings, bare reply: used the same way' (Test-TUsed $r 'partner settings' 'Partner Board' 'Priority 2 - High' $false $false) (Show-T $r)

Reset-TScenario @{ client = $TClient; partner = $TPartner }
$r = Invoke-TRead
Check 'client settings win over partner settings' (Test-TUsed $r 'client settings' 'Client Board' 'Priority 4 - Low' $true $true) (Show-T $r)
Check 'client settings found: the partner token is not read' (@(Get-Calls 'GET' $TDirect).Count -eq 0) (Show-Calls)

Reset-TScenario @{ client = ''; partner = $TPartner }
$r = Invoke-TRead
Check 'an empty client token falls through to partner settings' (Test-TUsed $r 'partner settings' 'Partner Board' 'Priority 2 - High' $false $false) (Show-T $r)

foreach ($id in @($null, 0)) {
    Reset-TScenario @{ partner = $TPartner }
    $r = Invoke-TRead $id
    Check "company id '$id': no client lookup, partner settings used" ((Test-TUsed $r 'partner settings' 'Partner Board' 'Priority 2 - High' $false $false) -and @(Get-Calls 'GET' $TOData).Count -eq 0) (Show-T $r)
}

Reset-TScenario
$r = Invoke-TRead
Check 'no settings anywhere (404): plain defaults, with no error reported' (Test-TUsed $r 'defaults' 'Opened Board' 'Priority 3 - Medium' $true $true) (Show-T $r)

Reset-TScenario @{ partnerError = 403 }
$r = Invoke-TRead
Check 'partner read fails (403): defaults, with the reason' (Test-TUsed $r 'defaults (settings could not be read:*403*' 'Opened Board' 'Priority 3 - Medium' $true $true) (Show-T $r)

Reset-TScenario @{ clientError = 500; partner = $TPartner }
$r = Invoke-TRead
Check 'client read fails (500): defaults, with the reason' (Test-TUsed $r 'defaults (settings could not be read:*500*' 'Opened Board' 'Priority 3 - Medium' $true $true) (Show-T $r)

Reset-TScenario @{ partner = 'not json' }
$r = Invoke-TRead
Check 'partner settings are not valid JSON: defaults, with the reason' (Test-TUsed $r 'defaults (settings could not be read:*' 'Opened Board' 'Priority 3 - Medium' $true $true) (Show-T $r)

# ---- the ticket survives the step (1.0.1 lost it while reading the board's types) ----
Reset-TScenario @{ ticketStatus = 'In Progress' }
$r = Invoke-TRead
$f = if ($r.out.PSObject.Properties['facts_json']) { $r.out.facts_json | ConvertFrom-Json } else { $null }
Check 'the AI gets the ticket summary, company, contact and description' ($f.summary -eq 'Printer offline' -and $f.company -eq 'Contoso' -and $f.contact -eq 'Sam Example' -and $f.description -eq 'The printer shows offline.') (Show-T $r)
Check 'the current board and status are the ticket''s own' ($r.out.currentBoard -eq 'Opened Board' -and $r.out.currentStatus -eq 'In Progress') (Show-T $r)
Check 'the board''s pairs are still offered' ($r.out.options -eq 'Printer > Offline') (Show-T $r)

# ---- status sent to ConnectWise ----
function Invoke-TApply {
    param($Read, [string]$Ai = '{"type":"Printer","subtype":"Offline","reason":"It shows offline."}')
    $global:TSent.Clear(); $global:NodeIn = @{ read = $Read; pick = $Ai }; $global:NodeOut = $null; $err = ''
    try { & ([scriptblock]::Create("Set-StrictMode -Version Latest`n" + $TApply)) } catch { $err = [string]$_.Exception.Message }
    $patch = @($global:TSent | Where-Object { $_.method -eq 'PATCH' })
    return @{ out = $global:NodeOut; error = $err; ops = @($patch | ForEach-Object { $_.body } | ForEach-Object { $_ }); notes = @($global:TSent | Where-Object { $_.uri -like '*/notes' }) }
}
function Get-TOp { param($A, [string]$Path) return ($A.ops | Where-Object { $_.path -eq $Path } | Select-Object -First 1) }
function Show-A { param($A) return "$($A.error) $($A.out | ConvertTo-Json -Compress -Depth 5) $($A.ops | ConvertTo-Json -Compress -Depth 5)" }

foreach ($c in @(
        @{ name = 'already on the board: the status is left alone'; board = 3; status = 'In Progress'; want = $null }
        @{ name = 'already on the board with an inactive status: still left alone'; board = 3; status = 'Old Status'; want = $null }
        @{ name = 'moved, and the new board has the same status: that board''s copy is used'; board = 8; status = 'In Progress'; want = 6 }
        @{ name = 'moved, and the new board lacks the status: the board default is used'; board = 8; status = 'Old Status'; want = 5 })) {
    Reset-TScenario @{ partner = '{"board":"Triage Board"}'; ticketBoardId = $c.board; ticketStatus = $c.status }
    $a = Invoke-TApply (Invoke-TRead).out
    $op = Get-TOp $a 'status'; $got = if ($op) { [int]$op.value.id } else { $null }
    Check $c.name (-not $a.error -and $a.out.status -eq 'success' -and $got -eq $c.want -and (Get-TOp $a 'board').value.id -eq 3) (Show-A $a)
}
Check 'the type, subtype and internal note are sent' ((Get-TOp $a 'type').value.id -eq 1 -and (Get-TOp $a 'subType').value.id -eq 2 -and $a.notes.Count -eq 1 -and $a.notes[0].body.internalAnalysisFlag) (Show-A $a)

$rd = (Invoke-TRead).out; $rd.confirm = $false
$a = Invoke-TApply $rd
Check 'a preview sends nothing to ConnectWise' ($a.out.status -eq 'preview' -and $global:TSent.Count -eq 0) (Show-A $a)

Complete-Test
