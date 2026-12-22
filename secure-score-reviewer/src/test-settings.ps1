# Strict-mode harness for settings.ps1. Run: pwsh -File secure-score-reviewer/src/test-settings.ps1
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$script = Get-Content -Raw (Join-Path $PSScriptRoot 'settings.ps1')
$state = @{ pass = 0; fail = 0 }

function Invoke-Step {
    param($Input1)
    $global:SsrIn = $Input1
    $global:SsrOut = $null
    function global:Get-NodeInput { return $global:SsrIn }
    function global:Set-NodeOutput { param($o) $global:SsrOut = $o }
    $threw = $false
    try { & ([scriptblock]::Create($script)) } catch { $threw = $true }
    return @{ out = $global:SsrOut; threw = $threw }
}

function Check {
    param([string]$Name, [bool]$Ok)
    if ($Ok) { $state.pass += 1; Write-Host "PASS $Name" } else { $state.fail += 1; Write-Host "FAIL $Name" }
}

$good = [ordered]@{
    'object input'           = [pscustomobject]@{ companyId = 12 }
    'hashtable input'        = @{ companyId = 12 }
    'number as text'         = [pscustomobject]@{ companyId = '12' }
    'JSON text'              = '{"companyId": 12}'
    'trigger envelope'       = @{ trigger = @{ companyId = 12 } }
    'trigger with JSON text' = [pscustomobject]@{ trigger = '{"companyId": 12}' }
}
foreach ($k in $good.Keys) {
    $r = Invoke-Step $good[$k]
    Check "$k is read" (-not $r.threw -and $r.out.status -eq 'success' -and $r.out.companyId -is [int] -and $r.out.companyId -eq 12)
}

$bad = [ordered]@{
    'no input'         = $null
    'plain text'       = 'run it'
    'missing id'       = [pscustomobject]@{ goal = 'x' }
    'blank id'         = [pscustomobject]@{ companyId = '' }
    'zero'             = [pscustomobject]@{ companyId = 0 }
    'a name, not an id' = [pscustomobject]@{ companyId = 'Contoso' }
}
foreach ($k in $bad.Keys) {
    $r = Invoke-Step $bad[$k]
    Check "$k stops the run with a message" ($r.threw -and $r.out.status -eq 'error' -and $r.out.message -match 'companyId')
}

Write-Host "$($state.pass) passed, $($state.fail) failed"
if ($state.fail -gt 0) { exit 1 }
