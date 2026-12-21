# Strict-mode harness for password-reset-triage.yml. Runs the four steps in order as the runner does
# (child scope via [scriptblock]::Create), passing each step's output to the next as JSON, with Key Vault
# and Graph mocked. A step that throws is a failed run; safety-gate outcomes must finish without one.
# Usage: pwsh -NoProfile -File password-reset-triage/src/test.ps1   (needs js-yaml on NODE_PATH)
param([string]$Yml = (Join-Path $PSScriptRoot '..\password-reset-triage.yml'))
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$env:RUNNER_KV_NAME = 'kv-test'
$js = "const y=require('js-yaml'),fs=require('fs');const w=y.load(fs.readFileSync(process.argv[1],'utf8'));const o={};for(const a of w.definition.activities){if(a.properties&&a.properties.script){o[a.id]=a.properties.script}};process.stdout.write(JSON.stringify(o))"
$scripts = node -e $js (Resolve-Path $Yml).Path | ConvertFrom-Json
$fail = 0
function Check { param($Name, [bool]$Ok, $Detail) if ($Ok) { Write-Host "PASS $Name" } else { Write-Host "FAIL $Name :: $Detail"; $script:fail++ } }

$global:Scenario = ''; $global:NodeIn = $null; $global:NodeOut = $null; $global:Calls = @()
function Get-NodeInput { $global:NodeIn }
function Set-NodeOutput { param($o) $global:NodeOut = $o }
function Get-AzKeyVaultSecret { param($VaultName, $Name, [switch]$AsPlainText, $ErrorAction)
    if ($global:Scenario -eq 'nosecrets') { return $null }
    if ($Name -eq 'PasswordReset-NotifySender') { if ($global:Scenario -like 'notefails-mgr*') { return 'it@msp.example' }; return $null }
    $psaSecrets = @{ 'PSA-Type' = 'connectwise'; 'CW-ApiUrl' = 'https://api-na.example.com/v4_6_release/apis/3.0'; 'CW-CompanyID' = 'examplemsp'; 'CW-PublicKey' = 'SECRET-cw-pub'; 'CW-PrivateKey' = 'SECRET-cw-priv'; 'CW-ClientId' = 'SECRET-cw-cid' }
    if ($global:Scenario -ne 'nopsa' -and $psaSecrets.ContainsKey($Name)) { return $psaSecrets[$Name] }
    @{ 'M365-ClientId' = 'cid'; 'M365-ClientSecret' = 'csec'; 'M365-TenantId' = '00000000-0000-0000-0000-000000000001' }[$Name] }
# ConnectWise ticket 29410 keeps its notes, so the marker check and read-back see what was written.
$global:TNotes = New-Object System.Collections.ArrayList
$TCW = 'https://api-na.example.com/v4_6_release/apis/3.0'
function Invoke-RestMethod { param($Method = 'Get', $Uri, $Headers, $ContentType, $Body, $ErrorAction, [int]$MaximumRedirection = -1, $TimeoutSec, $SkipHttpErrorCheck, $StatusCodeVariable, $ResponseHeadersVariable)
    $global:Calls += , "$Method $Uri"
    $global:Bodies += , [string]$Body
    if ($Uri -like "$TCW/service/tickets/29410/notes*") {
        if ($Method -eq 'Get') { return , @($global:TNotes | ForEach-Object -Begin { $i = 0 } -Process { $i++; [pscustomobject]@{ id = $i; text = $_; internalAnalysisFlag = $true; detailDescriptionFlag = $false; resolutionFlag = $false } }) }
        if ($global:Scenario -like 'notefails*') { throw "ConnectWise refused the note: $(($Body | ConvertFrom-Json).text)" }
        $null = $global:TNotes.Add([string](($Body | ConvertFrom-Json).text)); return [pscustomobject]@{ id = 9001 } }
    if ($Uri -like "$TCW/service/tickets/29410*") {
        if ($global:Scenario -eq 'psadown') { throw 'ConnectWise returned 503' }
        return [pscustomobject]@{ id = 29410; company = [pscustomobject]@{ id = 250 } } }
    if ($Uri -like '*/v1.0/users/u1/manager*') { if ($global:Scenario -like 'notefails-mgr*') { return [pscustomobject]@{ mail = 'boss@contoso.example'; userPrincipalName = 'boss@contoso.example' } }; throw 'Graph returned 404 (no manager)' }
    if ($Uri -like '*/sendMail' -and $global:Scenario -eq 'notefails-mgr-mailfails') { throw "Graph refused the mail: $Body" }
    if ($Uri -like '*oauth2/v2.0/token') { return [pscustomobject]@{ access_token = 'tok' } }
    if ($Uri -like '*/v1.0/users[?]*') {
        if ($global:Scenario -eq 'lookuperror') { throw 'Graph returned 500' }
        if ($global:Scenario -eq 'notfound') { return [pscustomobject]@{ value = @() } }
        $u = [pscustomobject]@{ id = 'u1'; displayName = 'Alex Wilber'; userPrincipalName = 'alex@contoso.example'; mail = 'alex@contoso.example'; accountEnabled = ($global:Scenario -ne 'disabled'); userType = $(if ($global:Scenario -eq 'guest') { 'Guest' } else { 'Member' }) }
        return [pscustomobject]@{ value = @($u) } }
    if ($Uri -like '*/memberOf*') {
        if ($global:Scenario -eq 'privileged') { return [pscustomobject]@{ value = @([pscustomobject]@{ '@odata.type' = '#microsoft.graph.directoryRole'; id = 'r1'; displayName = 'Global Administrator' }) } }
        return [pscustomobject]@{ value = @() } }
    if ($Method -in 'Patch', 'Post') { return [pscustomobject]@{} }
    throw "Unmocked $Method $Uri"
}

