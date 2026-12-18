# === NODE: Add users and tokens ===
# Portal users (never partner admins) and replacement tokens on the company. Each create is separate: one failure
# is recorded and the rest carry on.
$st = Read-State
Invoke-Creates $st @('user') {
    param($r)
    $created = Send-Post '/v2/user' ([ordered]@{ companyId = $st.companyId; email = [string]$r.data.email; firstName = [string]$r.data.firstName; lastName = [string]$r.data.lastName })
    $id = $null; if ($created) { foreach ($k in 'userId', 'id') { $p = $created.PSObject.Properties[$k]; if ($p -and $p.Value) { $id = $p.Value; break } } }
    if ($id) { "User $id." } else { '' }
}
Invoke-Creates $st @('token') { param($r) $null = Send-Post '/v2/token' ([ordered]@{ companyId = $st.companyId; token = [string]$r.data.token; value = [string]$r.data.value }); '' }
$n = @($st.records | Where-Object { $_.kind -in 'user', 'token' -and $_.action -eq 'created' }).Count
Write-State $st "$n user(s) and token(s) created."
