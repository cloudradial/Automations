# === Create ticket once ===
# Opens ONE PSA ticket from the result the step before it hands over, then adds an internal note.
# This is a fixed script, not an AI agent: there is one create call in it, outside any loop, and it is never
# resent. A run repeated within duplicateMinutes finds the first ticket and returns it instead of opening another.
# Starts in preview: nothing is written unless the input has "preview": false.
$ErrorActionPreference = 'Stop'

$in = Get-NodeInput
if ($in -is [string]) { try { $in = $in | ConvertFrom-Json } catch { $in = $null } }

# A text input; blank, "null" and an unfilled @token or {{ binding }} all count as not given.
function Get-DlvText {
    param([string]$Name)
    $v = Get-PsaProp $in $Name
    if ($null -eq $v) { return '' }
    if ($v -is [datetime]) { return $v.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ', [Globalization.CultureInfo]::InvariantCulture) }
    $s = ([string]$v).Trim()
    if (-not $s -or $s -eq 'null' -or $s -match '^@\w+$' -or $s -match '^\{\{.*\}\}$') { return '' }
    return $s
}
# low, medium (also normal or blank), high or critical (also urgent or emergency).
function Get-DlvLevel { param([string]$Text) if (-not $Text) { return 'medium' }; return (Get-PsaPriorityHint $Text) }
# HTML becomes plain text, with table rows and list items kept on their own lines. Plain text is left alone.
function ConvertTo-DlvPlain {
    param([string]$Text)
    if ($Text -notmatch '(?i)</?(p|br|div|table|tr|td|th|ul|ol|li|h[1-6]|span|strong|em|b|i|a|html|body)\b[^>]*>') { return $Text }
    $t = $Text -replace '(?is)<(style|script|head)\b.*?</\1>', '' -replace '(?i)</(td|th)>\s*', '  ' -replace '(?i)<li\b[^>]*>', '- ' -replace '(?i)</(div|tr|li|h[1-6]|table|ul|ol)>', "`n"
    return (ConvertTo-PsaPlainText $t)
}
function Get-DlvTitleKey { param([string]$Text) return (($Text -replace '\s+', ' ').Trim()) }

# The priority fields for a priorityMap value: a PSA priority id, or its exact name. Throws when it matches none.
function Get-DlvMappedPriority {
    param([string]$Value)
    $isNum = $Value -match '^\d+$'
    $c = Get-PsaConn
    $fail = { throw "$(Get-PsaName) has no ticket priority '$Value'. Fix priorityMap." }
    switch ($c.Psa) {
        'connectwise' {
            if ($isNum) { return @{ priority = @{ id = [int]$Value } } }
            $hit = @(Invoke-PsaRead '/service/priorities?pageSize=100' 'list ticket priorities' 'read priorities' | Where-Object { $null -ne $_ -and [string](Get-PsaProp $_ 'name') -ieq $Value }) | Select-Object -First 1
            if (-not $hit) { & $fail }
            return @{ priority = @{ id = [int](Get-PsaProp $hit 'id') } }
        }
        'autotask' {
            $prop = $(if ($isNum) { 'value' } else { 'label' })
            $hit = @(Get-PsaAtPicklist 'Tickets' 'priority' | Where-Object { [string](Get-PsaProp $_ $prop) -ieq $Value }) | Select-Object -First 1
            if (-not $hit) { & $fail }
            return @{ priority = [int](Get-PsaProp $hit 'value') }
        }
        'halopsa' {
            if ($isNum) { return @{ priority_id = [int]$Value } }
            # Unverified: GET /api/Priority lists priorities as { priorityid, name }.
            $hit = @(Get-PsaListReply (Invoke-PsaRead '/Priority' 'list ticket priorities' 'read priorities') @('priorities') | Where-Object { $null -ne $_ -and [string](Get-PsaProp $_ 'name') -ieq $Value }) | Select-Object -First 1
            $id = $(if ($hit) { Get-PsaFirst $hit @('priorityid', 'id') } else { $null })
            if ([string]$id -notmatch '^\d+$') { throw "HaloPSA has no ticket priority named '$Value'. Fix priorityMap, or use the priority's number." }
            return @{ priority_id = [int]$id }
        }
        'kaseyabms' {
            if (-not $isNum) { throw "Kaseya BMS needs a numeric priority id in priorityMap, not '$Value'." }
            return @{ PriorityId = [int]$Value }
        }
        'syncro' { return @{ priority = $Value } }
        'zendesk' {
            if ($Value -notin @('urgent', 'high', 'normal', 'low')) { throw "Zendesk priorities are urgent, high, normal and low, not '$Value'. Fix priorityMap." }
            return @{ priority = $Value.ToLowerInvariant() }
        }
    }
}
# The CC fields for the PSAs that take them when a ticket is created; $null when this one doesn't.
function Get-DlvCc {
    param([string[]]$List)
    switch ((Get-PsaConn).Psa) {
        # Unverified on create: the same fields add-cc-to-ticket updates.
        'connectwise' { return @{ automaticEmailCc = ($List -join ';'); automaticEmailCcFlag = $true } }
        'halopsa' { return @{ emailcclist = ($List -join ';') } }
        'zendesk' { return @{ email_ccs = @($List | ForEach-Object { @{ user_email = $_; action = 'put' } }) } }
    }
    return $null
}
# The ticket an earlier run opened for this company since the given time (the oldest, if several), or $null.
# People and tools (ServiceAI, for example) rename tickets within seconds, so the title isn't enough: a ticket also
# counts when its description ends with this result's "Ref: xxxxxxxx" line or one of its notes carries the marker.
function Find-DlvTicket {
    param([string]$CompanyId, [string]$Title, [datetime]$Since, [string]$Ref, [string]$Marker)
    $key = Get-DlvTitleKey $Title
    $rows = @(Find-PsaTickets -CompanyId $CompanyId -CreatedAfter $Since -Max 200)
    $hit = @($rows | Where-Object { (Get-DlvTitleKey $_.summary) -ieq $key -or (Test-PsaMarkerRefIn $_.description $Ref) }) | Select-Object -First 1
    if ($hit) { return $hit }
    # Lists on some PSAs leave the description out, so read the rest one by one: description, then notes.
    $tag = Get-PsaMarkerTag $Marker
    $missed = [Math]::Max(0, $rows.Count - 50)
    foreach ($row in @($rows | Select-Object -Last 50)) {
        try {
            if (-not $row.description -and (Test-PsaMarkerRefIn ([string](Get-PsaTicket $row.id).description) $Ref)) { return $row }
            foreach ($n in @(Get-PsaTicketNotes -Id $row.id -TextOnly)) {
                $text = [string](Get-PsaProp $n 'text')
                if ((Test-PsaMarkerRefIn $text $Ref) -or $text.IndexOf($tag, [StringComparison]::OrdinalIgnoreCase) -ge 0) { return $row }
            }
        }
        catch { $missed++ }
    }
    if ($missed) { $null = $warnings.Add("$missed of this company's recent tickets couldn't be checked for one an earlier run opened and someone renamed.") }
    return $null
}

$out = [ordered]@{
    channel = 'psa'; delivered = $false; status = 'failed'; message = ''; preview = $true; psa = ''
    ticketId = ''; ticketUrl = ''; noteAdded = $false; ticket = $null; warnings = @()
}
$warnings = New-Object System.Collections.ArrayList
$creating = $false
try {
    if ($null -eq $in) { throw 'This step got no input. Connect it after the step that produces the result, or fill in the test input.' }
    # Only an explicit false goes live.
    $out.preview = (Get-DlvText 'preview') -notmatch '^(?i:false|no|0)$'
    $channel = Get-DlvText 'channel'
    if ($channel -and $channel -ne 'psa') { throw "This step only opens PSA tickets, and channel is '$channel'. Use the Deliver Result agent for email and ServiceAI." }
    $title = Get-DlvTitleKey (Get-DlvText 'subject')
    if (-not $title) { throw 'Pass a subject: it becomes the ticket title.' }
    $body = ConvertTo-DlvPlain (Get-DlvText 'body')
    if (-not $body) { throw 'Pass a body: it becomes the ticket description.' }
    $note = ConvertTo-DlvPlain (Get-DlvText 'internalNote')
    $windowText = Get-DlvText 'duplicateMinutes'
    if ($windowText -and $windowText -notmatch '^\d{1,5}$') { throw "duplicateMinutes must be a whole number of minutes (0 turns the check off), not '$windowText'." }
    $window = $(if ($windowText) { [int]$windowText } else { 60 })

    $conn = Connect-Psa (Get-DlvText 'psa')
    $psa = [string]$conn.Psa; $name = Get-PsaName
    $out.psa = $psa
    if ($psa -eq 'connectwise') { $title = (Get-PsaText $title 100).Trim() } elseif ($psa -eq 'autotask') { $title = (Get-PsaText $title 255).Trim() }

    # Board, queue or team. Never picked for the caller.
    $board = Get-DlvText 'defaultBoard'
    if (-not $board -and $psa -in @('connectwise', 'autotask', 'kaseyabms')) { throw "$name needs defaultBoard (the board or queue for new tickets). Pass it from the step before this one." }
    $boardName = ''
    if ($board) {
        $q = Test-PsaQueue $board
        if (-not $q.ok) { throw $q.reason }
        if ($q.reason) { $null = $warnings.Add([string]$q.reason) }
        $boardName = $(if ($q.name) { $q.name } else { $board })
        if ($q.id) { $board = [string]$q.id }
    }

    # Company: id, then ConnectWise identifier, then exact name.
    $coId = Get-DlvText 'companyId'; $coName = Get-DlvText 'companyName'; $coKey = Get-DlvText 'companyIdentifier'
    if ($coId -and $coId -notmatch '^\d+$') { throw "companyId must be the $name company's number, not '$coId'. Pass a name as companyName." }
    if (-not $coId -and $coKey -and $psa -eq 'connectwise') {
        $cond = ConvertTo-PsaQuery ('identifier="' + $coKey.Replace('\', '\\').Replace('"', '\"') + '" and deletedFlag=false')
        $hits = @(Invoke-PsaRead "/company/companies?conditions=$cond&pageSize=5&fields=id,name" 'look up companies' 'read companies' | Where-Object { $null -ne $_ })
        if ($hits.Count -ne 1) { throw "ConnectWise has $(if ($hits.Count) { 'more than one company' } else { 'no company' }) with the identifier '$coKey'." }
        $coId = [string](Get-PsaProp $hits[0] 'id'); $coName = [string](Get-PsaProp $hits[0] 'name')
    }
    if (-not $coId) {
        $hit = Resolve-PsaCompanyId $(if ($coName) { $coName } else { $coKey })
        $coId = [string]$hit.id; if ($hit.name) { $coName = [string]$hit.name }
    }
    if (-not $coId) { throw 'Pass the company the ticket is for: companyId, companyIdentifier (ConnectWise) or companyName.' }

    # Priority: priorityMap's value for the level when it has one, otherwise the shared PSA matching.
    $level = Get-DlvLevel (Get-DlvText 'priority')
    $map = Get-PsaProp $in 'priorityMap'
    if ($map -is [string]) {
        $mapText = Get-DlvText 'priorityMap'
        $map = $null
        if ($mapText) { try { $map = $mapText | ConvertFrom-Json } catch { throw 'priorityMap is not valid JSON. Use, for example, {"low":"4","medium":"3","high":"2","critical":"1"}.' } }
    }
    $mapped = ([string](Get-PsaProp $map $level)).Trim()
    $extra = @{}
    $hint = $level
    if ($mapped) { $extra = Get-DlvMappedPriority $mapped; $hint = '' }

    # Due date: Autotask requires one. Without dueDateTime the shared library sets it from the priority.
    $dueText = Get-DlvText 'dueDateTime'; $due = ''
    if ($dueText) {
        $due = Format-PsaDate $dueText
        if (-not $due) { throw "dueDateTime isn't a date: '$dueText'. Use a form like 2027-01-29T17:00:00Z." }
        if ($psa -eq 'autotask') { $extra.dueDateTime = $due } else { $null = $warnings.Add("dueDateTime is only used on Autotask, so it was left out."); $due = '' }
    }
    elseif ($psa -eq 'autotask' -and $mapped) {
        # The library's own due date follows the hint, which is blank when priorityMap is used.
        $due = (Get-Date).ToUniversalTime().AddDays($(switch ($level) { 'critical' { 0.25 } 'high' { 1 } 'low' { 7 } default { 3 } })).ToString('yyyy-MM-ddTHH:mm:ssZ', [Globalization.CultureInfo]::InvariantCulture)
        $extra.dueDateTime = $due
    }

    $cc = @(Get-PsaProp $in 'cc' | Where-Object { $null -ne $_ } | ForEach-Object { ([string]$_) -split '[;,]' } | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -notmatch '^(@\w+|null|\[\]|\{\{.*\}\})$' } | Select-Object -Unique)
    $bad = @($cc | Where-Object { $_ -notmatch '^[^@\s<>"]+@[^@\s<>"]+\.[^@\s<>"]+$' })
    if ($bad.Count) { throw "cc has something that isn't an email address: $($bad -join ', ')" }
    if ($cc.Count) {
        $ccf = Get-DlvCc $cc
        if ($null -eq $ccf) { $null = $warnings.Add("$name can't take cc addresses when a ticket is created, so they were left out."); $cc = @() }
        else { foreach ($k in $ccf.Keys) { $extra[$k] = $ccf[$k] } }
    }

    # What marks this result's ticket: the same company and title (or the caller's deliveryKey) give the same code.
    $what = Get-DlvText 'deliveryKey'; if (-not $what) { $what = $title }
    $ref = Get-PsaMarkerRef "deliver-result $coId $((Get-DlvTitleKey $what) -replace '[\[\]]', ' ')"
    $marker = 'deliver-result-' + ($ref -replace '^Ref: ', '')
    # Autotask descriptions stop at 8,000 characters; the Ref line has to survive.
    if ($psa -eq 'autotask' -and $body.Length -gt 7900) { $body = (Get-PsaText $body 7900) + '...'; $null = $warnings.Add("The body was shortened to fit Autotask's 8,000 character description.") }
    $body = "$($body.TrimEnd())`n`n$ref"

    $out.ticket = [ordered]@{
        title = $title; company = $(if ($coName) { $coName } else { "company $coId" }); companyId = $coId; board = $boardName
        priority = $level; psaPriority = $mapped; dueDateTime = $due; cc = @($cc); description = $body; internalNote = $note
    }

    # A repeated run (a retry, or a second click) returns the ticket the first one opened.
    $canSearch = $true; $dupe = $null
    if ($window -gt 0) {
        try { $dupe = Find-DlvTicket -CompanyId $coId -Title $title -Since ([datetime]::UtcNow.AddMinutes(-$window)) -Ref $ref -Marker $marker }
        catch { $canSearch = $false; $null = $warnings.Add("Couldn't check for a ticket opened by an earlier run: $($_.Exception.Message)") }
    }
    if ($dupe) {
        $out.status = 'duplicate'; $out.delivered = (-not $out.preview)
        $out.ticketId = [string]$dupe.id; $out.ticketUrl = [string]$dupe.url
        $out.message = "$name ticket $($dupe.id) for $($out.ticket.company) is this same result, opened in the last $window minutes, so no new ticket $(if ($out.preview) { 'would be' } else { 'was' }) opened."
    }
    elseif ($out.preview) {
        $out.status = 'preview'
        $out.message = "Preview: would open one $name ticket for $($out.ticket.company), '$title'$(if ($note) { ', with an internal note' }). Nothing was created."
    }
    else {
        $sentAt = [datetime]::UtcNow
        $creating = $true
        $id = ''
        try { $id = [string](New-PsaTicket -CompanyId $coId -Summary $title -Description $body -Priority $hint -Queue $board -Extra $extra).id }
        catch {
            $first = [string]$_.Exception.Message
            # A plain refusal (4xx) created nothing. After anything else (a timeout, a 5xx) the ticket may exist, so look for it; never resend.
            if ($first -match '\(HTTP 4\d\d\)') { $creating = $false; throw }
            $found = $null
            if ($window -gt 0 -and $canSearch) {
                foreach ($wait in @(3, 6)) {
                    Start-Sleep -Seconds $wait
                    try { $found = Find-DlvTicket -CompanyId $coId -Title $title -Since $sentAt.AddMinutes(-1) -Ref $ref -Marker $marker } catch { }
                    if ($found) { break }
                }
            }
            if (-not $found) { throw }
            $id = [string]$found.id
            $null = $warnings.Add("$name reported a problem ($first), but the ticket was created, so it was not sent again.")
        }
        $creating = $false
        $out.ticketId = $id; $out.ticketUrl = [string](Get-PsaTicketUrl $id)
        $out.status = 'created'; $out.delivered = $true
        $out.message = "Opened $name ticket $id for $($out.ticket.company): '$title'."
        if ($note) {
            # The ticket stands even when its note fails.
            try { $null = Add-PsaNote -Id $id -Text $note -Title 'Internal note' -Marker $marker; $out.noteAdded = $true }
            catch { $null = $warnings.Add("The ticket was opened, but its internal note couldn't be added: $($_.Exception.Message)"); $out.message += " Its internal note couldn't be added." }
        }
    }
}
catch {
    $out.status = 'failed'; $out.delivered = $false
    $out.message = [string]$_.Exception.Message
    if ($creating) { $out.message += ' The ticket may have been created. Check the PSA before running this again.' }
}
$out.warnings = @(@($warnings) + @($PsaState.Warnings) | Where-Object { $_ } | Select-Object -Unique)
Set-NodeOutput $out
if ($out.status -eq 'failed') { throw $out.message }
