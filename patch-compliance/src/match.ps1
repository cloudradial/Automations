# === Step 1: Match sites to clients ===
# Lists the Datto RMM sites and the CloudRadial companies, and pairs them up. Only reads.

# ---- SETTINGS: edit these four ----
$PreviewOnly = $true          # $true lists the cards it would write. Change to $false to write them.
$SiteCompanyMap = '{}'        # Datto site name or uid to CloudRadial company id, for example '{"Contoso HQ": 42}'
$PlannerCategory = 'Security' # the category shown on the card
$PlannerCategoryId = 6        # that category's number: 1 Decision Making, 2 Collaboration, 3 Productivity, 4 Compliance, 5 Continuity, 6 Security, 7 Efficiency
# -----------------------------------

$ErrorActionPreference = 'Stop'

# Lowercase, "&" as "and", no punctuation, and no company endings (Ltd, Inc, LLC, Group).
function ConvertTo-PcName {
    param([string]$Name)
    $s = $Name.ToLowerInvariant().Replace('&', ' and ') -replace "['\u2019.]", '' -replace '[^\p{L}\p{Nd}]+', ' '
    return (@($s -split ' ' | Where-Object { $_ -and $_ -notin @('ltd', 'inc', 'llc', 'group') }) -join ' ')
}

$companyMap = @{}; $onlySite = ''
try {
    $in = Read-PcInput
    $preview = ConvertTo-PcBool (Get-PcProp $in 'preview' $PreviewOnly) 'preview'
    # siteUid (a Datto site uid or name) limits the run to the client that site belongs to.
    $onlySite = ([string](Get-PcProp $in 'siteUid' '')).Trim()
    $mapIn = Get-PcProp $in 'siteCompanyMap' $SiteCompanyMap
    if ($mapIn -is [string]) { if ([string]::IsNullOrWhiteSpace($mapIn)) { $mapIn = '{}' }; try { $mapIn = $mapIn | ConvertFrom-Json } catch { throw 'SiteCompanyMap must be a JSON object, for example {"Contoso HQ": 42}.' } }
    if ($null -eq $mapIn -or $mapIn -is [array] -or $mapIn -is [ValueType] -or $mapIn -is [string]) { throw 'SiteCompanyMap must be a JSON object, for example {"Contoso HQ": 42}.' }
    $pairs = if ($mapIn -is [System.Collections.IDictionary]) { @($mapIn.GetEnumerator() | ForEach-Object { @{ k = $_.Key; v = $_.Value } }) } else { @($mapIn.PSObject.Properties | ForEach-Object { @{ k = $_.Name; v = $_.Value } }) }
    foreach ($kv in $pairs) {
        if ([string]$kv.v -notmatch '^[1-9]\d{0,8}$') { throw "SiteCompanyMap needs a CloudRadial company id for the site '$($kv.k)', not '$($kv.v)'." }
        $companyMap[([string]$kv.k).Trim().ToLowerInvariant()] = [int][string]$kv.v
    }
    if ([string]::IsNullOrWhiteSpace($PlannerCategory)) { throw 'PlannerCategory is empty. CloudRadial needs a category on every card.' }
    if ([string]$PlannerCategoryId -notmatch '^[1-9]\d{0,8}$') { throw 'PlannerCategoryId must be a whole number.' }
    # CloudRadial accepts a name and number that disagree, and the card then shows two different categories.
    $std = @{ 'Decision Making' = 1; Collaboration = 2; Productivity = 3; Compliance = 4; Continuity = 5; Security = 6; Efficiency = 7 }
    $catName = $PlannerCategory.Trim()
    if ($std.ContainsKey($catName) -and $std[$catName] -ne [int]$PlannerCategoryId) { throw "PlannerCategoryId $PlannerCategoryId doesn't match PlannerCategory '$catName', which is $($std[$catName])." }
    $null = Connect-Cr
    $null = Connect-Datto
    $sites = @(Get-DattoSites)
    $companies = @(Get-CrAll "/v2/odata/company?`$select=companyId,name,psaKey,psaIdentifier")
}
catch { Stop-PcRun ([string]$_.Exception.Message) }

