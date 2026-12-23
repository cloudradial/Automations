# === NODE: Check CloudRadial and the PSA ===
# Read-only. Makes sure the client isn't already in CloudRadial (by name, by domain and by PSA link),
# finds the company group, and finds the client's company in the PSA. Fails closed, with nothing changed,
# when CloudRadial or the PSA isn't set up, the client already exists, or the PSA match isn't exactly one.
$ErrorActionPreference = 'Stop'
function Get-NcoProp { param($o, [string]$n) if ($null -eq $o) { return $null }; if ($o -is [System.Collections.IDictionary]) { if ($o.Contains($n)) { return $o[$n] }; return $null }; $p = $o.PSObject.Properties[$n]; if ($p) { return $p.Value }; return $null }
function Read-NcoState {
    param([string[]]$Need)
    $raw = Get-NodeInput
    if ($null -ne $raw -and $null -eq (Get-NcoProp $raw 'inputs') -and $null -ne (Get-NcoProp $raw 'output')) { $raw = Get-NcoProp $raw 'output' }
    $st = [ordered]@{}
    if ($raw -is [System.Collections.IDictionary]) { foreach ($k in $raw.Keys) { $st[[string]$k] = $raw[$k] } }
    elseif ($null -ne $raw) { foreach ($p in $raw.PSObject.Properties) { $st[$p.Name] = $p.Value } }
    foreach ($k in @('status', 'message', 'public_note', 'internal_note', 'ticket_id')) { if (-not $st.Contains($k) -or $null -eq $st[$k]) { $st[$k] = '' } }
    foreach ($k in @('actions', 'warnings')) { if (-not $st.Contains($k) -or $null -eq $st[$k]) { $st[$k] = @() } else { $st[$k] = @($st[$k]) } }
    foreach ($k in $Need) { if (-not $st.Contains($k) -or $null -eq $st[$k]) { throw 'This step expects the output of the step before it. Run the workflow from the start.' } }
    return $st
}
# The step's own warnings first, then the ones _shared/psa.ps1 recorded in $PsaState.Warnings (a priority it
# couldn't set, a write answered with a redirect), each once and in its own words.
function Get-NcoWarnings {
    param($Own)
    $all = New-Object System.Collections.ArrayList
    foreach ($w in @(@($Own) + @($PsaState.Warnings))) { $t = [string]$w; if ($t -and -not $all.Contains($t)) { $null = $all.Add($t) } }
    return @($all)
}
function Stop-NcoCheck {
    param([string]$Status, [string]$Msg)
    $nco['status'] = $Status; $nco['message'] = $Msg; $nco['internal_note'] = "New client onboarding stopped before changing anything: $Msg"
    $nco['warnings'] = @(Get-NcoWarnings $warnings)
    Set-NodeOutput $nco
    throw $Msg
}
function Get-NcoCwIdentifier { param([string]$n) $i = ($n -replace '[^A-Za-z0-9]', ''); if ($i.Length -gt 25) { $i = $i.Substring(0, 25) }; if ($i -eq '') { $i = 'Client' + (Get-Date -Format 'yyMMddHHmm') }; return $i }
function Get-NcoPlural { param([int]$n, [string]$one, [string]$many) if ($n -eq 1) { return "1 $one" }; return "$n $many" }

$nco = Read-NcoState @('inputs')
$opt = $nco['inputs']
$name = [string](Get-NcoProp $opt 'company_name')
$domain = [string](Get-NcoProp $opt 'primary_domain')
$existingId = [string](Get-NcoProp $opt 'company_id')
$groupName = [string](Get-NcoProp $opt 'company_group')
$warnings = @($nco['warnings'])

$global:NcoCrSecretSuffix = (([string](Get-NcoProp $opt 'cloudradial_company')).Trim().ToLowerInvariant() -replace '[^a-z0-9]+', '-').Trim('-')
# ---- CloudRadial ----
try { $null = Connect-Cr }
catch { Stop-NcoCheck 'error' "CloudRadial isn't set up on this runner. $($_.Exception.Message.TrimEnd('.')). Nothing was changed." }

