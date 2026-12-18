# === NODE: Check for duplicates ===
# Reads only. Stops the setup (blocked) when the company name or the domain is already taken, or when
# company_id names a company that isn't there. Marks each record 'create' or 'skipped' with the reason.
$plan = Get-NodeInput -Name 'planJson'; if ($plan -is [string]) { $plan = $plan | ConvertFrom-Json }
$confirm = [string](Get-NodeInput -Name 'confirm') -eq 'True'
$st = [ordered]@{ confirm = $confirm; companyName = [string]$plan.company.name; companyId = [int]$plan.existingCompanyId; existing = ([int]$plan.existingCompanyId -gt 0)
    blocked = $false; blockMessage = ''; groupId = 0; plan = $plan; records = (New-Object System.Collections.ArrayList) }
function Add-Rec { param($kind, $name, $action, $note, $data) $null = $st.records.Add([pscustomobject]@{ kind = $kind; name = $name; action = $action; note = $note; data = $data }) }
function Stop-All { param([string]$m) $st.blocked = $true; $st.blockMessage = $m }

if ($st.existing) {
    $row = @(Get-Rows '/v2/odata/company' "companyId eq $($st.companyId)" 'companyId,name')
    if (-not $row.Count) { Stop-All "No company has id $($st.companyId)." } else { $st.companyName = [string]$row[0].name }
} else {
    $row = @(Get-Rows '/v2/odata/company' "name eq $(Get-Q $st.companyName)" 'companyId,name')
    if ($row.Count) { Stop-All "A company named '$($st.companyName)' already exists (id $($row[0].companyId)). Nothing was created. To add to it, run again with company_id $($row[0].companyId)." }
    Add-Rec 'company' $st.companyName 'create' '' $plan.company
}
if ($plan.domain) {
    $d = @(Get-Rows '/v2/odata/domain' "name eq $(Get-Q $plan.domain)" 'companyDomainId,companyId,name')
    $other = @($d | Where-Object { [int]$_.companyId -ne $st.companyId })
    if ($other.Count) { Stop-All "The domain $($plan.domain) already belongs to company $($other[0].companyId). Nothing was created." }
    elseif ($d.Count) { Add-Rec 'domain' $plan.domain 'skipped' 'This company already has it.' $null }
    else { Add-Rec 'domain' $plan.domain 'create' '' $null }
}
if ($plan.companyGroup) {
    $g = @(Get-Rows '/v2/odata/companygroup' "group eq $(Get-Q $plan.companyGroup)" 'companyGroupId,group')
    if (-not $g.Count) { Add-Rec 'group' $plan.companyGroup 'skipped' "No company group is named '$($plan.companyGroup)'. Create it in the portal, then add the company to it." $null }
    else {
        $st.groupId = [int]$g[0].companyGroupId
        $in = if ($st.existing) { @(Get-Rows '/v2/odata/companygroupcompany' "companyGroupId eq $($st.groupId) and companyId eq $($st.companyId)" 'companyId').Count } else { 0 }
        if ($in) { Add-Rec 'group' $plan.companyGroup 'skipped' 'The company is already in this group.' $null } else { Add-Rec 'group' $plan.companyGroup 'create' '' $null }
    }
}
foreach ($u in @($plan.users)) {
    if ($null -eq $u) { continue }
    $n = "$($u.firstName) $($u.lastName) <$($u.email)>"
    $hit = @(Get-Rows '/v2/odata/user' "email eq $(Get-Q $u.email)" 'userId,companyId')
    if ($hit.Count) { Add-Rec 'user' $n 'skipped' "Already a portal user (company $($hit[0].companyId))." $null } else { Add-Rec 'user' $n 'create' '' $u }
}
foreach ($t in @($plan.tokens)) {
    if ($null -eq $t) { continue }
    $hit = if ($st.existing) { @(Get-Rows '/v2/odata/token' "companyId eq $($st.companyId) and name eq $(Get-Q $t.token)" 'name').Count } else { 0 }
    if ($hit) { Add-Rec 'token' "@$($t.token)" 'skipped' 'Already set on this company; its value was kept.' $null } else { Add-Rec 'token' "@$($t.token)" 'create' '' $t }
}
foreach ($f in @($plan.requestForms)) {
    if ($null -eq $f) { continue }
    $hit = if ($st.existing) { @(Get-Rows '/v2/odata/catalog' "companyId eq $($st.companyId) and subject eq $(Get-Q $f.subject)" 'companyCatalogId').Count } else { 0 }
    if ($hit) { Add-Rec 'form' $f.subject 'skipped' 'This company already has a request form with this subject.' $null } else { Add-Rec 'form' $f.subject 'create' '' $f }
}
foreach ($m in @($plan.menuTiles)) {
    if ($null -eq $m) { continue }
    $hit = if ($st.existing) { @(Get-Rows '/v2/odata/menu' "companyId eq $($st.companyId) and name eq $(Get-Q $m.name)" 'companyMenuId').Count } else { 0 }
    if ($hit) { Add-Rec 'menu' $m.name 'skipped' 'This company already has a menu tile with this name.' $null } else { Add-Rec 'menu' $m.name 'create' '' $m }
}
$todo = @($st.records | Where-Object { $_.action -eq 'create' }).Count
$msg = if ($st.blocked) { "Stopped: $($st.blockMessage)" } else { "No duplicates. $todo record(s) to create, $(@($st.records).Count - $todo) skipped." }
Write-State $st $msg
