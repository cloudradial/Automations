# === Step 3: Write Planner cards ===
# Keeps one "Patch Compliance Report" card per client: updates the card when there is one, otherwise creates it.
# In preview it looks the cards up and lists what it would do.
$ErrorActionPreference = 'Stop'
$subject = 'Patch Compliance Report'

$in = Read-PcInput
$settings = Get-PcProp $in 'settings'
if ([string](Get-PcProp $in 'status') -ne 'success' -or $null -eq $settings) { Stop-PcRun 'This step needs the output of the Read patch status step. Run the workflow from the start.' }
# Anything but a clear false is a preview.
$preview = ((Get-PcProp $settings 'preview' $true) -ne $false)
$day = (Get-Date).ToUniversalTime().ToString('MMMM d, yyyy', [Globalization.CultureInfo]::GetCultureInfo('en-US'))

# "A, B and C", or "A, B and 12 more" when the list was cut short.
function Join-PcNames {
    param([object[]]$Names, [int]$Total)
    $n = @($Names | ForEach-Object { [string]$_ }); $more = $Total - $n.Count
    if ($more -gt 0) { return "$($n -join ', ') and $more more" }
    if ($n.Count -le 1) { return ($n -join '') }
    return "$(@($n | Select-Object -SkipLast 1) -join ', ') and $($n[-1])"
}
function Get-PcSummary {
    param($Client)
    $score = Get-PcProp $Client 'score'
    if ($null -eq $score) { return 'No computers could be scored for patching.' }
    $need = [int](Get-PcProp $Client 'needsAttention' 0)
    return "$score% of computers are fully patched. $(if ($need) { "$(Get-PcPlural $need 'computer needs' 'computers need') attention." } else { 'Nothing needs attention.' })"
}
function Get-PcBody {
    param($Client)
    $enc = { param($t) [System.Net.WebUtility]::HtmlEncode([string]$t) }
    $n = Get-PcProp $Client 'counts'; $dev = Get-PcProp $Client 'devices'; $score = Get-PcProp $Client 'score'
    $ok = [int](Get-PcProp $n 'compliant' 0); $scored = $ok + [int](Get-PcProp $Client 'needsAttention' 0)
    $p = @()
    if ($null -eq $score) { $p += '<p><strong>No computers could be scored for patching.</strong></p>' }
    else { $p += "<p><strong>Patch compliance: $score%.</strong> $(if ($ok -eq $scored) { if ($scored -eq 1) { 'The one computer we checked has' } else { "All $scored computers we checked have" } } else { "$ok of $(Get-PcPlural $scored 'computer' 'computers') $(if ($ok -eq 1) { 'has' } else { 'have' })" }) every approved update installed.</p>" }
    $sections = @(
        @('failing', 'Updates failed to install', 'We need to look at these first.'),
        @('pending', 'Updates on the way', 'Approved updates are waiting to install, or a restart is needed to finish.'),
        @('noPolicy', 'No update schedule', 'No patch policy covers these, so updates are not being managed yet.'),
        @('noData', 'No patch information', 'These did not report their status, so they are not part of the score. They may be switched off or need their monitoring agent checked.'))
    foreach ($s in $sections) {
        $c = [int](Get-PcProp $n $s[0] 0); if (-not $c) { continue }
        $p += "<p><strong>$($s[1]) ($c):</strong> $(& $enc (Join-PcNames @(Get-PcList $dev $s[0]) $c)). $($s[2])</p>"
    }
    $skip = [int](Get-PcProp $n 'notPatchable' 0)
    if ($skip) { $p += "<p>$(Get-PcPlural $skip 'device was' 'devices were') left out of the score, because network devices, printers and virtual machine hosts are not patched this way.</p>" }
    $p += "<p>Checked on $day.</p>"
    return ($p -join '')
}

