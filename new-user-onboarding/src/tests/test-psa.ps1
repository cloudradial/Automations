# Strict-mode harness for the PSA steps: the direct workflow's PSA ticket and manager and
# Internal note and result nodes, and the agent workflow's Note the ticket node, on all six PSAs.
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$dir = $(if ($env:NUO_NODE_DIR) { $env:NUO_NODE_DIR } else { $PSScriptRoot })
$env:RUNNER_KV_NAME = 'kv-test'
$global:NoteFails = $false

function Get-NodeInput { return $global:NodeIn }
function Set-NodeOutput { param($o) $global:NodeOut = $o }
function Get-AzKeyVaultSecret { param($VaultName, $Name, [switch]$AsPlainText)
    if ($global:Secrets.Contains($Name)) { return $global:Secrets[$Name] }; return $null }
function Invoke-RestMethod { param($Method, $Uri, $Headers, $Body, $ContentType, $Form)
    $global:Calls += [pscustomobject]@{ Method = [string]$Method; Uri = [string]$Uri; Body = $(if ($Body -is [string]) { $Body } else { '' }); Headers = $Headers }
    if ($Uri -like 'https://login.microsoftonline.com/*') { return [pscustomobject]@{ access_token = 'graph-token' } }
    if ($Uri -like '*/sendMail' -and $Uri -like '*fail*') { throw "Response status code does not indicate success: 403 (Forbidden). $Body" }
    # A PSA that refuses the note and echoes it back, to prove the password is taken out of the error.
    if ($global:NoteFails -and $Method -eq 'POST' -and $Uri -like '*/notes') { throw "Response status code does not indicate success: 403 (Forbidden). $Body" }
    if ($Uri -like '*/auth/token') { return [pscustomobject]@{ access_token = 'halo-token' } }
    if ($Uri -like '*/v2/security/authenticate') { return [pscustomobject]@{ Result = [pscustomobject]@{ AccessToken = 'bms-token' } } }
    if ($Uri -like '*/TicketNotes/entityInformation/fields') { return [pscustomobject]@{ fields = @(
        [pscustomobject]@{ name = 'publish'; picklistValues = @([pscustomobject]@{ value = '1'; label = 'All Autotask Users'; isActive = $true }, [pscustomobject]@{ value = '2'; label = 'Internal Only'; isActive = $true }) },
        [pscustomobject]@{ name = 'noteType'; picklistValues = @([pscustomobject]@{ value = '13'; label = 'System Workflow Note'; isActive = $true }, [pscustomobject]@{ value = '1'; label = 'Task Detail'; isActive = $true }) }) } }
    # New tickets: ConnectWise answers with the ticket, Zendesk wraps it. A ConnectWise company identifier lookup finds 42.
    if ($Method -eq 'POST' -and $Uri -like '*/service/tickets') { return [pscustomobject]@{ id = 5001 } }
    if ($Method -eq 'POST' -and $Uri -like '*/api/v2/tickets') { return [pscustomobject]@{ ticket = [pscustomobject]@{ id = 7001 } } }
    if ($Method -eq 'GET' -and $Uri -like '*/company/companies?*') { return , @([pscustomobject]@{ id = 42 }) }
    return [pscustomobject]@{ id = 1 }
}
function RoundTrip { param($o) return ($o | ConvertTo-Json -Depth 20 | ConvertFrom-Json) }
function Run { param([string]$File, $In) $global:Calls = @(); $global:NodeIn = (RoundTrip $In); & ([scriptblock]::Create((Get-Content -Raw (Join-Path $dir $File)))); return (RoundTrip $global:NodeOut) }