function Invoke-Run { param($Ticket)
    $global:Calls = @(); $global:Bodies = @(); $global:TNotes.Clear(); $global:NodeIn = $Ticket; $threw = $null; $global:Outs = @()
    foreach ($id in 'node-1', 'node-2', 'node-3', 'node-4') {
        $global:NodeOut = $null
        try { & ([scriptblock]::Create($scripts.$id)) } catch { $threw = "$id : $($_.Exception.Message)"; break }
        $global:Outs += , ($global:NodeOut | ConvertTo-Json -Depth 10)
        $global:NodeIn = $global:NodeOut | ConvertTo-Json -Depth 10 | ConvertFrom-Json
    }
    # The password is whatever the first PATCH set; it must appear in no step output and only in the ticket note.
    $pw = ''; $p = @($global:Bodies | Where-Object { $_ -like '*passwordProfile*' }); if ($p.Count) { $pw = [string](($p[0] | ConvertFrom-Json).passwordProfile.password) }
    $leak = $false; if ($pw) { foreach ($o in $global:Outs) { if ([string]$o -like "*$pw*") { $leak = $true } } }
    [pscustomobject]@{ Threw = $threw; Out = $global:NodeIn; Patched = @($global:Calls | Where-Object { $_ -like 'Patch *' }).Count; Password = $pw; Leak = $leak; Notes = @($global:TNotes) }
}
function Ticket { param($Target = 'alex@contoso.example', $By = 'alex@contoso.example')
    $t = [ordered]@{ id = 29410; ticketNumber = 'T20260614.0007'; contactID = 8841; contactEmail = $Target; companyTenantId = '' }
    if ($By) { $t['submittedByUPN'] = $By }
    [pscustomobject]$t }

$cases = @(
    @{ Name = 'self-request resets'; Scenario = 'self'; Ticket = (Ticket); Status = 'complete'; Patch = 1 }
    @{ Name = 'other requester held for confirmation'; Scenario = 'self'; Ticket = (Ticket -By 'megan@contoso.example'); Status = 'pending_confirmation'; Patch = 0 }
    @{ Name = 'target not found ends incomplete'; Scenario = 'notfound'; Ticket = (Ticket); Status = 'incomplete'; Patch = 0; Note = 'No Microsoft 365 account*' }
    @{ Name = 'guest ends incomplete'; Scenario = 'guest'; Ticket = (Ticket); Status = 'incomplete'; Patch = 0; Note = '*guest*' }
    @{ Name = 'disabled ends incomplete'; Scenario = 'disabled'; Ticket = (Ticket); Status = 'incomplete'; Patch = 0; Note = '*disabled*' }
    @{ Name = 'privileged role ends incomplete'; Scenario = 'privileged'; Ticket = (Ticket); Status = 'incomplete'; Patch = 0; Note = '*privileged role*' }
    @{ Name = 'no requester ends incomplete'; Scenario = 'self'; Ticket = (Ticket -By ''); Status = 'incomplete'; Patch = 0; Note = '*no authenticated requester*' }
)
foreach ($c in $cases) {
    $global:Scenario = $c.Scenario
    $r = Invoke-Run $c.Ticket
    $ok = (-not $r.Threw) -and $r.Out.status -eq $c.Status -and $r.Patched -eq $c.Patch
    if ($ok -and $c.Contains('Note')) { $ok = [string]$r.Out.internal_note -like $c.Note }
    $detail = if ($r.Threw) { "threw: $($r.Threw)" } else { "status=$($r.Out.status) patched=$($r.Patched) note=$($r.Out.internal_note)" }
    Check $c.Name $ok $detail
}

