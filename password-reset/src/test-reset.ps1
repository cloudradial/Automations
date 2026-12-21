# Strict-mode harness for Password Reset's Reset Password step: the temporary password is posted to the ticket in one
# internal note by the step itself and never appears in the step's output (run output is kept in the AutomationAI
# tenant). Covers the ticket check before any reset, and the replacement reset when the note can't be posted.
# Runs the step exactly as it is in password-reset.yml, with the runner Key Vault and Invoke-RestMethod mocked
# (_shared/tests/mock.ps1). Placeholder data only (Contoso, Example MSP, example.com).
# Usage: pwsh -NoProfile -File password-reset/src/test-reset.ps1   (needs node and js-yaml)
. (Join-Path $PSScriptRoot '..\..\_shared\tests\mock.ps1')

$node = (Get-Command node -ErrorAction Stop).Source
& $node (Join-Path $PSScriptRoot '..\..\_shared\inject.js') (Join-Path $PSScriptRoot '..') --check
if ($LASTEXITCODE -ne 0) { Write-Host 'FAIL the shared PSA block is out of date: run node _shared/inject.js password-reset' -ForegroundColor Red; exit 1 }
$yml = Join-Path $PSScriptRoot '..\password-reset.yml'
$js = "const y=(()=>{try{return require('js-yaml')}catch{return require(process.env.JS_YAML_PATH)}})();const d=y.load(require('fs').readFileSync(process.argv[1],'utf8'));process.stdout.write(d.definition.activities.find(a=>a.id==='node-4').properties.script)"
$TStep = (& $node -e $js $yml) -join "`n"

$global:NodeIn = $null; $global:NodeOut = $null
function Get-NodeInput { return $global:NodeIn }
function Set-NodeOutput { param($o) $global:NodeOut = $o }
function Invoke-Reset {
    param($State)
    $global:NodeIn = ($State | ConvertTo-Json -Depth 8 | ConvertFrom-Json); $global:NodeOut = $null; $err = ''
    try { & ([scriptblock]::Create("Set-StrictMode -Version Latest`n" + $TStep)) } catch { $err = [string]$_.Exception.Message }
    $json = ''; $o = $null; if ($null -ne $global:NodeOut) { $json = ($global:NodeOut | ConvertTo-Json -Depth 8); $o = $json | ConvertFrom-Json }
    return @{ out = $o; json = $json; error = $err }
}

$TSecretCW = @{ 'PSA-Type' = 'connectwise'; 'CW-ApiUrl' = 'https://api-na.example.com/v4_6_release/apis/3.0'; 'CW-CompanyID' = 'examplemsp'; 'CW-PublicKey' = 'SECRET-cw-pub'; 'CW-PrivateKey' = 'SECRET-cw-priv'; 'CW-ClientId' = 'SECRET-cw-cid'
    'M365-ClientId' = 'SECRET-m365-id'; 'M365-ClientSecret' = 'SECRET-m365-sec' }
$TCW = 'https://api-na.example.com/v4_6_release/apis/3.0'; $TG = 'https://graph.microsoft.com/v1.0'
$TN = @{ notes = (New-Object System.Collections.ArrayList); fail = 0; down = $false; mailFail = $false }
$THandler = {
    param($c, $n)
    $k = "$($c.Method) $($c.Uri)"
    switch -Wildcard -CaseSensitive ($k) {
        'POST https://login.microsoftonline.com/*' { return [pscustomobject]@{ access_token = 'SECRET-graph-token' } }
        "PATCH $TG/users/u-1" { return [pscustomobject]@{} }
        "POST $TG/users/u-1/revokeSignInSessions" { return [pscustomobject]@{ value = $true } }
        "GET $TCW/service/tickets/1001/notes*" { return , @($TN.notes | ForEach-Object -Begin { $i = 0 } -Process { $i++; [pscustomobject]@{ id = $i; text = $_; internalAnalysisFlag = $true; detailDescriptionFlag = $false; resolutionFlag = $false } }) }
        "POST $TCW/service/tickets/1001/notes" { $b = Read-Body $c; if ($TN.fail) { New-HttpError $TN.fail ('{"message":"Note refused: ' + $b.text + '"}') }; $null = $TN.notes.Add([string]$b.text); return [pscustomobject]@{ id = 9001 } }
        "GET $TG/users/u-1/manager*" { return [pscustomobject]@{ mail = 'alex.boss@contoso.com'; userPrincipalName = 'alex.boss@contoso.com' } }
        "POST $TG/users/it%40msp.example/sendMail" { if ($TN.mailFail) { New-HttpError 403 ('{"message":"Mail refused: ' + $c.Body + '"}') }; return $null }
        "GET $TCW/service/tickets/1001*" { if ($TN.down) { New-HttpError 503 '{"message":"Service unavailable"}' }; return [pscustomobject]@{ id = 1001; company = [pscustomobject]@{ id = 250 } } }
    }
    throw "Unexpected call in test: $k"
}
function Reset-T { param($Secrets = $TSecretCW) $TN.notes.Clear(); $TN.fail = 0; $TN.down = $false; $TN.mailFail = $false; Reset-Mock $Secrets $THandler }
function New-TState { param([string]$Ticket = '1001')
    return [ordered]@{ status = 'ok'; ticket_id = $Ticket; ticketId = $Ticket; upn = 'megan.bowen@contoso.com'; resolvedUpn = 'megan.bowen@contoso.com'; submittedByUpn = 'megan.bowen@contoso.com'
        userId = 'u-1'; graphTenantId = '00000000-0000-0000-0000-000000000001'; revokeSessions = $true; postNotes = $true; actions = @('Ownership verified'); warnings = @() }
}
function Get-TPasswords { return @(Get-Calls 'PATCH' "$TG/users/u-1" | ForEach-Object { [string](Read-Body $_).passwordProfile.password }) }