$mockSecrets = @{
    connectwise = @{ 'CW-ApiUrl' = 'https://cw.example.com/v4_6_release/apis/3.0'; 'CW-CompanyID' = 'example'; 'CW-PublicKey' = 'pub'; 'CW-PrivateKey' = 'priv'; 'CW-ClientId' = 'cid' }
    autotask    = @{ 'Autotask-ApiUrl' = 'https://webservices.autotask.example'; 'Autotask-ApiIntegrationCode' = 'code'; 'Autotask-Username' = 'api@example.com'; 'Autotask-Secret' = 'sec' }
    halopsa     = @{ 'Halo-ApiUrl' = 'https://halo.example.com'; 'Halo-ClientId' = 'cid'; 'Halo-ClientSecret' = 'sec' }
    kaseyabms   = @{ 'KaseyaBMS-ApiUrl' = 'https://bms.example.com'; 'KaseyaBMS-Username' = 'u'; 'KaseyaBMS-Password' = 'p'; 'KaseyaBMS-CompanyName' = 'Example MSP'; 'KaseyaBMS-NoteTypeId' = '4' }
    syncro      = @{ 'Syncro-ApiUrl' = 'https://example.syncromsp.com/api/v1'; 'Syncro-ApiKey' = 'key' }
    zendesk     = @{ 'Zendesk-BaseUrl' = 'https://example.zendesk.com'; 'Zendesk-Email' = 'agent@example.com'; 'Zendesk-ApiToken' = 'tok' }
}
# The call each PSA's note should end with, and what its body must contain.
$expect = @{
    connectwise = @('POST', 'https://cw.example.com/v4_6_release/apis/3.0/service/tickets/12345/notes', '"internalAnalysisFlag":true')
    autotask    = @('POST', 'https://webservices.autotask.example/atservicesrest/v1.0/Tickets/12345/Notes', '"publish":2')
    halopsa     = @('POST', 'https://halo.example.com/api/Actions', '"hiddenfromuser":true')
    kaseyabms   = @('POST', 'https://bms.example.com/v2/servicedesk/tickets/12345/notes', '"IsInternal":true')
    syncro      = @('POST', 'https://example.syncromsp.com/api/v1/tickets/12345/comment', '"hidden":true')
    zendesk     = @('PUT', 'https://example.zendesk.com/api/v2/tickets/12345', '"public":false')
}
$fail = 0
function Check { param($Name, [bool]$Ok, $Detail) if ($Ok) { Write-Host "PASS $Name" } else { Write-Host "FAIL $Name :: $Detail"; $script:fail++ } }
function Last { return @($global:Calls)[-1] }
function Show { return (@($global:Calls | ForEach-Object { "$($_.Method) $($_.Uri)" }) -join ' ; ') }

$finishState = [ordered]@{ status = 'ok'; confirm = $true; ticketId = '12345'; upn = 'sam.starter@contoso.com'; userId = 'u1'
    fields = [ordered]@{ displayName = 'Sam Starter'; psa = ''; startDate = '2026-10-12'; submittedByUpn = 'manager@contoso.com'; deviceType = ''; otherAdditions = '' }
    actions = @('Created the account'); warnings = @(); followUp = @(); plan = @() }

# --- Direct workflow: internal note on each PSA, picked by the PSA-Type secret ---
foreach ($psa in @('connectwise', 'autotask', 'halopsa', 'kaseyabms', 'syncro', 'zendesk')) {
    $global:Secrets = @{ 'PSA-Type' = $psa } + $mockSecrets[$psa]
    $o = Run 'node-node-finish.ps1' $finishState
    $l = Last; $e = $expect[$psa]
    Check "direct note: $psa" ($l.Method -eq $e[0] -and $l.Uri -eq $e[1] -and $l.Body.Contains($e[2]) -and (@($o.actions) -join ' ') -match 'Posted the internal note to') "$(Show) / $($l.Body) / $(@($o.warnings) -join ' ')"
}
# Autotask details: label-matched ids, never System Workflow Note, and a title.
$global:Secrets = @{ 'PSA-Type' = 'autotask' } + $mockSecrets['autotask']
$o = Run 'node-node-finish.ps1' $finishState
$b = (Last).Body | ConvertFrom-Json
Check 'autotask: Internal Only publish, Task Detail type, titled' ($b.publish -eq 2 -and $b.noteType -eq 1 -and $b.title -eq 'New user onboarding' -and $b.ticketID -eq 12345) ((Last).Body)
Check 'autotask: headers' ((Last).Headers['ApiIntegrationCode'] -eq 'code' -and (Last).Headers['UserName'] -eq 'api@example.com') 'headers'
$global:Secrets = @{ 'PSA-Type' = 'autotask'; 'Autotask-NotePublishId' = '7'; 'Autotask-NoteTypeId' = '9' } + $mockSecrets['autotask']
$o = Run 'node-node-finish.ps1' $finishState
$b = (Last).Body | ConvertFrom-Json
Check 'autotask: secret ids override the picklist' ($b.publish -eq 7 -and $b.noteType -eq 9 -and @($global:Calls | Where-Object { $_.Uri -like '*entityInformation*' }).Count -eq 0) (Show)

