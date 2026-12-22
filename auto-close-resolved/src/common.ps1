# ---------- src/common.ps1: helpers shared by the Auto-Close Resolved steps ----------
# Paste after _shared/psa.ps1 and _shared/psa-tickets.ps1. Every internal note this workflow writes ends with a marker:
#   [auto-close-resolved: <tag>, resolved since <yyyy-MM-ddTHH:mmZ>]
# Tags: "closed" (the final notice is out and the ticket is closing now), "failed". Public notes written before the
# client-visible markers were removed also carry "final notice"; those are still read.
# A later run reads the markers, so the final notice is never sent twice, and a failed close is retried
# without another notice. The client never sees a marker: the final notice passes its own marker
# (Get-AcrPublicMarker) to Add-PsaNote -Marker, which shows the client only an opaque "Ref: xxxxxxxx" line and
# checks the ticket again just before writing, so two runs that overlap send the client one notice. The
# "closed" note also goes through Add-PsaNote -Marker, so a retried close doesn't repeat it.

$AcrMarkerPattern = '\[auto-close-resolved: (?<tag>[^,\]]+), resolved since (?<since>[^\]]+)\]'

function Format-AcrStamp { param($Value) $d = ConvertTo-PsaDate $Value; if ($null -eq $d) { return '' }; return $d.ToString('yyyy-MM-ddTHH:mmZ', [Globalization.CultureInfo]::InvariantCulture) }
function Format-AcrDay { param($Value) $d = ConvertTo-PsaDate $Value; if ($null -eq $d) { return '' }; return $d.ToString('dddd, MMMM d, yyyy', [Globalization.CultureInfo]::GetCultureInfo('en-US')) }
function Get-AcrMarker { param([string]$Tag, $Since) return "[auto-close-resolved: $Tag, resolved since $(Format-AcrStamp $Since)]" }
# The marker for the public final notice. Distinct from the internal ones.
function Get-AcrPublicMarker { param([string]$Tag, $Since) return "auto-close-resolved public: $Tag, resolved since $(Format-AcrStamp $Since)" }
# $true for this workflow's own public final notice (our wording plus the opaque Ref line), so step 1 doesn't
# count it as a person's note.
function Test-AcrOwnPublic { param($n) $t = [string]$n.text; return ((-not $n.internal) -and (-not $n.fromClient) -and $t -match '(?i)(?<![0-9a-z])Ref:\s*[0-9a-f]{8}(?![0-9a-f])' -and $t -match '(?s)^\s*Hello,\s+We marked ticket #') }
# $true for a note a machine added, not a person: HaloPSA's ServiceAI writes hidden notes (outcome "ServiceAI Note",
# text starting with a robot emoji and "AI") under an agent's name seconds after a client replies, and HaloPSA's System
# and Automation add their own actions. Step 1 skips them, so they neither hide a client's reply nor count as activity.
# A technician's own internal note still counts.
function Test-AcrMachineNote {
    param($n)
    if ($n.internal -and ([string]$n.title).Trim() -ieq 'ServiceAI Note') { return $true }
    if ($n.internal -and ([string]$n.text).TrimStart().StartsWith([char]::ConvertFromUtf32(0x1F916) + ' AI ', [StringComparison]::Ordinal)) { return $true }
    return ($PsaState.Conn.Psa -eq 'halopsa' -and ([string](Get-PsaProp $n.raw 'who_type')).Trim() -ne '1' -and ([string](Get-PsaProp $n.raw 'who')).Trim() -in @('System', 'Automation'))
}
function Get-AcrPlural { param([int]$n, [string]$One, [string]$Many) if ($n -eq 1) { return "1 $One" }; return "$n $Many" }

function ConvertTo-AcrHash {
    param($o)
    if ($null -eq $o) { return @{} }
    if ($o -is [System.Collections.IDictionary]) { $h = @{}; foreach ($k in $o.Keys) { $h[[string]$k] = $o[$k] }; return $h }
    $h = @{}; foreach ($p in $o.PSObject.Properties) { $h[$p.Name] = $p.Value }; return $h
}

# Reads what the previous step handed on: @{ settings; found; truncated; plan; skipped; warnings }.
function Read-AcrState {
    $in = Get-NodeInput
    if ($in -is [string]) { $in = $in | ConvertFrom-Json }
    $s = Get-PsaProp $in 'settings'
    if ($null -eq $s) { throw 'This step needs the output of the step before it. Run the workflow from the start.' }
    $settings = ConvertTo-AcrHash $s
    $settings.preview = [bool]$settings.preview
    return @{
        settings  = $settings
        found     = [int](Get-PsaProp $in 'found')
        truncated = [bool](Get-PsaProp $in 'truncated')
        plan      = @(Get-PsaProp $in 'plan' | Where-Object { $null -ne $_ } | ForEach-Object { ConvertTo-AcrHash $_ })
        skipped   = @(Get-PsaProp $in 'skipped' | Where-Object { $null -ne $_ } | ForEach-Object { ConvertTo-AcrHash $_ })
        warnings  = @(Get-PsaProp $in 'warnings' | Where-Object { $null -ne $_ } | ForEach-Object { [string]$_ })
    }
}
# Every warning for the output: the step's own first, then the ones _shared/psa.ps1 recorded in $PsaState.Warnings
# (a priority it couldn't set, a write answered with a redirect), each once and in its own words.
function Get-AcrWarnings {
    param($Own)
    $all = New-Object System.Collections.ArrayList
    foreach ($w in @(@($Own) + @($PsaState.Warnings))) { $t = [string]$w; if ($t -and -not $all.Contains($t)) { $null = $all.Add($t) } }
    return @($all)
}
function Write-AcrState {
    param([hashtable]$State)
    Set-NodeOutput ([ordered]@{ settings = $State.settings; found = $State.found; truncated = $State.truncated; plan = @($State.plan); skipped = @($State.skipped); warnings = @(Get-AcrWarnings $State.warnings) })
}

function Get-AcrTicketLabel { param($p) $l = "#$($p.number)"; if ($p.companyName) { $l += " ($($p.companyName))" }; return $l }

# The client-facing final notice.
function Get-AcrNoticeText {
    param($p)
    $subject = if ($p.summary) { " `"$($p.summary)`"" } else { '' }
    return @(
        'Hello,'
        ''
        "We marked ticket #$($p.number)$subject as resolved $($p.daysResolved) days ago and haven't heard back, so we're closing it now."
        ''
        "If the problem isn't fixed, or you need anything else, just reply to this message or contact us and we'll pick it up again."
    ) -join "`n"
}
# ---------- end src/common.ps1 ----------