# ---- 1. success: the password is in one internal note on the ticket and nowhere in the output ----
Reset-T
$r = Invoke-Reset (New-TState)
$pw = @(Get-TPasswords)
Check 'success: one reset, password delivered, no error' ($pw.Count -eq 1 -and $r.out.passwordResetDone -eq $true -and $r.out.passwordDelivered -eq $true -and -not $r.error) "$($r.error) $(Show-Calls)"
Check 'success: one internal note holds the password' ($TN.notes.Count -eq 1 -and $TN.notes[0] -like "*$($pw[0])*" -and (Read-Body @(Get-Calls 'POST' "$TCW/service/tickets/1001/notes")[0]).internalAnalysisFlag -eq $true) (($TN.notes) -join ' | ')
Check 'success: the password is in no output field' ($pw[0] -and $r.json -notlike "*$($pw[0])*" -and $null -eq $r.out.PSObject.Properties['tempPassword']) $r.json
Check 'success: the ticket is checked before the reset' ([array]::IndexOf(@($Mock.Calls | ForEach-Object { "$($_.Method) $($_.Uri)" }), "GET $TCW/service/tickets/1001") -lt [array]::IndexOf(@($Mock.Calls | ForEach-Object { "$($_.Method) $($_.Uri)" }), "PATCH $TG/users/u-1")) (Show-Calls)

# ---- 2. no PSA, no ticket, or the ticket can't be reached: nothing is reset ----
$noPsa = @{} + $TSecretCW; $noPsa.Remove('PSA-Type'); $noPsa.Remove('CW-ApiUrl')
Reset-T $noPsa
$r = Invoke-Reset (New-TState)
Check 'no PSA: no reset, status error, says why' (@(Get-TPasswords).Count -eq 0 -and $r.out.status -eq 'error' -and $r.out.passwordResetDone -eq $false -and $r.out.internal_note -like '*NOT reset*no PSA is set up*') "$($r.out.internal_note) $(Show-Calls)"
Reset-T
$r = Invoke-Reset (New-TState -Ticket '')
Check 'no ticket: no reset' (@(Get-TPasswords).Count -eq 0 -and $r.out.status -eq 'error' -and $r.out.internal_note -like '*no ticket number*') "$($r.out.internal_note)"
Reset-T; $TN.down = $true
$r = Invoke-Reset (New-TState)
Check 'ticket unreachable: no reset' (@(Get-TPasswords).Count -eq 0 -and $r.out.status -eq 'error' -and $r.out.category -eq 'psa-error') "$($r.out.internal_note) $(Show-Calls)"

# ---- 3. the note is refused after the reset: replaced with an unseen password, nothing leaks ----
Reset-T; $TN.fail = 403
$r = Invoke-Reset (New-TState)
$pw = @(Get-TPasswords)
$leak = $false; foreach ($x in $pw) { if ($x -and $r.json -like "*$x*") { $leak = $true } }
Check 'note refused: reset twice with different passwords' ($pw.Count -eq 2 -and $pw[0] -ne $pw[1]) (Show-Calls)
Check 'note refused: not delivered, warning says reset by hand' ($r.out.passwordDelivered -eq $false -and $r.out.passwordResetDone -eq $true -and (@($r.out.warnings) -join ' ') -like '*replaced with a password no one has seen*') "$(@($r.out.warnings) -join ' ')"
Check 'note refused: neither password in the output, even though the PSA echoed the note' (-not $leak -and (@($r.out.warnings) -join ' ').Contains('[removed]')) $r.json

# ---- 3b. the note is refused but the user's manager can be emailed: delivered by email, not replaced ----
$withMail = @{} + $TSecretCW; $withMail['PasswordReset-NotifySender'] = 'it@msp.example'
Reset-T $withMail; $TN.fail = 403
$r = Invoke-Reset (New-TState)
$pw = @(Get-TPasswords); $mails = @(Get-Calls 'POST' "$TG/users/it%40msp.example/sendMail")
Check 'note refused, manager emailed: one reset, delivered' ($pw.Count -eq 1 -and $r.out.passwordDelivered -eq $true -and $r.out.passwordEmailedTo -eq 'alex.boss@contoso.com') "$(Show-Calls) $(@($r.out.warnings) -join ' ')"
Check 'note refused, manager emailed: password only in that email' ($mails.Count -eq 1 -and ([string]$mails[0].Body).Contains($pw[0]) -and (Read-Body $mails[0]).message.toRecipients[0].emailAddress.address -eq 'alex.boss@contoso.com' -and -not $r.json.Contains($pw[0])) $r.json
Reset-T $withMail; $TN.fail = 403; $TN.mailFail = $true
$r = Invoke-Reset (New-TState)
$pw = @(Get-TPasswords)
$leak = $false; foreach ($x in $pw) { if ($x -and $r.json.Contains($x)) { $leak = $true } }
Check 'note and manager email refused: replaced, not delivered, no leak' ($pw.Count -eq 2 -and $r.out.passwordDelivered -eq $false -and -not $leak -and $r.json.Contains('[removed]')) "$(Show-Calls) $(@($r.out.warnings) -join ' ')"

# ---- 4. a terminal state from an earlier step passes through untouched ----
Reset-T
$s = New-TState; $s.status = 'rejected'; $s['internal_note'] = 'Password reset DENIED'
$r = Invoke-Reset $s
Check 'rejected: passed through, no calls' ($r.out.status -eq 'rejected' -and $Mock.Calls.Count -eq 0) (Show-Calls)

Complete-Test