# psa input beats the secret; aliases work.
$s = RoundTrip $finishState; $s.fields.psa = 'zendesk-ticketing'
$global:Secrets = @{ 'PSA-Type' = 'connectwise' } + $mockSecrets['zendesk']
$o = Run 'node-node-finish.ps1' $s
Check 'psa input (alias) beats PSA-Type' ((Last).Uri -eq $expect['zendesk'][1]) (Show)
# No PSA-Type but ConnectWise secrets: falls back to ConnectWise (runners set up before PSA-Type).
$global:Secrets = $mockSecrets['connectwise'].Clone()
$o = Run 'node-node-finish.ps1' $finishState
Check 'no PSA-Type + CW secrets -> ConnectWise' ((Last).Uri -eq $expect['connectwise'][1]) (Show)
# Nothing set up: no calls, a clear warning.
$global:Secrets = @{}
$o = Run 'node-node-finish.ps1' $finishState
Check 'no PSA -> warning, no calls' ($global:Calls.Count -eq 0 -and (@($o.warnings) -join ' ') -match 'No PSA is set up') "$(Show) / $(@($o.warnings) -join ' ')"
$global:Secrets = @{ 'PSA-Type' = 'freshdesk' }
$o = Run 'node-node-finish.ps1' $finishState
Check 'unsupported PSA -> warning' ($global:Calls.Count -eq 0 -and (@($o.warnings) -join ' ') -match "isn't supported") (@($o.warnings) -join ' ')
$global:Secrets = @{ 'PSA-Type' = 'autotask'; 'Autotask-ApiUrl' = 'https://webservices.autotask.example' }
$o = Run 'node-node-finish.ps1' $finishState
Check 'missing PSA secrets -> warning names them' ((@($o.warnings) -join ' ') -match 'Autotask-ApiIntegrationCode') (@($o.warnings) -join ' ')
$k = $mockSecrets['kaseyabms'].Clone(); $k.Remove('KaseyaBMS-NoteTypeId'); $global:Secrets = @{ 'PSA-Type' = 'kaseyabms' } + $k
$o = Run 'node-node-finish.ps1' $finishState
Check 'kaseya without note type -> warning' ((@($o.warnings) -join ' ') -match 'KaseyaBMS-NoteTypeId') (@($o.warnings) -join ' ')
# Preview: nothing posted.
$s = RoundTrip $finishState; $s.confirm = $false; $s.status = 'pending_confirmation'
$global:Secrets = @{ 'PSA-Type' = 'autotask' } + $mockSecrets['autotask']
$o = Run 'node-node-finish.ps1' $s
Check 'direct preview posts nothing' ($global:Calls.Count -eq 0 -and $o.status -eq 'pending_confirmation') (Show)

