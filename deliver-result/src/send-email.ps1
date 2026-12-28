# === Send email once ===
# Sends ONE email through Postmark from the result the step before it hands over.
# This is a fixed script, not an AI agent: there is one send call in it, outside any loop, and it is never resent.
# (Send-PmMail in _shared/postmark.ps1 resends after a server error, when the first email may already be on its way,
# so it isn't used here.) A run repeated within duplicateMinutes finds the first email in Postmark and sends nothing.
# Starts in preview: nothing is sent unless the input has "preview": false.
$ErrorActionPreference = 'Stop'

$in = $null; try { $in = Get-NodeInput } catch { }
if ($in -is [string]) { try { $in = $in | ConvertFrom-Json } catch { $in = $null } }

# A text input; blank, "null" and an unfilled @token or {{ binding }} all count as not given.
function Get-SndText {
    param([string]$Name)
    $s = ([string](Get-PmProp $in $Name)).Trim()
    if (-not $s -or $s -eq 'null' -or $s -match '^@\w+$' -or $s -match '^\{\{.*\}\}$') { return '' }
    return $s
}
# The addresses in an input: a list, or one text with commas or semicolons. Anything that isn't an address stops the run.
function Get-SndList {
    param([string]$Name)
    $v = Get-PmProp $in $Name
    $all = @(@($v) | Where-Object { $null -ne $_ } | ForEach-Object { ([string]$_) -split '[,;]' } | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -notmatch '^(@\w+|null|\[\]|\{\{.*\}\})$' } | Select-Object -Unique)
    $bad = @($all | Where-Object { -not (Test-PmEmail $_) })
    if ($bad.Count) { throw "$Name has something that isn't an email address: $($bad -join ', ')" }
    return $all
}
# One Postmark call. Returns @{ ok; status; reply; reason }, and never repeats the call.
function Invoke-SndPostmark {
    param([string]$Method, [string]$Path, $Body = $null)
    $p = @{ Method = $Method; Uri = "$api$Path"; Headers = @{ 'X-Postmark-Server-Token' = $token; Accept = 'application/json' }; ErrorAction = 'Stop' }
    if ($null -ne $Body) { $p.Body = [Text.Encoding]::UTF8.GetBytes((ConvertTo-Json -InputObject $Body -Depth 5 -Compress)); $p.ContentType = 'application/json; charset=utf-8' }
    try { return @{ ok = $true; status = 200; reply = (Invoke-RestMethod @p); reason = '' } }
    catch {
        $status = 0; try { $status = [int]$_.Exception.Response.StatusCode } catch { }
        $msg = [string]$_.Exception.Message
        try { $m = Get-PmProp ($_.ErrorDetails.Message | ConvertFrom-Json) 'Message'; if ($m) { $msg = [string]$m } } catch { }
        if ($status -eq 401) { $msg = 'Postmark rejected the server token. Check the Postmark-ServerToken secret.' }
        return @{ ok = $false; status = $status; reply = $null; reason = "$msg$(if ($status) { " (HTTP $status)" })" }
    }
}
# The email with this result's code that Postmark took since the given time: @{ checked; reason; id }.
function Find-SndEmail {
    param([datetime]$Since)
    $r = Invoke-SndPostmark GET "/messages/outbound?count=50&offset=0&messagestream=$([uri]::EscapeDataString($stream))&metadata_deliverref=$ref"
    if (-not $r.ok) { return @{ checked = $false; reason = $r.reason; id = '' } }
    foreach ($m in @(Get-PmProp $r.reply 'Messages' | Where-Object { $null -ne $_ })) {
        # Checked again here, in case the filter is ever ignored.
        if ([string](Get-PmProp (Get-PmProp $m 'Metadata') 'deliverref') -ne $ref) { continue }
        $at = Get-PmProp $m 'ReceivedAt'; $when = [datetimeoffset]::MinValue
        if ($at -is [datetime]) { $when = [datetimeoffset]$at }
        elseif (-not [datetimeoffset]::TryParse([string]$at, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::AssumeUniversal, [ref]$when)) { continue }
        if ($when.UtcDateTime -ge $Since) { return @{ checked = $true; reason = ''; id = [string](Get-PmProp $m 'MessageID') } }
    }
    return @{ checked = $true; reason = ''; id = '' }
}

