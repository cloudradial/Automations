# === NODE: Create the company ===
# Creates the company (then reads it back by name for its id), its default domain and its group membership.
# A failed company create stops every later step, so nothing is attached to the wrong company.
$st = Read-State
Invoke-Creates $st @('company') {
    param($r)
    $body = [ordered]@{}; foreach ($p in $r.data.PSObject.Properties) { if ($null -ne $p.Value -and [string]$p.Value -ne '') { $body[$p.Name] = $p.Value } }
    $null = Send-Post '/v2/company' $body
    $row = @(Get-Rows '/v2/odata/company' "name eq $(Get-Q $st.companyName)" 'companyId,name')
    if ($row.Count -ne 1) { throw "The company was sent, but reading it back by name found $($row.Count) companies." }
    $st.companyId = [int]$row[0].companyId
    "Company $($st.companyId)."
}
$co = @($st.records | Where-Object { $_.kind -eq 'company' })
if ($co.Count -and $co[0].action -eq 'failed') { $st.blocked = $true; $st.blockMessage = "The company wasn't created: $($co[0].note)" }
Invoke-Creates $st @('domain') { param($r) $null = Send-Post '/v2/domain' ([ordered]@{ companyId = $st.companyId; name = $r.name; isDefault = $true }); 'Default domain.' }
Invoke-Creates $st @('group') { param($r) $null = Send-Post '/v2/companygroupcompany' ([ordered]@{ companyGroupId = $st.groupId; companyId = $st.companyId }); "Added to the group." }
$msg = if ($st.blocked) { "Stopped: $($st.blockMessage)" } elseif (-not $st.confirm) { 'Preview: the company step made no changes.' } elseif ($st.existing) { "Using company $($st.companyId)." } else { "Company $($st.companyId) is ready." }
Write-State $st $msg