# --- Direct workflow: no ticket given, so one is created through the shared PSA library ---
$psaState = [ordered]@{ status = 'ok'; ticketId = ''; upn = 'sam.starter@contoso.com'; managerMail = ''; fields = [ordered]@{ displayName = 'Sam Starter'; psa = ''; companyPsaId = ''; companyName = '' }; actions = @(); warnings = @(); followUp = @() }
function New-PsaState { param([hashtable]$Fields = @{}) $s = RoundTrip $psaState; foreach ($k in $Fields.Keys) { $s.fields.$k = $Fields[$k] }; return $s }
# No company to match: a follow-up, and no ticket is created.
$global:Secrets = @{ 'PSA-Type' = 'autotask' } + $mockSecrets['autotask']
$o = Run 'node-node-psa.ps1' $psaState
Check 'no ticket, no company -> follow-up, nothing created' (-not @($global:Calls | Where-Object { $_.Method -eq 'POST' }).Count -and (@($o.followUp) -join ' ') -match 'Autotask company could not be matched' -and -not $o.ticketId) "$(Show) / $(@($o.followUp) -join ' ')"
# ConnectWise: a numeric company id and the CW-ServiceBoard board.
$global:Secrets = @{ 'PSA-Type' = 'connectwise'; 'CW-ServiceBoard' = 'Service Desk' } + $mockSecrets['connectwise']
$o = Run 'node-node-psa.ps1' (New-PsaState @{ companyPsaId = '42' })
$post = @($global:Calls | Where-Object { $_.Method -eq 'POST' -and $_.Uri -like '*/service/tickets' })
$pb = $(if ($post.Count) { $post[0].Body | ConvertFrom-Json } else { $null })
Check 'cw: no ticket -> created on CW-ServiceBoard for the company' ($post.Count -eq 1 -and $pb.board.name -eq 'Service Desk' -and $pb.company.id -eq 42 -and $pb.summary -eq 'New user onboarding: Sam Starter' -and $o.ticketId -eq '5001') "$(Show) / $($post | ForEach-Object { $_.Body })"
Check 'cw: the action names the ticket and board' ((@($o.actions) -join ' ') -match 'Created ConnectWise ticket 5001 on Service Desk') (@($o.actions) -join ' | ')
# PSA-ServiceQueue wins over CW-ServiceBoard; a ConnectWise identifier is looked up.
$global:Secrets = @{ 'PSA-Type' = 'connectwise'; 'CW-ServiceBoard' = 'Service Desk'; 'PSA-ServiceQueue' = 'Onboarding' } + $mockSecrets['connectwise']
$o = Run 'node-node-psa.ps1' (New-PsaState @{ companyPsaId = 'Contoso' })
$post = @($global:Calls | Where-Object { $_.Method -eq 'POST' -and $_.Uri -like '*/service/tickets' })
$pb = $(if ($post.Count) { $post[0].Body | ConvertFrom-Json } else { $null })
Check 'cw: identifier looked up, PSA-ServiceQueue used' ($post.Count -eq 1 -and $pb.board.name -eq 'Onboarding' -and $pb.company.id -eq 42 -and @($global:Calls | Where-Object { [uri]::UnescapeDataString($_.Uri) -like '*identifier="Contoso"*' }).Count -eq 1) (Show)
# Zendesk: created too (other PSAs used to be left for a technician), with no queue set.
$global:Secrets = @{ 'PSA-Type' = 'zendesk' } + $mockSecrets['zendesk']
$o = Run 'node-node-psa.ps1' (New-PsaState @{ companyPsaId = '77' })
$post = @($global:Calls | Where-Object { $_.Method -eq 'POST' -and $_.Uri -like '*/api/v2/tickets' })
$pb = $(if ($post.Count) { $post[0].Body | ConvertFrom-Json } else { $null })
Check 'zendesk: no ticket -> created for the organization' ($post.Count -eq 1 -and $pb.ticket.organization_id -eq 77 -and $o.ticketId -eq '7001' -and (@($o.actions) -join ' ') -match 'Created Zendesk ticket 7001$') "$(Show) / $(@($o.actions) -join ' | ') / $(@($o.followUp) -join ' ')"
# No PSA at all: a follow-up, no calls.
$global:Secrets = @{}
$o = Run 'node-node-psa.ps1' (New-PsaState @{ companyPsaId = '42' })
Check 'no PSA set up -> follow-up, no calls' ($global:Calls.Count -eq 0 -and (@($o.followUp) -join ' ') -match 'no PSA is set up') "$(Show) / $(@($o.followUp) -join ' ')"
# A ticket already given: nothing is created.
$s = New-PsaState @{ companyPsaId = '42' }; $s.ticketId = '12345'
$global:Secrets = @{ 'PSA-Type' = 'connectwise'; 'CW-ServiceBoard' = 'Service Desk' } + $mockSecrets['connectwise']
$o = Run 'node-node-psa.ps1' $s
Check 'ticket given -> nothing created' ($global:Calls.Count -eq 0 -and $o.ticketId -eq '12345') (Show)