$ncoCr = [ordered]@{ existing = $false; company_id = 0; company_name = $name; psa_key = ''; psa_identifier = ''; has_domain = $false; group_id = 0; group_name = ''; in_group = $false; users = -1; endpoints = -1 }
$companies = @(Get-CrAll "/v2/odata/company?`$select=companyId,name,psaKey,psaIdentifier,endpointCount")
$domainRows = @(Get-CrAll "/v2/odata/domain?`$filter=$([uri]::EscapeDataString("name eq '$domain'"))&`$select=companyDomainId,companyId,name" | Where-Object { ([string](Get-NcoProp $_ 'name')).Trim().ToLowerInvariant() -eq $domain -and -not [bool](Get-NcoProp $_ 'isDeleted') })
$byName = @($companies | Where-Object { ([string](Get-NcoProp $_ 'name')).Trim() -ieq $name })
if ($existingId -eq '' -and [string](Get-NcoProp $opt 'nco_step') -and @($byName).Count -eq 1) { $existingId = [string](Get-NcoProp $byName[0] 'companyId'); $warnings += "Step run: using CloudRadial company $existingId, found by its exact name." }

if ($existingId -ne '') {
    $co = @($companies | Where-Object { [string](Get-NcoProp $_ 'companyId') -eq $existingId }) | Select-Object -First 1
    if ($null -eq $co) { Stop-NcoCheck 'rejected' "CloudRadial has no company $existingId. Check company_id, or leave it empty to create the company. Nothing was changed." }
    $ncoCr.existing = $true; $ncoCr.company_id = [int]$existingId; $ncoCr.company_name = [string](Get-NcoProp $co 'name')
    $k = Get-NcoProp $co 'psaKey'; if ($null -ne $k -and [string]$k -ne '0') { $ncoCr.psa_key = [string]$k }
    $ncoCr.psa_identifier = [string](Get-NcoProp $co 'psaIdentifier')
    if ($ncoCr.company_name.Trim() -ine $name) { $warnings += "CloudRadial company $existingId is named '$($ncoCr.company_name)', not '$name'. It was used because company_id was given." }
    $other = @($domainRows | Where-Object { [string](Get-NcoProp $_ 'companyId') -ne $existingId }) | Select-Object -First 1
    if ($null -ne $other) { Stop-NcoCheck 'rejected' "The domain $domain already belongs to another CloudRadial company (company $(Get-NcoProp $other 'companyId')). Nothing was changed." }
    $ncoCr.has_domain = @($domainRows).Count -gt 0
    $ncoCr.users = @(Get-CrAll "/v2/odata/user?`$filter=$([uri]::EscapeDataString("companyId eq $existingId"))&`$select=userId,isDeleted" | Where-Object { -not [bool](Get-NcoProp $_ 'isDeleted') }).Count
    $ec = Get-NcoProp $co 'endpointCount'
    $ncoCr.endpoints = $(if ($null -ne $ec -and [string]$ec -match '^\d+$') { [int]$ec } else { @(Get-CrAll "/v2/odata/endpoint?`$filter=$([uri]::EscapeDataString("companyId eq $existingId"))&`$select=companyEndpointId").Count })
}
else {
    if ($byName.Count) { $id = Get-NcoProp $byName[0] 'companyId'; Stop-NcoCheck 'rejected' "$name is already in CloudRadial (company $id). To finish its onboarding, run again with company_id set to $id. Nothing was changed." }
    if (@($domainRows).Count) { $id = Get-NcoProp $domainRows[0] 'companyId'; Stop-NcoCheck 'rejected' "The domain $domain is already on CloudRadial company $id, so $name may already exist under another name. To finish that company's onboarding, run again with company_id set to $id. Nothing was changed." }
}

# Company group: must already exist, so a typo never creates a stray group.
if ($groupName -ne '') {
    $groups = @(Get-CrAll "/v2/odata/companygroup?`$select=companyGroupId,group")
    $g = @($groups | Where-Object { ([string](Get-NcoProp $_ 'group')).Trim() -ieq $groupName.Trim() }) | Select-Object -First 1
    if ($null -eq $g) {
        $names = @($groups | ForEach-Object { [string](Get-NcoProp $_ 'group') } | Sort-Object | Select-Object -First 20)
        Stop-NcoCheck 'incomplete' "CloudRadial has no company group named '$groupName'. Create it in the portal first, or use one of: $(if ($names.Count) { $names -join ', ' } else { 'none exist yet' }). Nothing was changed."
    }
    $ncoCr.group_id = [int](Get-NcoProp $g 'companyGroupId'); $ncoCr.group_name = [string](Get-NcoProp $g 'group')
    if ($ncoCr.existing) { $ncoCr.in_group = @(Get-CrAll "/v2/odata/companygroupcompany?`$filter=$([uri]::EscapeDataString("companyId eq $($ncoCr.company_id) and companyGroupId eq $($ncoCr.group_id)"))").Count -gt 0 }
}