$byId = @{}; $byPsa = @{}; $byName = @{}
foreach ($c in $companies) {
    $cid = [int](Get-PcProp $c 'companyId' 0); if ($cid -le 0) { continue }
    $byId[$cid] = [string](Get-PcProp $c 'name')
    foreach ($k in @(@([string](Get-PcProp $c 'psaKey'), ([string](Get-PcProp $c 'psaIdentifier')).Trim()) | Where-Object { $_ -match '^[1-9]\d*$' } | Select-Object -Unique)) { if (-not $byPsa.ContainsKey($k)) { $byPsa[$k] = @() }; $byPsa[$k] += $cid }
    $nk = ConvertTo-PcName $byId[$cid]
    if ($nk) { if (-not $byName.ContainsKey($nk)) { $byName[$nk] = @() }; $byName[$nk] += $cid }
}

$clients = [ordered]@{}; $unmatched = @(); $builtIn = 0; $targetId = 0; $targetSeen = $false
# Datto's own sites never belong to one client, unless SiteCompanyMap says so.
$placeholders = @('managed', 'ondemand', 'deleted devices')
foreach ($s in $sites) {
    $uid = [string](Get-DattoProp $s 'uid'); $name = ([string](Get-DattoProp $s 'name')).Trim()
    if (-not $uid) { continue }
    $isTarget = ($onlySite -and ($uid -ieq $onlySite -or $name -ieq $onlySite)); if ($isTarget) { $targetSeen = $true }
    $mapKey = @(@($uid.ToLowerInvariant(), $name.ToLowerInvariant()) | Where-Object { $companyMap.ContainsKey($_) }) | Select-Object -First 1
    $cid = 0; $how = ''; $why = ''
    if ($mapKey) {
        if ($byId.ContainsKey($companyMap[$mapKey])) { $cid = $companyMap[$mapKey]; $how = 'siteMap' }
        else { $why = "SiteCompanyMap points to company $($companyMap[$mapKey]), which isn't in CloudRadial" }
    }
    elseif ($placeholders -contains $name.ToLowerInvariant()) { $builtIn++; continue }
    else {
        $psa = ([string](Get-DattoProp $s 'autotaskCompanyId')).Trim()
        $psaHits = @(if ($psa -match '^[1-9]\d*$' -and $byPsa.ContainsKey($psa)) { $byPsa[$psa] })
        $nk = ConvertTo-PcName $name
        $nameHits = @(if ($nk -and $byName.ContainsKey($nk)) { $byName[$nk] })
        if ($psaHits.Count -gt 1) { $why = 'more than one CloudRadial company has its Autotask company id' }
        elseif ($psaHits.Count -eq 1 -and $nameHits.Count -and $nameHits -notcontains $psaHits[0]) { $why = 'its Autotask company id and its name point to different clients' }
        elseif ($psaHits.Count -eq 1) { $cid = $psaHits[0]; $how = 'psaId' }
        elseif ($nameHits.Count -gt 1) { $why = 'more than one CloudRadial company has this name' }
        elseif ($nameHits.Count -eq 1) { $cid = $nameHits[0]; $how = 'name' }
        else { $why = 'no CloudRadial company has its Autotask company id or its name' }
    }
    if (-not $cid) { if (-not $onlySite -or $isTarget) { $unmatched += [ordered]@{ site = $name; reason = $why } }; continue }
    if ($isTarget) { $targetId = $cid }
    $key = [string]$cid
    if (-not $clients.Contains($key)) { $clients[$key] = [ordered]@{ companyId = $cid; client = $byId[$cid]; sites = @() } }
    $clients[$key].sites += [ordered]@{ uid = $uid; name = $name; matchedBy = $how }
}
if ($onlySite) {
    if (-not $targetSeen) { Stop-PcRun "Datto RMM has no site with the uid or name '$onlySite'." }
    # The card covers the whole client, so its other sites are read too.
    $clients = @($clients.Values | Where-Object { $_.companyId -eq $targetId })
}
else { $clients = @($clients.Values) }

Set-NodeOutput ([ordered]@{
        status = 'success'
        message = "Matched $(Get-PcPlural (@($clients | ForEach-Object { $_.sites }).Count) 'Datto site' 'Datto sites') to $(Get-PcPlural $clients.Count 'client' 'clients'). $(Get-PcPlural $unmatched.Count 'site has' 'sites have') no match."
        settings = [ordered]@{ preview = $preview; category = $PlannerCategory.Trim(); categoryId = [int]$PlannerCategoryId }
        clients = $clients
        unmatchedSites = @($unmatched)
        builtInSitesSkipped = $builtIn
    })
