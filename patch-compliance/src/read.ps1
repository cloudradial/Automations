# === Step 2: Read patch status ===
# Reads each matched client's devices from Datto RMM and puts every device in exactly one group. Only reads.
$ErrorActionPreference = 'Stop'

$in = Read-PcInput
if ([string](Get-PcProp $in 'status') -ne 'success' -or $null -eq (Get-PcProp $in 'settings')) { Stop-PcRun 'This step needs the output of the Match sites to clients step. Run the workflow from the start.' }
$clientsIn = @(Get-PcList $in 'clients')
$groups = @('compliant', 'pending', 'failing', 'noPolicy', 'noData', 'notPatchable')
$maxNames = 25   # how many device names a card lists in each group; the counts always cover every device

# Datto's patchStatus values, by group. A value that isn't listed counts as no data and is reported.
$statusGroup = @{ FullyPatched = 'compliant'; ApprovedPending = 'pending'; RebootRequired = 'pending'; InstallError = 'failing'; NoPolicy = 'noPolicy'; NoData = 'noData' }
$unknown = @{}
function Get-PcGroup {
    param($Device)
    $cls = [string](Get-DattoProp $Device 'deviceClass'); $cat = [string](Get-DattoPath $Device 'deviceType.category')
    if (($cls -and $cls -ine 'device') -or $cat -match '(?i)network|printer|esxi') { return 'notPatchable' }
    $ps = ([string](Get-DattoPath $Device 'patchManagement.patchStatus')).Trim()
    if (-not $ps) { return 'noData' }
    if ($statusGroup.ContainsKey($ps)) { return $statusGroup[$ps] }
    $unknown[$ps] = 1 + $(if ($unknown.ContainsKey($ps)) { $unknown[$ps] } else { 0 })
    return 'noData'
}
# Whole percent, rounded down, so 100 always means every device. $null when there is nothing to score.
function Get-PcScore { param($Counts) $n = $Counts.compliant + $Counts.pending + $Counts.failing + $Counts.noPolicy; if (-not $n) { return $null }; return [int][Math]::Floor(100 * $Counts.compliant / $n) }

if ($clientsIn.Count) { try { $null = Connect-Datto } catch { Stop-PcRun ([string]$_.Exception.Message) } }
$total = [ordered]@{}; foreach ($g in $groups) { $total[$g] = 0 }
$results = @(); $failed = @(); $warnings = @(); $seen = @{}
foreach ($c in $clientsIn) {
    $counts = [ordered]@{}; $names = [ordered]@{}; foreach ($g in $groups) { $counts[$g] = 0; $names[$g] = @() }
    $err = ''
    foreach ($s in @(Get-PcList $c 'sites')) {
        try { $devices = @(Get-DattoSiteDevices ([string](Get-PcProp $s 'uid'))) } catch { $err = "Couldn't read the Datto site $(Get-PcProp $s 'name'): $($_.Exception.Message)"; break }
        foreach ($d in $devices) {
            $uid = [string](Get-DattoProp $d 'uid')
            if ((Get-DattoProp $d 'deleted') -eq $true) { continue }
            if ($uid) { if ($seen.ContainsKey($uid)) { continue }; $seen[$uid] = $true }
            $g = Get-PcGroup $d
            $counts[$g]++
            $h = ([string](Get-DattoProp $d 'hostname')).Trim(); $names[$g] += $(if ($h) { $h } else { 'unnamed device' })
        }
    }
    # A score from part of a client's devices would be wrong, so that client's card is left as it is.
    if ($err) { $failed += [ordered]@{ client = [string](Get-PcProp $c 'client'); companyId = [int](Get-PcProp $c 'companyId'); reason = $err }; continue }
    foreach ($g in $groups) { $total[$g] += $counts[$g] }
    $lists = [ordered]@{}
    foreach ($g in @('pending', 'failing', 'noPolicy', 'noData')) { $lists[$g] = @($names[$g] | Sort-Object | Select-Object -First $maxNames) }
    $results += [ordered]@{
        companyId = [int](Get-PcProp $c 'companyId'); client = [string](Get-PcProp $c 'client')
        sites = @(Get-PcList $c 'sites' | ForEach-Object { [string](Get-PcProp $_ 'name') }); matchedBy = @(Get-PcList $c 'sites' | ForEach-Object { [string](Get-PcProp $_ 'matchedBy') } | Select-Object -Unique)
        score = (Get-PcScore $counts); needsAttention = $counts.pending + $counts.failing + $counts.noPolicy
        counts = $counts; devices = $lists
    }
}
if ($clientsIn.Count -and -not $results.Count) { Stop-PcRun "Couldn't read any client's devices. $($failed[0].reason)" }
foreach ($k in $unknown.Keys) { $warnings += "Datto RMM sent the patch status '$k' for $(Get-PcPlural $unknown[$k] 'device' 'devices'), which this workflow doesn't know. They are listed as sending no patch information." }

$assessed = 0; foreach ($g in $groups) { $assessed += $total[$g] }
Set-NodeOutput ([ordered]@{
        status = 'success'
        message = "Read $(Get-PcPlural $assessed 'device' 'devices') for $(Get-PcPlural $results.Count 'client' 'clients')."
        settings = Get-PcProp $in 'settings'
        clients = @($results)
        failedClients = @($failed)
        unmatchedSites = @(Get-PcList $in 'unmatchedSites')
        fleet = [ordered]@{ devicesAssessed = $assessed; score = (Get-PcScore $total); needsAttention = $total.pending + $total.failing + $total.noPolicy; counts = $total }
        warnings = @($warnings)
    })
