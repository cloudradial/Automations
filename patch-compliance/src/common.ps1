# ---------- src/common.ps1: helpers shared by the Patch Compliance steps ----------
function Get-PcProp { param($o, [string]$n, $Default = $null) if ($null -eq $o) { return $Default }; if ($o -is [System.Collections.IDictionary]) { if ($o.Contains($n) -and $null -ne $o[$n]) { return $o[$n] }; return $Default }; $p = $o.PSObject.Properties[$n]; if ($p -and $null -ne $p.Value) { return $p.Value }; return $Default }
# A list property as an array with no nulls. Wrap the call in @(...).
function Get-PcList { param($o, [string]$n) return @(@(Get-PcProp $o $n) | Where-Object { $null -ne $_ }) }
function Get-PcPlural { param([int]$n, [string]$One, [string]$Many) if ($n -eq 1) { return "1 $One" }; return "$n $Many" }
function ConvertTo-PcBool {
    param($Value, [string]$Name)
    if ($Value -is [bool]) { return $Value }
    $s = ([string]$Value).Trim()
    if ($s -match '^(?i)(true|yes|y|1)$') { return $true }
    if ($s -match '^(?i)(false|no|n|0)$') { return $false }
    throw "$Name must be true or false, not '$Value'."
}
# The previous step's output (or the run input), parsed when it arrives as text.
function Read-PcInput {
    $v = Get-NodeInput
    if ($v -is [string]) { if ([string]::IsNullOrWhiteSpace($v)) { return $null }; try { $v = $v | ConvertFrom-Json } catch { throw "The run input isn't valid JSON. Leave it empty to use the settings." } }
    $t = Get-PcProp $v 'trigger'
    if ($t -is [string]) { if ([string]::IsNullOrWhiteSpace($t)) { return $null }; try { $t = $t | ConvertFrom-Json } catch { throw "The run input isn't valid JSON. Leave it empty to use the settings." } }
    if ($null -ne $t) { return $t }
    return $v
}
# Reports the problem in the step's output, then fails the step.
function Stop-PcRun { param([string]$Msg) Set-NodeOutput ([ordered]@{ status = 'error'; message = $Msg }); throw $Msg }
# ---------- end src/common.ps1 ----------