$out = [ordered]@{ channel = 'email'; delivered = $false; status = 'failed'; message = ''; preview = $true; emailMessageId = ''; email = $null; warnings = @() }
$warnings = New-Object System.Collections.ArrayList
$unsure = $false
try {
    if ($null -eq $in) { throw 'This step got no input. Connect it after the step that produces the result, or fill in the test input.' }
    # Only an explicit false goes live.
    $out.preview = (Get-SndText 'preview') -notmatch '^(?i:false|no|0)$'
    $channel = Get-SndText 'channel'
    if ($channel -and $channel -ne 'email') { throw "This step only sends email, and channel is '$channel'. Use the Create ticket once step for tickets." }
    $subject = ((Get-SndText 'subject') -replace '\s+', ' ')
    if (-not $subject) { throw 'Pass a subject for the email.' }
    $body = Get-SndText 'body'
    if (-not $body) { throw 'Pass a body for the email.' }
    $to = @(Get-SndList 'toEmail'); $cc = @(Get-SndList 'cc' | Where-Object { $to -notcontains $_ })
    if (-not $to.Count) { throw 'Pass toEmail: who gets the email.' }
    if ($to.Count + $cc.Count -gt 50) { throw "Postmark sends to at most 50 people per email, and this one has $($to.Count + $cc.Count)." }
    $windowText = Get-SndText 'duplicateMinutes'
    if ($windowText -and $windowText -notmatch '^\d{1,5}$') { throw "duplicateMinutes must be a whole number of minutes (0 turns the check off), not '$windowText'." }
    $window = $(if ($windowText) { [int]$windowText } else { 60 })
    $stream = Get-SndText 'messageStream'; if (-not $stream) { $stream = 'outbound' }

    $token = ([string](Get-PmSecret 'Postmark-ServerToken')).Trim()
    $from = Get-SndText 'fromEmail'; if (-not $from) { $from = ([string](Get-PmSecret 'Postmark-FromEmail')).Trim() }
    $miss = @(); if (-not $token) { $miss += 'Postmark-ServerToken' }; if (-not $from) { $miss += 'Postmark-FromEmail' }
    if ($miss.Count) { throw "Postmark isn't set up. Add to the runner Key Vault: $($miss -join ', ')." }
    $api = ([string](Get-PmSecret 'Postmark-ApiUrl')).Trim().TrimEnd('/'); if (-not $api) { $api = 'https://api.postmarkapp.com' }

    # What marks this result: the same people and the same content (or the caller's deliveryKey) give the same code.
    $what = Get-SndText 'deliveryKey'; if (-not $what) { $what = "$subject`n$body" }
    $sha = [Security.Cryptography.SHA256]::Create()
    try { $hash = $sha.ComputeHash([Text.Encoding]::UTF8.GetBytes("$((@($to + $cc) | ForEach-Object { $_.ToLowerInvariant() } | Sort-Object) -join ',')`n$what")) } finally { $sha.Dispose() }
    $ref = (@($hash[0..7] | ForEach-Object { $_.ToString('x2') })) -join ''

    $isHtml = $body -match '(?i)</?(p|br|div|table|tr|td|ul|ol|li|h[1-6]|span|strong|em|a|html|body)\b[^>]*>'
    $out.email = [ordered]@{ from = $from; to = $to; cc = $cc; subject = $subject; format = $(if ($isHtml) { 'html' } else { 'text' }); stream = $stream }
    $people = $to -join ', '

    $prior = @{ checked = $true; reason = ''; id = '' }
    if ($window -gt 0) {
        $prior = Find-SndEmail ([datetime]::UtcNow.AddMinutes(-$window))
        if (-not $prior.checked) { $null = $warnings.Add("Couldn't check Postmark for an email sent by an earlier run: $($prior.reason)") }
    }
    if ($prior.id) {
        $out.status = 'duplicate'; $out.delivered = (-not $out.preview); $out.emailMessageId = $prior.id
        $out.message = "This same email went to $people in the last $window minutes, so it $(if ($out.preview) { "wouldn't be" } else { "wasn't" }) sent again."
    }
    elseif ($out.preview) {
        $out.status = 'preview'
        $out.message = "Preview: would send one email to $people, '$subject'. Nothing was sent."
    }
    else {
        $mail = [ordered]@{ From = $from; To = ($to -join ','); Subject = $subject; MessageStream = $stream; Metadata = @{ deliverref = $ref } }
        if ($cc.Count) { $mail.Cc = $cc -join ',' }
        if ($isHtml) { $mail.HtmlBody = $body } else { $mail.TextBody = $body }
        $sentAt = [datetime]::UtcNow
        $r = Invoke-SndPostmark POST '/email' $mail
        $id = ''
        if ($r.ok) {
            $code = Get-PmProp $r.reply 'ErrorCode'
            if ($null -ne $code -and [int]$code -ne 0) { throw "Postmark refused the email: $(Get-PmProp $r.reply 'Message')" }
            $id = [string](Get-PmProp $r.reply 'MessageID')
        }
        else {
            # A 4xx sent nothing. After anything else (a timeout, a 5xx) the email may be on its way, so look for it; never resend.
            if ($r.status -ge 400 -and $r.status -lt 500) { throw "Postmark didn't send the email: $($r.reason)" }
            foreach ($wait in @(5, 10, 15)) {
                Start-Sleep -Seconds $wait
                $id = (Find-SndEmail $sentAt.AddMinutes(-1)).id
                if ($id) { break }
            }
            if (-not $id) { $unsure = $true; throw "Postmark didn't confirm the email: $($r.reason)" }
            $null = $warnings.Add("Postmark reported a problem ($($r.reason)), but it has the email, so it was not sent again.")
        }
        $out.status = 'sent'; $out.delivered = $true; $out.emailMessageId = $id
        $out.message = "Sent '$subject' to $people."
    }
}
catch {
    $out.status = 'failed'; $out.delivered = $false
    $out.message = [string]$_.Exception.Message
    if ($unsure) { $out.message += ' It may have been sent. Check Postmark before running this again.' }
}
$out.warnings = @($warnings)
Set-NodeOutput $out
if ($out.status -eq 'failed') { throw $out.message }