# --- Direct workflow: the first sign-in password, set here and sent only to the ticket note and the approved email ---
$m365 = @{ 'M365-TenantId' = 'tid'; 'M365-ClientId' = 'cid'; 'M365-ClientSecret' = 'sec' }
$mailState = RoundTrip $psaState; $mailState.ticketId = '12345'; $mailState.managerMail = 'manager@contoso.com'
$mailState | Add-Member -NotePropertyName passwordTo -NotePropertyValue 'manager@contoso.com'
$mailState | Add-Member -NotePropertyName userId -NotePropertyValue 'u1'
$mailState.fields | Add-Member -NotePropertyName startDate -NotePropertyValue '2026-10-12'
function Mails { return @($global:Calls | Where-Object { $_.Uri -like '*/sendMail' }) }
function Patches { return @($global:Calls | Where-Object { $_.Method -eq 'Patch' -and $_.Uri -like '*/v1.0/users/u1' } | ForEach-Object { ($_.Body | ConvertFrom-Json).passwordProfile.password }) }
function Leak { param($o, [string]$Pw) return ($Pw -and ($o | ConvertTo-Json -Depth 20).Contains($Pw)) }
function CwNotes { return @($global:Calls | Where-Object { $_.Method -eq 'POST' -and $_.Uri -like '*/service/tickets/12345/notes' }) }
$global:NoteFails = $false
$global:Secrets = @{ 'Onboarding-NotifySender' = 'it@msp.example' } + $m365
$o = Run 'node-node-psa.ps1' $mailState
$m = Mails; $pw = @(Patches)[0]
Check 'mail: password set once, forced change' (@(Patches).Count -eq 1 -and $pw.Length -eq 16 -and $global:Calls.Where({ $_.Method -eq 'Patch' })[0].Body -match '"forceChangePasswordNextSignIn":\s*true') (Show)
Check 'mail: manager is the recipient -> one email with the password' ($m.Count -eq 1 -and $m[0].Uri -like '*/users/it%40msp.example/sendMail' -and $m[0].Body.Contains($pw) -and $m[0].Body -match 'manager@contoso.com' -and $o.passwordEmailedTo -eq 'manager@contoso.com') "$(Show) / $(@($o.followUp) -join ' ')"
Check 'mail: password in no output field' (-not (Leak $o $pw) -and $null -eq $o.PSObject.Properties['tempPassword']) ($o | ConvertTo-Json -Compress -Depth 5)
$s = RoundTrip $mailState; $s.passwordTo = 'office.admin@contoso.com'
$o = Run 'node-node-psa.ps1' $s
$m = Mails; $pw = @(Patches)[0]
$toAdmin = @($m | Where-Object { $_.Body -match 'office.admin@contoso.com' -and $_.Body.Contains($pw) })
$toMgr = @($m | Where-Object { ($_.Body | ConvertFrom-Json).message.toRecipients[0].emailAddress.address -eq 'manager@contoso.com' })
Check 'mail: other recipient gets the password, manager gets no password' ($m.Count -eq 2 -and $toAdmin.Count -eq 1 -and $toMgr.Count -eq 1 -and -not $toMgr[0].Body.Contains($pw) -and $toMgr[0].Body -match 'emailed to office.admin@contoso.com') (@($m | ForEach-Object { $_.Body }) -join ' || ')
# Ticket note on ConnectWise, no sender: the password is in its own internal note, nowhere else.
$global:Secrets = @{ 'PSA-Type' = 'connectwise' } + $mockSecrets['connectwise'] + $m365
$o = Run 'node-node-psa.ps1' $mailState
$pw = @(Patches)[0]; $n = CwNotes
Check 'note: password posted in one internal note, not replaced' ($n.Count -eq 1 -and $n[0].Body.Contains($pw) -and $n[0].Body.Contains('"internalAnalysisFlag":true') -and @(Patches).Count -eq 1 -and $o.passwordInNote -eq $true) "$(Show) / $(@($o.warnings) -join ' ')"
Check 'note: marker holds no password' ($n.Count -eq 1 -and $n[0].Body -match '\[new-user-onboarding-pw-[0-9a-f]{12}\]') ($n | ForEach-Object { $_.Body })
Check 'note: no sender -> follow-up points to the note, no leak' (@(Mails).Count -eq 0 -and (@($o.followUp) -join ' ') -match 'Onboarding-NotifySender' -and (@($o.followUp) -join ' ') -match 'in the internal note on the ticket' -and -not (Leak $o $pw)) "$(@($o.followUp) -join ' ')"
# Note refused and no sender: nobody has the password, so it is replaced and the run says so.
$global:NoteFails = $true
$o = Run 'node-node-psa.ps1' $mailState
$p = @(Patches)
Check 'note refused, no email -> replaced with a second, unseen password' ($p.Count -eq 2 -and $p[0] -ne $p[1] -and $o.passwordInNote -eq $false -and (@($o.followUp) -join ' ') -match "couldn't be posted to the ticket or emailed, so it was replaced") "$(Show) / $(@($o.followUp) -join ' ')"
Check 'note refused -> neither password leaks, echoed text scrubbed' (-not (Leak $o $p[0]) -and -not (Leak $o $p[1]) -and (@($o.warnings) -join ' ').Contains('[removed]')) (@($o.warnings) -join ' ')
# Note refused but emailed: delivered, so it stays.
$global:Secrets = @{ 'PSA-Type' = 'connectwise'; 'Onboarding-NotifySender' = 'it@msp.example' } + $mockSecrets['connectwise'] + $m365
$o = Run 'node-node-psa.ps1' $mailState
Check 'note refused, emailed -> kept, warning only' (@(Patches).Count -eq 1 -and $o.passwordEmailedTo -eq 'manager@contoso.com' -and (@($o.warnings) -join ' ') -match "wasn't posted to the ticket") "$(Show) / $(@($o.warnings) -join ' ')"
$global:NoteFails = $false
# No PSA and no sender: replaced.
$global:Secrets = $m365.Clone()
$o = Run 'node-node-psa.ps1' $mailState
Check 'no PSA, no sender -> no email, replaced' (@(Mails).Count -eq 0 -and @(Patches).Count -eq 2 -and (@($o.followUp) -join ' ') -match 'Onboarding-NotifySender' -and -not $o.passwordEmailedTo) "$(Show) / $(@($o.followUp) -join ' ')"
$global:Secrets = @{ 'Onboarding-NotifySender' = 'fail@msp.example' } + $m365
$o = Run 'node-node-psa.ps1' $mailState
$p = @(Patches)
Check 'mail: send refused -> follow-up, not marked emailed, replaced, no leak' ((@($o.followUp) -join ' ') -match "Couldn't email the temporary password" -and -not $o.passwordEmailedTo -and $p.Count -eq 2 -and -not (Leak $o $p[0]) -and (@($o.followUp) -join ' ').Contains('[removed]')) (@($o.followUp) -join ' ')
# No account created: no password is set or sent.
$s = RoundTrip $mailState; $s.userId = ''
$global:Secrets = @{ 'Onboarding-NotifySender' = 'it@msp.example' } + $m365
$o = Run 'node-node-psa.ps1' $s
Check 'no account -> no password set or emailed' (@(Patches).Count -eq 0 -and @(Mails | Where-Object { $_.Body -match 'Temporary password' }).Count -eq 0) (Show)
# The finish note says where the password went and never holds it.
$s = RoundTrip $finishState; $s | Add-Member -NotePropertyName passwordEmailedTo -NotePropertyValue 'manager@contoso.com'; $s | Add-Member -NotePropertyName passwordInNote -NotePropertyValue $true
$global:Secrets = @{}
$o = Run 'node-node-finish.ps1' $s
Check 'finish: note says where the password went' ($o.internal_note -match 'Temporary password: in its own internal note on this ticket; emailed to manager@contoso.com \(not kept in the run output' -and $o.public_note -match 'emailed to manager@contoso.com') "$($o.internal_note) / $($o.public_note)"
$o = Run 'node-node-finish.ps1' $finishState
Check 'finish: not delivered -> no password line' ($o.internal_note -notmatch 'Temporary password') $o.internal_note

