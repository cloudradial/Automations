# === NODE: Add request forms and menu tiles ===
# Request forms go to the PSA as requests; menu tiles get order 0, editRights 0 and are shown to Everyone.
$st = Read-State
Invoke-Creates $st @('form') {
    param($r)
    $f = $r.data
    $body = [ordered]@{ companyId = $st.companyId; subject = [string]$f.subject; category = [string]$f.category; catalogUsage = 'Request'
        isSelfApproval = $false; isAppendSubject = $true; isSendToPsa = $true; selectText = 'REQUEST'; icon = 'fa fa-file-text-o'; groups = @([ordered]@{ groupName = 'Everyone' }) }
    if ($f.description) { $body.description = [string]$f.description; $body.shortDescription = [string]$f.description }
    $created = Send-Post '/v2/catalog' $body
    $id = $null; if ($created) { foreach ($k in 'companyCatalogId', 'id') { $p = $created.PSObject.Properties[$k]; if ($p -and $p.Value) { $id = $p.Value; break } } }
    if ($id) { "Request form $id." } else { '' }
}
Invoke-Creates $st @('menu') {
    param($r)
    $m = $r.data
    $null = Send-Post '/v2/menu' ([ordered]@{ companyId = $st.companyId; name = [string]$m.name; url = [string]$m.url; category = [string]$m.category; order = 0; editRights = 0; groups = @('Everyone') })
    'Shown to Everyone.'
}
$n = @($st.records | Where-Object { $_.kind -in 'form', 'menu' -and $_.action -eq 'created' }).Count
Write-State $st "$n request form(s) and menu tile(s) created."