# ---- PSA ----
# Skipped when this run's steps need no PSA (for example Set Up a Prospect: portal, landcards).
$ncoSteps = @(([string](Get-NcoProp $opt 'nco_step')) -split '\s*,\s*' | Where-Object { $_ })
$ncoNeedsPsa = ($ncoSteps.Count -eq 0) -or ($ncoSteps -contains 'psa') -or ($ncoSteps -contains 'ticket')
if (-not $ncoNeedsPsa) {
    $nco['warnings'] = @(Get-NcoWarnings $warnings)
    $nco['cloudradial'] = $ncoCr
    $nco['psa'] = [ordered]@{ type = ''; name = ''; company_id = ''; company_name = ''; identifier = ''; found_by = 'skipped'; open_ticket = '' }
    $nco['message'] = $(if ($ncoCr.existing) { "Found CloudRadial company $($ncoCr.company_id). The PSA isn't used in this run." } else { "$name is not in CloudRadial yet. The PSA isn't used in this run." })
    Set-NodeOutput $nco
    return
}
$psaType = ''
try { $psaType = Get-PsaType ([string](Get-NcoProp $opt 'psa')) } catch { Stop-NcoCheck 'incomplete' "$($_.Exception.Message) Nothing was changed." }
if (-not $psaType) { Stop-NcoCheck 'error' 'No PSA is set up on this runner, so the onboarding ticket cannot be opened. Add the PSA-Type secret (connectwise, autotask, halopsa, kaseyabms, syncro or zendesk) and that PSA''s secrets. Nothing was changed.' }
try { $null = Connect-Psa -Psa $psaType }
catch { Stop-NcoCheck 'error' "Couldn't connect to the PSA. $($_.Exception.Message.TrimEnd('.')). Nothing was changed." }
$psaName = Get-PsaName

$ncoPsa = [ordered]@{ type = $psaType; name = $psaName; company_id = [string](Get-NcoProp $opt 'psa_company_id'); company_name = ''; identifier = ''; found_by = 'input' }
if ($ncoPsa.company_id -eq '') {
    $ncoCanCreate = ($psaType -eq 'connectwise') -and [bool](Get-NcoProp $opt 'create_psa_company')
    $hits = @(Find-PsaCompany -Name $name)
    $exact = @($hits | Where-Object { $_.exact })
    if ($exact.Count -eq 0 -and -not $ncoCanCreate) {
        $near = @($hits | Select-Object -First 5 | ForEach-Object { "$($_.name) ($($_.id))" })
        Stop-NcoCheck 'incomplete' "$psaName has no company named exactly '$name'.$(if ($near.Count) { " Close matches: $($near -join ', ')." }) Add the client in $psaName first, or pass psa_company_id. Nothing was changed."
    }
    if ($exact.Count -gt 1) { Stop-NcoCheck 'incomplete' "$psaName has $($exact.Count) companies named '$name' (ids $(@($exact | ForEach-Object { $_.id }) -join ', ')). Pass psa_company_id to pick one. Nothing was changed." }
    if ($exact.Count -eq 0) {
        # ConnectWise has no such company yet: plan to create it in the apply step (it needs a free identifier).
        $ident = Get-NcoCwIdentifier $name
        $taken = @(Invoke-Psa GET "/company/companies?conditions=$(ConvertTo-PsaQuery ('identifier="' + $ident + '"'))&fields=id,identifier,name&pageSize=5" | Where-Object { $null -ne $_ })
        if ($taken.Count) { Stop-NcoCheck 'incomplete' "ConnectWise already uses the company identifier $ident (company $(Get-NcoProp $taken[0] 'id'), $(Get-NcoProp $taken[0] 'name')). Pass psa_company_id to use that company. Nothing was changed." }
        $ncoPsa.company_id = ''; $ncoPsa.company_name = $name; $ncoPsa.identifier = $ident; $ncoPsa.found_by = 'create'
        $warnings += "ConnectWise has no company named exactly '$name', so it will be created (identifier $ident) when the run is confirmed."
    }
    else { $ncoPsa.company_id = [string]$exact[0].id; $ncoPsa.company_name = [string]$exact[0].name; $ncoPsa.found_by = 'name' }
    if ($psaType -eq 'connectwise' -and $exact.Count) { $ncoPsa.identifier = [string](Get-NcoProp $exact[0].raw 'identifier') }
}
if ($ncoPsa.identifier -eq '') { $ncoPsa.identifier = $ncoPsa.company_id }