# --- Agent workflow: Note the ticket ---
$verify = '{"starters":[{"name":"Sam Starter","startDate":"2026-10-12","ready":false,"done":["Account sam.starter@contoso.com exists"],"awaitingHuman":["Quote: Laptop - new starter, no spare device"],"skipped":[]}],"summary":"Sam Starter is not ready yet: the laptop is waiting on a quote."}'
$access = [ordered]@{ starters = @(); summary = 'Access planned.'; needsApproval = @([ordered]@{ starter = 'Sam Starter'; item = 'Finance Share'; heldBy = 'alex@contoso.com'; whyFlagged = 'matches the sensitive pattern finance' }) }
$req = [ordered]@{ ticketId = '12345'; confirm = $true; psa = 'autotask'; starter = 'Sam Starter' }
$global:Secrets = $mockSecrets['autotask'].Clone()
$o = Run 'agentwf-note.ps1' ([ordered]@{ request = $req; access = $access; verify = $verify })
$b = (Last).Body | ConvertFrom-Json
Check 'agent note: posted to Autotask' ($o.status -eq 'posted' -and (Last).Uri -eq $expect['autotask'][1]) "$($o.status) $(Show) $(@($o.warnings) -join ' ')"
Check 'agent note: has summary, quote and approval' ($b.description -match 'not ready yet' -and $b.description -match 'Quote: Laptop' -and $b.description -match 'Finance Share \(held by alex@contoso.com') $b.description
$o = Run 'agentwf-note.ps1' ([ordered]@{ request = $req; access = $access; verify = [ordered]@{ output = ($verify | ConvertFrom-Json) } })
Check 'agent note: unwraps output' ($o.internal_note -match 'Quote: Laptop') $o.internal_note
$r2 = RoundTrip $req; $r2.confirm = $false
$o = Run 'agentwf-note.ps1' ([ordered]@{ request = $r2; access = $access; verify = $verify })
Check 'agent note: preview posts nothing' ($global:Calls.Count -eq 0 -and $o.status -eq 'preview' -and $o.internal_note -match 'Quote: Laptop') "$($o.status) $(Show)"
$o = Run 'agentwf-note.ps1' ([ordered]@{ request = $req; access = $null; verify = $null })
Check 'agent note: empty verify still notes' ($o.status -eq 'posted' -and $o.internal_note -match 'returned nothing') "$($o.status) $($o.internal_note)"
foreach ($psa in @('connectwise', 'halopsa', 'kaseyabms', 'syncro', 'zendesk')) {
    $r3 = RoundTrip $req; $r3.psa = $psa; $global:Secrets = $mockSecrets[$psa].Clone()
    $o = Run 'agentwf-note.ps1' ([ordered]@{ request = $r3; access = $access; verify = $verify })
    Check "agent note: $psa" ($o.status -eq 'posted' -and (Last).Uri -eq $expect[$psa][1]) "$($o.status) $(Show) $(@($o.warnings) -join ' ')"
}

if ($fail) { Write-Host "$fail failed"; exit 1 } else { Write-Host 'all passed' }