$clients = @(Get-PcList $in 'clients'); $rows = @(); $duplicates = @()
$warnings = @(Get-PcList $in 'warnings' | ForEach-Object { [string]$_ })
$t = @{ created = 0; updated = 0; 'would-create' = 0; 'would-update' = 0; skipped = 0; failed = 0 }
if ($clients.Count) { try { $null = Connect-Cr } catch { Stop-PcRun ([string]$_.Exception.Message) } }
foreach ($c in $clients) {
    $cid = [int](Get-PcProp $c 'companyId'); $row = [ordered]@{ client = [string](Get-PcProp $c 'client'); companyId = $cid; matchedBy = (@(Get-PcList $c 'matchedBy') -join ', '); score = (Get-PcProp $c 'score'); needsAttention = [int](Get-PcProp $c 'needsAttention' 0); card = ''; cardId = '' }
    try {
        $filter = [uri]::EscapeDataString("companyId eq $cid and subject eq '$subject'")
        $cards = @(@(Get-CrAll "/v2/odata/product?`$filter=$filter&`$select=productId,companyId,subject,isDeleted") | Where-Object { (Get-PcProp $_ 'isDeleted' $false) -ne $true -and [int](Get-PcProp $_ 'companyId' 0) -eq $cid -and ([string](Get-PcProp $_ 'subject')).Trim() -ieq $subject } | Sort-Object { [int](Get-PcProp $_ 'productId' 0) } -Descending)
        if ($cards.Count -gt 1) { $duplicates += [ordered]@{ client = $row.client; extraCardIds = @($cards | Select-Object -Skip 1 | ForEach-Object { [int](Get-PcProp $_ 'productId') }) } }
        $noData = [int](Get-PcProp (Get-PcProp $c 'counts') 'noData' 0)
        if (-not $cards.Count -and $null -eq $row.score -and -not $noData) { $row.card = 'skipped'; $t.skipped++; $rows += $row; continue }
        $fields = @{ body = (Get-PcBody $c); summary = (Get-PcSummary $c) }
        # An update leaves the category, status, priority and visibility as your team set them.
        if (-not $cards.Count) { $fields.category = [string](Get-PcProp $settings 'category' 'Security'); $fields.productCategoryId = [int](Get-PcProp $settings 'categoryId' 6) }
        $r = Set-CrPlannerCard -CompanyId $cid -Subject $subject -Fields $fields -Existing @($cards | Select-Object -First 1) -Preview:$preview
        $row.card = $r.action; $row.cardId = $r.productId; $t[$r.action]++
        if ($preview) { $row.summary = $fields.summary; $row.body = $fields.body }
    }
    catch { $row.card = 'failed'; $row.error = [string]$_.Exception.Message; $t.failed++ }
    $rows += $row
}

$unmatched = @(Get-PcList $in 'unmatchedSites'); $failedReads = @(Get-PcList $in 'failedClients')
$bad = $t.failed + $failedReads.Count
if ($duplicates.Count) { $warnings += "$(Get-PcPlural $duplicates.Count 'client has' 'clients have') more than one '$subject' card. The newest one is used; delete the others." }
$msg = $(if ($preview) { "Preview: nothing was written. Would create $(Get-PcPlural $t['would-create'] 'card' 'cards') and update $($t['would-update'])." } else { "Created $(Get-PcPlural $t.created 'card' 'cards') and updated $($t.updated)." })
if ($t.skipped) { $msg += " $(Get-PcPlural $t.skipped 'client has' 'clients have') nothing to report." }
if ($unmatched.Count) { $msg += " $(Get-PcPlural $unmatched.Count 'Datto site has' 'Datto sites have') no matching client." }
if ($bad) { $msg += " $(Get-PcPlural $bad 'client' 'clients') failed." }
Set-NodeOutput ([ordered]@{
        status = $(if ($bad) { 'incomplete' } else { 'success' }); message = $msg; preview = $preview
        cardsWritten = $t.created + $t.updated; cardsPreviewed = $t['would-create'] + $t['would-update']
        fleet = Get-PcProp $in 'fleet'; clients = @($rows); failedClients = @($failedReads); unmatchedSites = @($unmatched); duplicateCards = @($duplicates); warnings = @($warnings)
    })
# Every card failing means a setup problem, so the run shows as failed instead of looking fine.
if ($t.failed -and $t.failed -eq $clients.Count) { throw "No card could be written. $(@($rows)[0].error)" }