# An open onboarding ticket from an earlier run (ServiceAI Retry, or a rerun with company_id) is reused, so a
# rerun never opens a second one. Matched on the exact summary, only among this PSA company's open tickets. With no
# such summary, the company's newest 100 open tickets are checked for a renamed one (people and tools, ServiceAI for
# example, rename tickets): by the description this workflow wrote, then by its marker and the client's name in a note.
$ncoPsa['open_ticket'] = ''
if ([string](Get-NcoProp $opt 'ticket_id') -eq '' -and $ncoPsa.company_id -match '^\d+$') {
    $wantSummary = "New client onboarding: $name"
    try {
        $open = @(Find-PsaTickets -Open -CompanyId $ncoPsa.company_id -Text 'New client onboarding' -Max 100 -Order newest | Where-Object { ([string]$_.summary).Trim() -ieq $wantSummary })
        if ($open.Count) { $ncoPsa.open_ticket = [string]$open[0].id; $warnings += "$psaName already has an open onboarding ticket for $name (ticket $($ncoPsa.open_ticket)), so it is used instead of opening another." }
        else {
            $rows = @(Find-PsaTickets -Open -CompanyId $ncoPsa.company_id -Max 100 -Order newest)
            $unchecked = [bool]$PsaState.FindTruncated
            $renamed = ''
            foreach ($t in $rows) { if ((ConvertTo-PsaPlainText ([string]$t.description)).TrimStart().StartsWith("Onboarding checklist for $name (", [StringComparison]::OrdinalIgnoreCase)) { $renamed = [string]$t.id; break } }
            if (-not $renamed) {
                foreach ($t in $rows) {
                    # A ticket that still has this workflow's title is another client's.
                    if (([string]$t.summary).Trim().StartsWith('New client onboarding: ', [StringComparison]::OrdinalIgnoreCase)) { continue }
                    try { $tn = @(Get-PsaTicketNotes -Id $t.id -TextOnly) } catch { $unchecked = $true; continue }
                    $mine = @($tn | Where-Object { ([string]$_.text) -match "(?i)\[new-client-onboarding: $($t.id) [0-9a-f]{8}\]" -and ([string]$_.text).IndexOf("New client onboarding for $name (", [StringComparison]::OrdinalIgnoreCase) -ge 0 })
                    if ($mine.Count) { $renamed = [string]$t.id; break }
                }
            }
            if ($renamed) { $ncoPsa.open_ticket = $renamed; $warnings += "$psaName already has an open onboarding ticket for $name (ticket $renamed, since renamed), so it is used instead of opening another." }
            elseif ($unchecked) { $warnings += "Not every open ticket for $name in $psaName could be checked for an earlier, renamed onboarding ticket, so a new one could be a second one." }
        }
    }
    catch { $warnings += "Couldn't check $psaName for an open onboarding ticket, so a rerun could open a second one: $($_.Exception.Message)" }
}

# The PSA company must not already be linked to a different CloudRadial company.
$linked = @($companies | Where-Object {
        $cid = [string](Get-NcoProp $_ 'companyId')
        $cid -ne $existingId -and (($ncoPsa.company_id -ne '' -and ([string](Get-NcoProp $_ 'psaKey')) -eq $ncoPsa.company_id) -or (([string](Get-NcoProp $_ 'psaIdentifier')) -ne '' -and ([string](Get-NcoProp $_ 'psaIdentifier')) -ieq $ncoPsa.identifier))
    }) | Select-Object -First 1
if ($null -ne $linked) { Stop-NcoCheck 'rejected' "$psaName company $($ncoPsa.company_id) is already linked to CloudRadial company $(Get-NcoProp $linked 'companyId') ($(Get-NcoProp $linked 'name')). Nothing was changed." }
if ($ncoCr.existing -and $ncoCr.psa_key -ne '' -and $ncoCr.psa_key -ne $ncoPsa.company_id) { $warnings += "CloudRadial company $($ncoCr.company_id) is already linked to $psaName company $($ncoCr.psa_key), not $($ncoPsa.company_id). The link was left as it is." }

$nco['warnings'] = @(Get-NcoWarnings $warnings)
$nco['cloudradial'] = $ncoCr
$nco['psa'] = $ncoPsa
$nco['message'] = $(if ($ncoCr.existing) { "Found CloudRadial company $($ncoCr.company_id) and $psaName company $($ncoPsa.company_id)." } else { "$name is not in CloudRadial yet. $(if ($ncoPsa.found_by -eq 'create') { "$psaName company $name will be created." } else { "Found $psaName company $($ncoPsa.company_id)." })" })
Set-NodeOutput $nco
