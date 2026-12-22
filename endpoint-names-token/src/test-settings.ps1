# Strict-mode harness for settings.ps1. Run: pwsh -File endpoint-names-token/src/test-settings.ps1
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$script = Get-Content -Raw (Join-Path $PSScriptRoot 'settings.ps1')
$state = @{ pass = 0; fail = 0 }

function Invoke-Step {
    param($Input1)
    $global:EntIn = $Input1
    $global:EntOut = $null
    function global:Get-NodeInput { return $global:EntIn }
    function global:Set-NodeOutput { param($o) $global:EntOut = $o }
    & ([scriptblock]::Create($script))
    return $global:EntOut
}

function Check {
    param([string]$Name, [bool]$Ok)
    if ($Ok) { $state.pass += 1; Write-Host "PASS $Name" } else { $state.fail += 1; Write-Host "FAIL $Name" }
}

# The only values that approve a write.
foreach ($j in @('true', '"true"', '"True"', '1', '"1"', '"yes"', '"Yes"')) {
    $text = "{`"approvedToWrite`": $j}"
    Check "$j approves (object)" ((Invoke-Step ($text | ConvertFrom-Json)).approvedToWrite -ceq 'yes')
    Check "$j approves (JSON text)" ((Invoke-Step $text).approvedToWrite -ceq 'yes')
    Check "$j approves (trigger)" ((Invoke-Step ("{`"trigger`": $text}" | ConvertFrom-Json)).approvedToWrite -ceq 'yes')
}

# Everything else must not.
foreach ($j in @('null', 'false', '"false"', '0', '"0"', '2', '-1', '1.0', '1.5', '""', '" "', '"no"', '"TRUE"', '"YES"', '"y"', '"on"',
        '" true"', '"true "', '"yes please"', '"not yes"', '"approved"', '[]', '[true]', '["yes"]', '{}', '{"value": true}')) {
    $text = "{`"approvedToWrite`": $j}"
    Check "$j does not approve (object)" ((Invoke-Step ($text | ConvertFrom-Json)).approvedToWrite -ceq 'no')
    Check "$j does not approve (JSON text)" ((Invoke-Step $text).approvedToWrite -ceq 'no')
    Check "$j does not approve (trigger)" ((Invoke-Step ("{`"trigger`": $text}" | ConvertFrom-Json)).approvedToWrite -ceq 'no')
}

$o = Invoke-Step $null
Check 'no input does not approve' ($o.approvedToWrite -ceq 'no' -and $o.tokenName -eq '' -and $o.status -eq 'success')
Check 'empty object does not approve' ((Invoke-Step ([pscustomobject]@{})).approvedToWrite -ceq 'no')
foreach ($s in @('yes', 'true', '1', '')) { Check "bare text '$s' does not approve" ((Invoke-Step $s).approvedToWrite -ceq 'no') }
Check 'bare true does not approve' ((Invoke-Step $true).approvedToWrite -ceq 'no')
Check 'a differently named field does not approve' ((Invoke-Step ([pscustomobject]@{ ApprovedToWrite = $true; approved = $true })).approvedToWrite -ceq 'no')
Check 'disagreeing answers do not approve' ((Invoke-Step @{ approvedToWrite = $false; trigger = @{ approvedToWrite = $true } }).approvedToWrite -ceq 'no')
Check 'the trigger answer wins over an outer yes' ((Invoke-Step @{ approvedToWrite = $true; trigger = @{ tokenName = 'x' } }).approvedToWrite -ceq 'no')

$global:EntOut = $null; $threw = $false
try { $null = Invoke-Step '{"approvedToWrite": true' } catch { $threw = $true }
Check 'broken JSON stops the run with no output' ($threw -and $null -eq $global:EntOut)

Check 'tokenName is read and trimmed' ((Invoke-Step ([pscustomobject]@{ tokenName = ' endpoints ' })).tokenName -ceq 'endpoints')
Check 'tokenName is read from a hashtable trigger' ((Invoke-Step @{ trigger = @{ tokenName = 'endpoints' } }).tokenName -ceq 'endpoints')
Check 'tokenName is read from JSON text' ((Invoke-Step '{"tokenName": "endpoints"}').tokenName -ceq 'endpoints')

Write-Host "$($state.pass) passed, $($state.fail) failed"
if ($state.fail -gt 0) { exit 1 }