# The temporary password: only in one internal note that the runner posts, never in any step's output.
$global:Scenario = 'self'; $r = Invoke-Run (Ticket)
Check 'password posted in one internal ticket note' ($r.Password -and $r.Notes.Count -eq 1 -and $r.Notes[0] -like "*$($r.Password)*") "notes=$($r.Notes.Count)"
Check 'password in no step output (run results go to the AutomationAI tenant)' ($r.Password -and -not $r.Leak) 'leaked'
Check 'output says where the password is' ([string]$r.Out.internal_note -like '*separate internal note*' -and [string]$r.Out.internal_note -notlike "*$($r.Password)*") "note=$($r.Out.internal_note)"

# No PSA, or the ticket can't be reached: nothing is reset, because the password could not be delivered.
foreach ($s in 'nopsa', 'psadown') {
    $global:Scenario = $s; $r = Invoke-Run (Ticket)
    Check "$s : no reset, run fails" ([bool]$r.Threw -and $r.Patched -eq 0 -and [string]$r.Threw -like '*No reset*') "threw=$($r.Threw) patched=$($r.Patched)"
}

# The note can't be posted after the reset: the password is replaced with an unseen one and a technician takes over.
$global:Scenario = 'notefails'; $r = Invoke-Run (Ticket)
$pws = @($global:Bodies | Where-Object { $_ -like '*passwordProfile*' } | ForEach-Object { [string](($_ | ConvertFrom-Json).passwordProfile.password) })
$anyLeak = $false; foreach ($o in $global:Outs) { foreach ($x in $pws) { if ($x -and [string]$o -like "*$x*") { $anyLeak = $true } } }
Check 'note fails: password replaced, incomplete, no password anywhere' (-not $r.Threw -and $r.Patched -eq 2 -and $pws[0] -ne $pws[1] -and $r.Out.status -eq 'incomplete' -and -not $anyLeak -and $r.Notes.Count -eq 0 -and [string]$r.Out.internal_note -like '*Reset the password again by hand*') "status=$($r.Out.status) patched=$($r.Patched) leak=$anyLeak note=$($r.Out.internal_note)"

# The note can't be posted but the user's manager can be emailed: the password goes to the manager only.
$global:Scenario = 'notefails-mgr'; $r = Invoke-Run (Ticket)
$mail = @(for ($i = 0; $i -lt $global:Calls.Count; $i++) { if ($global:Calls[$i] -like 'Post */sendMail') { $global:Bodies[$i] } })
Check 'note fails, manager emailed: one reset, complete, password only in the email' (-not $r.Threw -and $r.Patched -eq 1 -and $r.Out.status -eq 'complete' -and -not $r.Leak -and $mail.Count -eq 1 -and $mail[0].Contains($r.Password) -and ($mail[0] | ConvertFrom-Json).message.toRecipients[0].emailAddress.address -eq 'boss@contoso.example') "status=$($r.Out.status) patched=$($r.Patched) mails=$($mail.Count) leak=$($r.Leak)"
Check 'note fails, manager emailed: output names the manager, not the password' ([string]$r.Out.internal_note -like "*emailed to the user's manager (boss@contoso.example)*" -and [string]$r.Out.internal_note -notlike "*$($r.Password)*") "note=$($r.Out.internal_note)"
# The manager email fails too: replaced, incomplete, no leak, error text scrubbed.
$global:Scenario = 'notefails-mgr-mailfails'; $r = Invoke-Run (Ticket)
$pws = @($global:Bodies | Where-Object { $_ -like '*passwordProfile*' } | ForEach-Object { [string](($_ | ConvertFrom-Json).passwordProfile.password) })
$anyLeak = $false; foreach ($o in $global:Outs) { foreach ($x in $pws) { if ($x -and ([string]$o).Contains($x)) { $anyLeak = $true } } }
Check 'note and manager email fail: replaced, incomplete, no leak' (-not $r.Threw -and $r.Patched -eq 2 -and $r.Out.status -eq 'incomplete' -and -not $anyLeak -and ($global:Outs -join ' ').Contains('[removed]')) "status=$($r.Out.status) patched=$($r.Patched) leak=$anyLeak"

# Setup and API errors must still fail the run.
foreach ($s in 'nosecrets', 'lookuperror') {
    $global:Scenario = $s
    $r = Invoke-Run (Ticket)
    Check "$s fails the run" ([bool]$r.Threw -and $r.Patched -eq 0) "threw=$($r.Threw)"
}

if ($fail) { Write-Host "$fail check(s) failed"; exit 1 } else { Write-Host 'All checks passed' }
