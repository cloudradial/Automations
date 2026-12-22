# CloudRadial Endpoint Tokens: run settings (first step, left unbound).
# Run input (all optional): {"tokenName": "endpoint_list", "approvedToWrite": true}
# approvedToWrite comes out as 'yes' only for true, "true", "True", 1, "1", "yes" or "Yes".
# Anything else, or nothing, comes out as 'no' and the run ends without writing.
$ErrorActionPreference = 'Stop'

function Find-EntProp {
    # Returns the property itself, so a one-item list is never unwrapped into its value.
    param($Obj, [string]$Name)
    if ($null -eq $Obj) { return $null }
    if ($Obj -is [System.Collections.IDictionary]) {
        foreach ($k in $Obj.Keys) { if ("$k" -ceq $Name) { return @{ Value = $Obj[$k] } } }
        return $null
    }
    foreach ($p in $Obj.PSObject.Properties) { if ($p.Name -ceq $Name) { return @{ Value = $p.Value } } }
    return $null
}

function Test-EntApproved {
    param($Obj)
    $p = Find-EntProp $Obj 'approvedToWrite'
    if ($null -eq $p) { return $false }
    $v = $p.Value
    if ($v -is [bool]) { return $v }
    if ($v -is [int] -or $v -is [long]) { return ($v -eq 1) }
    if ($v -is [string]) { return ($v -cin @('true', 'True', '1', 'yes', 'Yes')) }
    return $false
}

$in = Get-NodeInput
$outer = $in
$t = Find-EntProp $in 'trigger'
$wrapped = $null -ne $t -and $null -ne $t.Value
if ($wrapped) { $in = $t.Value }
if ($in -is [string]) {
    $s = $in.Trim()
    if ($s.StartsWith('{')) { $in = $s | ConvertFrom-Json } else { $in = $null }
}

$approved = Test-EntApproved $in
# Two answers that disagree are unclear, so they never write.
if ($wrapped -and $null -ne (Find-EntProp $outer 'approvedToWrite') -and -not (Test-EntApproved $outer)) { $approved = $false }

$name = Find-EntProp $in 'tokenName'
$tokenName = if ($null -ne $name) { "$($name.Value)".Trim() } else { '' }

Set-NodeOutput ([ordered]@{
    status          = 'success'
    message         = if ($approved) { 'Write approval is on: company tokens will be written.' } else { 'Write approval is off: nothing will be written.' }
    tokenName       = $tokenName
    approvedToWrite = if ($approved) { 'yes' } else { 'no' }
})
