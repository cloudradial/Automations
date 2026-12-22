# Microsoft Secure Score Review: run settings (first step of the goal workflow, left unbound).
# Run input: {"companyId": 12}
# The agent's goal reads companyId from this step, because a goal bound to the Start step has failed live.
$ErrorActionPreference = 'Stop'

function Get-SsrProp {
    param($Obj, [string]$Name)
    if ($null -eq $Obj) { return $null }
    if ($Obj -is [System.Collections.IDictionary]) { if ($Obj.Contains($Name)) { return $Obj[$Name] }; return $null }
    $p = $Obj.PSObject.Properties[$Name]
    if ($p) { return $p.Value }
    return $null
}

$in = Get-NodeInput
$t = Get-SsrProp $in 'trigger'
if ($null -ne $t) { $in = $t }
if ($in -is [string]) {
    $s = $in.Trim()
    if ($s.StartsWith('{')) { $in = $s | ConvertFrom-Json } else { $in = $null }
}

$v = Get-SsrProp $in 'companyId'
$companyId = 0
if (-not [int]::TryParse("$v", [ref]$companyId) -or $companyId -lt 1) {
    $message = "Put the client's CloudRadial companyId in the Run input as a whole number, for example {`"companyId`": 12}."
    Set-NodeOutput ([ordered]@{ status = 'error'; message = $message })
    throw $message
}

Set-NodeOutput ([ordered]@{
    status    = 'success'
    message   = "Secure Score check-in for companyId $companyId."
    companyId = $companyId
})
