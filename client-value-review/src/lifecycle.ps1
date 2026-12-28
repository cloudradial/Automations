# =====================================================================
#  Endpoint LifeCycle Manager - no-AI workflow step
#  Reviews every managed computer per company against hardware refresh
#  standards and keeps one Planner card per refresh category (Replace,
#  Plan replacement, Upgrade in place, Retain, Needs data, Human review,
#  Virtual machines). Same rules as the Endpoint LifeCycle Manager agent,
#  but deterministic: no model, no turn limit, any AI provider.
#  Run input (all optional): {"companyIds": "1,4,7", "mode": "plan", "pricing": {...}}
#  Secrets (runner Key Vault): CloudRadial-BaseUrl, CloudRadial-PublicKey,
#  CloudRadial-PrivateKey.
# =====================================================================
$ErrorActionPreference = 'Stop'
function Get-Prop { param($o, $n) if ($null -eq $o) { return $null }; if ($o -is [System.Collections.IDictionary]) { if ($o.Contains($n)) { return $o[$n] }; return $null }; $p = $o.PSObject.Properties[$n]; if ($p) { return $p.Value }; return $null }

function Apply-Brand { param([string]$Html, $B) if ([string]::IsNullOrEmpty($Html) -or $null -eq $B) { return $Html }; $map = [ordered]@{ '#001F54' = $B.primary; '#09507B' = $B.secondary; '#1282A2' = $B.accent; '#B3C9D5' = $B.light; '#E8F3F7' = $B.soft; '#B3D7E3' = $B.border }; foreach ($k in $map.Keys) { $val = [string]$map[$k]; if ($val -match '^#[0-9A-Fa-f]{6}$' -and $val -ne $k) { $Html = $Html.Replace($k, $val) } }; return $Html }
function Format-ElmBody { param([string]$Cat, [int]$N, [string]$Top, [string]$Summary, [string]$Html)
    $icon = switch ($Cat) { 'Replace' { 'fa-arrows-rotate' } 'Plan replacement' { 'fa-calendar-days' } 'Upgrade in place' { 'fa-circle-up' } 'Retain' { 'fa-shield-check' } 'Needs data' { 'fa-circle-question' } 'Human review' { 'fa-user-gear' } 'Virtual machines' { 'fa-server' } default { 'fa-laptop' } }
    $badge = if ($Top -eq 'Critical') { "<span style='background:#C2410C;color:#fff;font-size:11px;font-weight:700;letter-spacing:.04em;text-transform:uppercase;padding:3px 8px;border-radius:999px;margin-left:8px;vertical-align:middle;'>Critical</span>" } else { '' }
    $unit = if ($N -eq 1) { 'device' } else { 'devices' }
    $banner = "<div style='background:linear-gradient(135deg,#001F54 0%,#09507B 55%,#1282A2 100%);color:#fff;padding:16px 20px;border-radius:12px;border-left:6px solid #B3C9D5;box-shadow:0 4px 14px rgba(0,31,84,.3);display:flex;align-items:center;gap:16px;flex-wrap:wrap;margin:0 0 12px;'><div style='background:#fff;color:#001F54;border-radius:10px;min-width:64px;padding:8px 10px;text-align:center;'><div style='font-size:26px;font-weight:700;line-height:1;'>$N</div><div style='font-size:11px;text-transform:uppercase;letter-spacing:.04em;'>$unit</div></div><div style='flex:1;min-width:200px;'><div style='font-size:19px;font-weight:600;'><i class='fal $icon' style='color:#B3C9D5;'></i>&nbsp; Endpoint lifecycle: $([System.Net.WebUtility]::HtmlEncode($Cat))$badge</div><div style='font-size:14px;opacity:.9;margin-top:4px;'>$([System.Net.WebUtility]::HtmlEncode($Summary))</div></div></div>"
    $h = $Html -replace '<h4>(.*?)</h4>', "<div style='display:flex;align-items:center;gap:10px;margin:14px 0 6px;padding:8px 12px;background:#E8F3F7;border:1px solid #B3D7E3;border-left:4px solid #B3C9D5;border-radius:10px'><span style='background:#001F54;color:#B3C9D5;width:28px;height:28px;border-radius:8px;display:inline-flex;align-items:center;justify-content:center'><i class='fal fa-list-check'></i></span><span style='font-size:15px;font-weight:600;color:#001F54'>`$1</span></div>"
    $h = $h.Replace('<table>', "<div style='border:1px solid #B3D7E3;border-radius:10px;overflow:hidden;margin:6px 0;'><table style='width:100%;border-collapse:collapse;'>").Replace('</table>', '</table></div>')
    $h = $h.Replace('<th>', "<th style='background:#E8F3F7;color:#001F54;font-weight:700;text-align:left;padding:7px 9px;font-size:12px;'>").Replace('<td>', "<td style='padding:6px 9px;font-size:13px;color:#001F54;border-bottom:1px solid #B3D7E3;'>").Replace('<ul>', "<ul style='margin:6px 0 0 18px;color:#001F54;'>")
    return (Apply-Brand ($banner + $h) $ElmBrand)
}

function Format-ElmCard { param([string]$Cat, [int]$N, [string]$Top, [string]$Summary, [object[]]$Devices, [string]$Open, [string]$Advice, [string]$PriceHtml, [string]$Marker, [string[]]$Tiers)
    $E = { param($s) [System.Net.WebUtility]::HtmlEncode([string]$s) }
    $icon = switch ($Cat) { 'Replace' { 'fa-arrows-rotate' } 'Plan replacement' { 'fa-calendar-days' } 'Upgrade in place' { 'fa-circle-up' } 'Retain' { 'fa-shield-check' } 'Needs data' { 'fa-circle-question' } 'Human review' { 'fa-user-gear' } 'Virtual machines' { 'fa-server' } default { 'fa-laptop' } }
    $c = if ($N -eq 1) { 'computer' } else { 'computers' }
    $title = switch ($Cat) {
        'Replace' { "It's time to replace $N $c" }
        'Plan replacement' { "$N $c to plan replacing next" }
        'Upgrade in place' { "$N $c $(if ($N -eq 1) { 'is' } else { 'are' }) ready for an upgrade" }
        'Retain' { "$N $c worth keeping a little longer" }
        'Needs data' { "We need a few details on $N $(if ($N -eq 1) { 'device' } else { 'devices' })" }
        'Human review' { "$N $(if ($N -eq 1) { 'server needs' } else { 'servers need' }) a technician's review" }
        'Virtual machines' { "$N virtual $(if ($N -eq 1) { 'machine needs' } else { 'machines need' }) attention" }
        default { "$N $c in $Cat" } }
    $badge = if ($Top -eq 'Critical') { "<span style='background:#C2410C;color:#fff;font-size:11px;font-weight:700;letter-spacing:.04em;text-transform:uppercase;padding:3px 8px;border-radius:999px;margin-left:8px;vertical-align:middle;'>Critical</span>" } else { '' }
    $unit = if ($N -eq 1) { 'device' } else { 'devices' }
    $html = "<div style='background:linear-gradient(135deg,#001F54 0%,#09507B 55%,#1282A2 100%);color:#fff;padding:16px 20px;border-radius:12px;border-left:6px solid #B3C9D5;box-shadow:0 4px 14px rgba(0,31,84,.3);display:flex;align-items:center;gap:16px;flex-wrap:wrap;margin:0 0 12px;'><div style='background:#fff;color:#001F54;border-radius:10px;min-width:64px;padding:8px 10px;text-align:center;'><div style='font-size:26px;font-weight:700;line-height:1;'>$N</div><div style='font-size:11px;text-transform:uppercase;letter-spacing:.04em;'>$unit</div></div><div style='flex:1;min-width:200px;'><div style='font-size:19px;font-weight:600;'><i class='fal $icon' style='color:#B3C9D5;'></i>&nbsp; $(& $E $title)$badge</div><div style='font-size:14px;opacity:.9;margin-top:4px;'>$Open</div></div></div>"
    $head = { param($ic, $t) "<div style='display:flex;align-items:center;gap:10px;margin:14px 0 6px;padding:8px 12px;background:#E8F3F7;border:1px solid #B3D7E3;border-left:4px solid #B3C9D5;border-radius:10px;'><span style='background:#001F54;color:#B3C9D5;width:28px;height:28px;border-radius:8px;display:inline-flex;align-items:center;justify-content:center;'><i class='fal $ic'></i></span><span style='font-size:15px;font-weight:600;color:#001F54;'>$t</span></div>" }
    $html += (& $head 'fa-list-check' 'Which devices')
    $k = 0; $trs = foreach ($tr in $Tiers) { foreach ($d in @($Devices | Where-Object { $_.tier -eq $tr })) { $k++; $bg = if ($k % 2) { '#FFFFFF' } else { '#E8F3F7' }
        $pill = if ($tr -eq 'Critical') { "<span style='background:#C2410C;color:#fff;font-size:11px;font-weight:700;padding:2px 7px;border-radius:999px;'>CRITICAL</span>" } else { "<span style='background:#B3C9D5;color:#001F54;font-size:11px;font-weight:700;padding:2px 7px;border-radius:999px;'>$((& $E $tr).ToUpper())</span>" }
        "<tr style='background:$bg;'><td style='padding:6px 9px;font-size:13px;border-bottom:1px solid #B3D7E3;white-space:nowrap;vertical-align:top;'>$pill</td><td style='padding:6px 9px;font-size:13px;color:#001F54;border-bottom:1px solid #B3D7E3;'>$($d.line)</td></tr>" } }
    $html += "<div style='border:1px solid #B3D7E3;border-radius:10px;overflow:hidden;margin:6px 0;'><table style='width:100%;border-collapse:collapse;'><tr><th style='background:#E8F3F7;color:#001F54;font-weight:700;text-align:left;padding:7px 9px;font-size:12px;width:1%;'>Priority</th><th style='background:#E8F3F7;color:#001F54;font-weight:700;text-align:left;padding:7px 9px;font-size:12px;'>Device</th></tr>$($trs -join '')</table></div>"
    if ($PriceHtml) { $p = $PriceHtml -replace '<h4>(.*?)</h4>', '' -replace '<ul>', "<ul style='margin:6px 0 0 18px;color:#001F54;font-size:13px;'>" -replace '<p>', "<p style='font-size:13px;color:#001F54;margin:6px 0 0;'>"; $html += (& $head 'fa-receipt' 'Estimated cost') + $p }
    $html += "<p style='font-size:13px;color:#001F54;margin:12px 0 0;'><b>What we suggest:</b> $Advice</p><p style='font-size:10px;color:#B3C9D5;margin:10px 0 0;'>$Marker</p>"
    return (Apply-Brand $html $ElmBrand)
}
# ---- run input ----
$in = $null; try { $in = Get-NodeInput } catch { }
$t = Get-Prop $in 'trigger'; if ($null -ne $t) { $in = $t }
if ($in -is [string]) { $in = $(if ($in.Trim().StartsWith('{')) { $in | ConvertFrom-Json } else { $null }) }
$CompanyIds = @(@(Get-Prop $in 'companyIds') | ForEach-Object { ([string]$_) -split '[,;\s]+' } | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ } | Select-Object -Unique)
$single = Get-Prop $in 'companyId'; if ($single -and [string]$single -match '^\d+$') { $CompanyIds = @([int]$single) }
$Mode = ([string](Get-Prop $in 'mode')).Trim().ToLowerInvariant(); if ($Mode -ne 'plan') { $Mode = 'apply' }
$Apply = $Mode -eq 'apply'
$ElmBrand = Get-Prop $in 'brand'; if ($ElmBrand -is [string]) { try { $ElmBrand = $ElmBrand | ConvertFrom-Json } catch { $ElmBrand = $null } }
$PlannerCategory = [string](Get-Prop $in 'plannerCategory'); if (-not $PlannerCategory) { $PlannerCategory = 'Efficiency' }
$ProductCategoryId = 7; [int]::TryParse([string](Get-Prop $in 'plannerProductCategoryId'), [ref]$ProductCategoryId) | Out-Null; if ($ProductCategoryId -le 0) { $ProductCategoryId = 7 }
$CloseEmpty = -not ([string](Get-Prop $in 'closeEmptyCards') -match '^(false|no|0)$')
$OnRoadmap = [string](Get-Prop $in 'scheduleOnRoadmap') -match '^(true|yes|1)$'

# ---- secrets ----
function Get-Secret { param([string]$Name) Get-AzKeyVaultSecret -VaultName $env:RUNNER_KV_NAME -Name $Name -AsPlainText -ErrorAction SilentlyContinue }
$BaseUrl = Get-Secret 'CloudRadial-BaseUrl'; $PublicKey = Get-Secret 'CloudRadial-PublicKey'; $PrivateKey = Get-Secret 'CloudRadial-PrivateKey'
$missing = @(@{ n = 'CloudRadial-BaseUrl'; v = $BaseUrl }, @{ n = 'CloudRadial-PublicKey'; v = $PublicKey }, @{ n = 'CloudRadial-PrivateKey'; v = $PrivateKey } | Where-Object { [string]::IsNullOrWhiteSpace($_.v) } | ForEach-Object { $_.n })
if ($missing.Count) { $m = "Please add these secrets to your runner Key Vault and run again: $($missing -join ', ')"; Set-NodeOutput @{ status = 'error'; message = $m }; throw $m }
$BaseUrl = $BaseUrl.TrimEnd('/')
$headers = @{ Authorization = 'Basic ' + [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("${PublicKey}:${PrivateKey}")); Accept = 'application/json' }

$ci = [System.Globalization.CultureInfo]::InvariantCulture
$runDate = (Get-Date).ToUniversalTime()
$today = $runDate.ToString('d MMM yyyy', $ci)

# ---- pricing (optional run input; the MSP's own approved models and labour rate) ----
# "pricing": { "currency": "USD", "hourlyRate": 150, "showPriceToClient": true,
#   "models": { "Windows laptop": { "model": "Dell Latitude 7450", "price": 1450, "cost": 1180 }, "Windows desktop": {...},
#               "Mac laptop": {...}, "Mac desktop": {...}, "Windows": {...}, "Mac": {...} },
#   "parts": { "RAM upgrade": { "price": 120, "cost": 80 }, "SSD upgrade": {...}, "Warranty extension": {...} },
#   "labourHours": { "Upgrade in place": 2, "Retain": 1, "Human review": 2, "Virtual machines": 1, "RAM upgrade": 0.5 } }
# Models price Replace / Plan replacement. Parts and labour hours price Upgrade in place, Retain, Human review and
# Virtual machines (labour only): each device gets the parts its data shows it needs, plus the card's hours per device
# and each part's fitting hours, at hourlyRate.
# Without it, cards carry no prices and existing card prices are left alone.
# Clients see the price unless showPriceToClient is false; the cost (projectUnitCost and the internal note) never shows.
$warnings = New-Object System.Collections.ArrayList
function Get-Number { param($v) $d = 0.0; if ($null -ne $v -and [string]$v -ne '' -and [double]::TryParse([string]$v, [System.Globalization.NumberStyles]::Float, $ci, [ref]$d) -and $d -ge 0) { return $d }; return $null }
$PartNames = @('RAM upgrade', 'SSD upgrade', 'Warranty extension')
$ServiceCategories = @('Upgrade in place', 'Retain', 'Human review', 'Virtual machines')   # priced from parts and labour, not models
$Pricing = $null
$pin = Get-Prop $in 'pricing'
if ($pin -is [string]) { if ($pin.Trim()) { try { $pin = $pin | ConvertFrom-Json } catch { $null = $warnings.Add("The pricing input isn't valid JSON, so no prices were added."); $pin = $null } } else { $pin = $null } }
if ($null -ne $pin) {
    $cur = ([string](Get-Prop $pin 'currency')).Trim().ToUpperInvariant(); if (-not $cur) { $cur = 'USD' }
    $sym = switch ($cur) { { $_ -in @('USD', 'CAD', 'AUD', 'NZD') } { '$' } 'GBP' { [string][char]0x00A3 } 'EUR' { [string][char]0x20AC } default { "$cur " } }
    $Pricing = @{ symbol = $sym; hourlyRate = (Get-Number (Get-Prop $pin 'hourlyRate')); showToClient = ([string](Get-Prop $pin 'showPriceToClient') -notmatch '^(false|no|0)$'); models = @{}; parts = @{}; hours = @{} }
    function Get-Pairs { param($m) if ($m -is [System.Collections.IDictionary]) { @($m.GetEnumerator() | ForEach-Object { @{ k = ([string]$_.Key).Trim(); v = $_.Value } }) } elseif ($null -ne $m) { @($m.PSObject.Properties | ForEach-Object { @{ k = $_.Name.Trim(); v = $_.Value } }) } else { @() } }
    foreach ($p in @(Get-Pairs (Get-Prop $pin 'models'))) {
        $isNum = $null -ne (Get-Number $p.v) -and -not ($p.v -is [System.Collections.IDictionary]) -and -not ($p.v -is [pscustomobject])
        $price = if ($isNum) { Get-Number $p.v } else { Get-Number (Get-Prop $p.v 'price') }
        if ($null -eq $price -or $price -le 0) { $null = $warnings.Add("Pricing for '$($p.k)' has no valid price, so it was ignored."); continue }
        $Pricing.models[$p.k] = @{ model = $(if ($isNum) { '' } else { ([string](Get-Prop $p.v 'model')).Trim() }); price = $price; cost = $(if ($isNum) { $null } else { Get-Number (Get-Prop $p.v 'cost') }) }
    }
    # Parts the workflow can match to a computer from its data (see Get-PartNeeds).
    foreach ($p in @(Get-Pairs (Get-Prop $pin 'parts'))) {
        $known = @($PartNames | Where-Object { $_ -eq $p.k })
        if (-not $known.Count) { $null = $warnings.Add("Part '$($p.k)' can't be matched to computers yet (use $($PartNames -join ', ')), so it was ignored."); continue }
        $isNum = $null -ne (Get-Number $p.v) -and -not ($p.v -is [System.Collections.IDictionary]) -and -not ($p.v -is [pscustomobject])
        $price = if ($isNum) { Get-Number $p.v } else { Get-Number (Get-Prop $p.v 'price') }
        if ($null -eq $price -or $price -le 0) { $null = $warnings.Add("Part '$($p.k)' has no valid price, so it was ignored."); continue }
        $Pricing.parts[$known[0]] = @{ price = $price; cost = $(if ($isNum) { $null } else { Get-Number (Get-Prop $p.v 'cost') }) }
    }
    # Labour hours: per device for a card, or per fitting for a part.
    foreach ($p in @(Get-Pairs (Get-Prop $pin 'labourHours'))) {
        $known = @(@($ServiceCategories) + @($PartNames) | Where-Object { $_ -eq $p.k })
        $h = Get-Number $p.v
        if (-not $known.Count) { $null = $warnings.Add("Labor hours for '$($p.k)' were ignored (use a card name - $($ServiceCategories -join ', ') - or a part name)."); continue }
        if ($null -eq $h -or $h -le 0) { $null = $warnings.Add("Labor hours for '$($p.k)' aren't a positive number, so they were ignored."); continue }
        $Pricing.hours[$known[0]] = $h
    }
    if ($Pricing.hours.Count -and $null -eq $Pricing.hourlyRate) { $null = $warnings.Add('Labor hours are set but hourlyRate is not, so labor was not priced.') }
    if (-not $Pricing.models.Count -and -not $Pricing.parts.Count -and $null -eq $Pricing.hourlyRate) { $null = $warnings.Add('The pricing input has no models, parts or hourlyRate, so no prices were added.'); $Pricing = $null }
}
function Format-Money { param([double]$v) $Pricing.symbol + $v.ToString($(if ($v -eq [math]::Floor($v)) { 'N0' } else { 'N2' }), $ci) }
$SubjectPrefix = 'Endpoint Hardware Refresh - '
$Categories = @('Replace', 'Plan replacement', 'Upgrade in place', 'Retain', 'Needs data', 'Human review', 'Virtual machines')
$PriorityInt = @{ Critical = 1; High = 1; Medium = 0; Low = -1 }   # Planner has no Critical: stored as High
$TierRank = @{ Critical = 3; High = 2; Medium = 1; Low = 0 }
$TierOrder = @('Critical', 'High', 'Medium', 'Low')
$Recommend = @{
    'Replace'          = 'Replace these computers. They are too old, run an operating system that no longer gets security updates, or are below the minimum specification.'
    'Plan replacement' = 'Plan to replace these computers in the next budget cycle, and extend warranties or upgrade parts to bridge the gap.'
    'Upgrade in place' = 'Upgrade these computers to Windows 11 in place. The hardware is capable, so no replacement is needed.'
    'Retain'           = 'Keep these computers, but extend the warranty or make a targeted upgrade where noted.'
    'Needs data'       = 'Confirm the age, warranty and operating system for these computers so they can be placed in a refresh category next time.'
    'Human review'     = 'Have a technician review these servers and decide the right next step for each one.'
    'Virtual machines' = 'Upgrade the guest operating system or adjust the assigned resources on these virtual machines. No hardware refresh is needed.'
}
$Opening = @{
    'Replace' = 'due for replacement'; 'Plan replacement' = 'approaching the end of the refresh cycle'; 'Upgrade in place' = 'ready for an in-place Windows 11 upgrade'
    'Retain' = 'worth keeping with a small fix'; 'Needs data' = 'missing the details needed for a refresh decision'; 'Human review' = 'servers that need a technician''s review'
    'Virtual machines' = 'virtual machines that need attention'
}
$RoadmapQuarter = @{ Critical = 1; High = 1; Medium = 2; Low = 3 }

# ---- shared: begin (Weekly Fleet Audit embeds everything down to "shared: end"; it needs $BaseUrl, $headers, $ci, $runDate, Get-Prop) ----
function Invoke-CrApi {
    param([string]$Path, [string]$Method = 'GET', $Body, [string]$ContentType = 'application/json')
    $url = if ($Path -match '^https?://') { $Path } else { "$BaseUrl$Path" }
    for ($i = 1; $i -le 6; $i++) {
        try {
            $a = @{ Uri = $url; Method = $Method; Headers = $headers; ContentType = $ContentType }
            # Non-ASCII (curly apostrophes in Mac names, currency symbols) is sent as \u escapes, so the body's text encoding can't garble it.
            if ($null -ne $Body) { $a.Body = $(if ($Body -is [string]) { $Body } else { ConvertTo-Json -InputObject $Body -Depth 12 -EscapeHandling EscapeNonAscii }) }
            return Invoke-RestMethod @a
        }
        catch {
            $code = 0; try { $code = [int]$_.Exception.Response.StatusCode } catch { }
            $msg = [string]$_.Exception.Message
            $transient = (-not $code -and $msg -match 'SSL connection|could not be established|No such host|actively refused|forcibly closed|error occurred while sending|timed out|TaskCanceled')
            if (($code -eq 429 -or ($Method -eq 'GET' -and $code -ge 500) -or $transient) -and $i -lt 6) { Start-Sleep -Seconds ([Math]::Min(30, [Math]::Pow(2, $i))); continue }
            $detail = $(if ($_.ErrorDetails -and $_.ErrorDetails.Message) { $_.ErrorDetails.Message } else { $msg })
            throw "CloudRadial $Method $Path failed$(if ($code) { " (HTTP $code)" }): $detail"
        }
    }
}
function Get-CrAll {
    # OData lists stop at 200 rows with no nextLink, so page with $top/$skip.
    param([string]$Path)
    $rows = New-Object System.Collections.ArrayList; $skip = 0; $page = 200
    for ($n = 0; $n -lt 500; $n++) {
        $sep = if ($Path -match '\?') { '&' } else { '?' }
        $resp = Invoke-CrApi -Path "$Path$sep`$top=$page&`$skip=$skip"
        $batch = @(); $v = $(if ($null -ne $resp) { $resp.PSObject.Properties['value'] } else { $null })
        if ($v -and $null -ne $v.Value) { $batch = @($v.Value) } elseif ($resp -is [array]) { $batch = @($resp) }
        foreach ($r in $batch) { $null = $rows.Add($r) }
        if ($batch.Count -lt $page) { break }
        $skip += $page
    }
    return @($rows)
}
function Enc { param($t) [System.Net.WebUtility]::HtmlEncode([string]$t) }
function Parse-Date { param($v) $d = [datetime]::MinValue; if ($null -ne $v -and [string]$v -and [datetime]::TryParse([string]$v, $ci, [System.Globalization.DateTimeStyles]::AdjustToUniversal, [ref]$d)) { if ($d.Year -gt 1900) { return $d } }; return $null }
function Friendly { param([datetime]$d) $d.ToString('d MMM yyyy', $ci) }
# A card is in Planner's Completed column when its status is Completed, or when someone marked it done in the portal,
# which sets currentlyInstalled and leaves status alone.
function Test-Completed { param($card) $s = [string](Get-Prop $card 'status'); return ($s -eq '40' -or $s -match '(?i)^completed$' -or [string](Get-Prop $card 'currentlyInstalled') -eq 'True') }

# ---- rules (identical to the agent's decision tracks) ----
function Get-Age { param($ep)
    foreach ($f in @('manufacturedDate', 'biosDate', 'cpuDate')) { $d = Parse-Date (Get-Prop $ep $f); if ($d) { return @{ years = [math]::Round(($runDate - $d).TotalDays / 365.25, 1); estimated = ($f -ne 'manufacturedDate') } } }
    return $null
}
function Get-Warranty { param($ep)
    $d = Parse-Date (Get-Prop $ep 'expirationDate')
    if (-not $d) { return @{ status = 'unknown'; date = $null } }
    if ($d -lt $runDate) { return @{ status = 'expired'; date = $d } }
    if ($d -le $runDate.AddDays(90)) { return @{ status = 'expiring'; date = $d } }
    return @{ status = 'active'; date = $d }
}
function Get-OsType { param([string]$os) if ($os -match '(?i)windows') { 'windows' } elseif ($os -match '(?i)mac\s?os|os x') { 'macos' } else { 'other' } }
function Get-MacMajor { param([string]$os) if ($os -match '(?i)mac\s?os[^\d]*(\d+)') { [int]$Matches[1] } else { $null } }
function Get-OsSupport { param([string]$os, [string]$type)
    if ($type -eq 'windows') { if ($os -match '(?i)windows\s*11') { return 'supported' }; if ($os -match '(?i)windows\s*(10|8|7|xp|vista)') { return 'unsupported' }; return 'unknown' }
    if ($type -eq 'macos') { $m = Get-MacMajor $os; if ($null -eq $m) { return 'unknown' }; if ($m -ge 14) { return 'supported' }; return 'unsupported' }
    return 'unknown'
}
function Get-RamGb { param($ep) $b = 0.0; if ([double]::TryParse([string](Get-Prop $ep 'memory'), [System.Globalization.NumberStyles]::Float, $ci, [ref]$b) -and $b -gt 0) { [math]::Round($b / 1073741824, 1) } else { $null } }
function Get-Tier { param([string]$mode, $age, [string]$war, [string]$sup, [string]$type, $macMajor, $ram)
    if ($mode -eq 'vm') { if ($sup -eq 'unsupported' -or ($null -ne $ram -and $ram -lt 4)) { return 'High' }; return 'Low' }
    $hardEol = ($type -eq 'windows' -and $sup -eq 'unsupported') -or ($type -eq 'macos' -and $null -ne $macMajor -and $macMajor -le 12)
    if (($null -ne $age -and $age -ge 7) -or $hardEol -or ($null -ne $ram -and $ram -lt 4)) { return 'Critical' }
    if (($null -ne $age -and $age -ge 5) -or $war -eq 'expired' -or $sup -eq 'unsupported') { return 'High' }
    if (($null -ne $age -and $age -ge 4.5) -or $war -eq 'expiring') { return 'Medium' }
    return 'Low'
}
function Get-Assessment { param($ep)
    $name = [string](Get-Prop $ep 'name'); $os = [string](Get-Prop $ep 'os')
    $type = Get-OsType $os
    if ($type -eq 'other') { return @{ excluded = $true } }
    $ageO = Get-Age $ep; $age = if ($ageO) { $ageO.years } else { $null }
    $war = Get-Warranty $ep; $sup = Get-OsSupport $os $type; $mac = if ($type -eq 'macos') { Get-MacMajor $os } else { $null }
    # Positive-only Win11 signal. The API reports 'Ready' (and 'NotReady'), so match whole words and reject any 'not'.
    $ram = Get-RamGb $ep; $w11r = [string](Get-Prop $ep 'windows11Readiness'); $w11 = ($w11r -match '(?i)\b(installed|capable|ready)\b') -and ($w11r -notmatch '(?i)not')
    $mk = ([string](Get-Prop $ep 'manufacturer')).Trim(); $md = ([string](Get-Prop $ep 'model')).Trim(); $sn = ([string](Get-Prop $ep 'serialNumber')).Trim()
    $ident = (@($mk, $md) | Where-Object { $_ }) -join ' '; if ($sn) { $ident = $(if ($ident) { "$ident, serial $sn" } else { "serial $sn" }) }
    $lead = "<strong>$(Enc $name)</strong>$(if ($ident) { " ($(Enc $ident))" })"
    $ageTxt = if ($null -eq $age) { 'has no age on file' } elseif ($ageO.estimated) { "is about $age years old (estimated)" } else { "is about $age years old" }
    $warTxt = switch ($war.status) { 'expired' { "and its warranty expired on $(Friendly $war.date)" } 'expiring' { "and its warranty ends on $(Friendly $war.date)" } 'active' { "and is under warranty until $(Friendly $war.date)" } default { 'and has no warranty date on file' } }
    $osTxt = if (-not $os) { '' } else { " It is running $(Enc $os)$(switch ($sup) { 'supported' { ', which is supported' } 'unsupported' { ', which no longer gets security updates' } default { '' } })." }

    if ([bool](Get-Prop $ep 'isServer')) {
        return @{ flagged = $true; category = 'Human review'; tier = (Get-Tier 'std' $age $war.status $sup $type $mac $ram); line = "$lead $ageTxt $warTxt.$osTxt A technician should review this server and decide the next step." }
    }
    if ([bool](Get-Prop $ep 'isVirtual')) {
        $act = if ($sup -eq 'unsupported') { 'upgrade or rebuild the guest operating system onto Windows 11' } elseif ($null -ne $ram -and $ram -lt 4) { 'increase its assigned memory' } elseif ($null -ne $ram -and $ram -lt 8) { 'review and tune its assigned resources' } else { $null }
        if (-not $act) { return @{ flagged = $false } }   # healthy VM - not carded; unknown memory is not low
        return @{ flagged = $true; category = 'Virtual machines'; tier = (Get-Tier 'vm' $age $war.status $sup $type $mac $ram); line = "$lead is a virtual machine running $(if ($os) { Enc $os } else { 'an unknown operating system' }). Recommended action: $act." }
    }
    $rec = if (($null -ne $age -and $age -ge 5) -or ($sup -eq 'unsupported' -and -not $w11) -or ($null -ne $ram -and $ram -lt 4)) { 'Replace' }
        elseif ($sup -eq 'unsupported' -and $w11) { 'Upgrade in place' }
        elseif ($null -ne $age -and $age -ge 3) { 'Plan replacement' }
        elseif ($null -ne $age) { 'Retain' }
        elseif ($war.status -eq 'unknown' -and $sup -eq 'unknown') { 'Needs data' }
        else { 'Retain' }
    $flag = switch ($rec) { 'Retain' { ($war.status -in @('expired', 'expiring')) -or ($null -ne $ram -and $ram -lt 8) } default { $true } }
    if (-not $flag) { return @{ flagged = $false } }
    $act = switch ($rec) {
        'Replace' { 'replace this computer' }; 'Upgrade in place' { 'upgrade it to Windows 11 in place; the hardware is capable' }
        'Plan replacement' { 'plan its replacement this cycle, and extend the warranty or upgrade parts as a bridge' }
        'Retain' { 'extend the warranty or make a targeted upgrade' }; 'Needs data' { 'confirm its age, warranty and operating system so it can be placed next time' }
    }
    return @{ flagged = $true; category = $rec; tier = (Get-Tier 'std' $age $war.status $sup $type $mac $ram); line = "$lead $ageTxt $warTxt.$osTxt Recommended action: $act." }
}
# ---- shared: end ----

function Get-Summary { param([string]$category, [int]$n, [string]$top, $tierCounts)
    $noun = if ($category -eq 'Human review') { if ($n -eq 1) { 'server needs' } else { 'servers need' } } elseif ($category -eq 'Virtual machines') { if ($n -eq 1) { 'virtual machine needs' } else { 'virtual machines need' } } else { if ($n -eq 1) { 'computer is' } else { 'computers are' } }
    $what = switch ($category) {
        'Replace' { "$n $noun due for replacement" }; 'Plan replacement' { "$n $noun approaching the end of the refresh cycle" }
        'Upgrade in place' { "$n $noun ready for an in-place Windows 11 upgrade" }; 'Retain' { "$n $noun worth keeping with a warranty extension or small upgrade" }
        'Needs data' { "$n $noun missing the age, warranty or operating system details needed for a decision" }
        'Human review' { "$n $noun a technician's review" }; 'Virtual machines' { "$n $noun an operating system upgrade or resource change" }
    }
    $s = "$what."
    if ($top -eq 'Critical') { $s = "Critical: $s" }
    return $s
}

# ---- pricing helpers ----
# Windows or Mac, laptop or desktop: from the Mac model name, then the enclosure (name or SMBIOS chassis code), then a battery.
function Get-DeviceType { param($ep)
    $isMac = (Get-OsType ([string](Get-Prop $ep 'os'))) -eq 'macos'
    $enc = ([string](Get-Prop $ep 'enclosure')).Trim(); $md = [string](Get-Prop $ep 'model')
    $form = $null
    if ($isMac) { if ($md -match '(?i)macbook') { $form = 'laptop' } elseif ($md -match '(?i)imac|mac\s?mini|mac\s?studio|mac\s?pro') { $form = 'desktop' } }
    if (-not $form -and $enc) {
        if ($enc -match '(?i)laptop|notebook|portable|convertible|detachable|tablet|hand\s?held') { $form = 'laptop' }
        elseif ($enc -match '(?i)desktop|tower|mini|all.in.one|lunch\s?box|space.saving|pizza|stick') { $form = 'desktop' }
        elseif ($enc -match '^\d+$') { if ([int]$enc -in @(8, 9, 10, 11, 12, 14, 18, 21, 30, 31, 32)) { $form = 'laptop' } elseif ([int]$enc -in @(3, 4, 5, 6, 7, 13, 15, 16, 24, 34, 35, 36)) { $form = 'desktop' } }
    }
    if (-not $form) { $b = Get-Prop $ep 'batteryInfo'; if ($null -ne $b -and (ConvertTo-Json -InputObject $b -Compress -Depth 4) -notmatch '^(\[\]|\{\}|null|""|\[null\])$') { $form = 'laptop' } }
    $base = if ($isMac) { 'Mac' } else { 'Windows' }
    return @{ base = $base; type = $(if ($form) { "$base $form" } else { '' }) }
}
# Replace / Plan replacement: the approved model for each device's type, times the number of devices.
function Get-ReplacementEstimate { param($devices)
    $groups = [ordered]@{}; $missing = [ordered]@{}
    foreach ($d in $devices) {
        $key = $null
        if ($d.deviceType.type -and $Pricing.models.ContainsKey($d.deviceType.type)) { $key = $d.deviceType.type } elseif ($Pricing.models.ContainsKey($d.deviceType.base)) { $key = $d.deviceType.base }
        if ($key) { $groups[$key] = 1 + [int]$groups[$key] } else { $label = $(if ($d.deviceType.type) { $d.deviceType.type } else { "$($d.deviceType.base) (laptop or desktop not recorded)" }); $missing[$label] = 1 + [int]$missing[$label] }
    }
    $lines = New-Object System.Collections.ArrayList; $total = 0.0; $cost = 0.0; $costKnown = $true; $priced = 0
    foreach ($g in $groups.GetEnumerator()) {
        $mo = $Pricing.models[$g.Key]; $n = [int]$g.Value; $sub = $n * $mo.price; $total += $sub; $priced += $n
        if ($null -eq $mo.cost) { $costKnown = $false } else { $cost += $n * $mo.cost }
        $null = $lines.Add("$n $([char]0x00D7) $(if ($mo.model) { "$(Enc $mo.model) ($(Enc $g.Key))" } else { Enc $g.Key }) at $(Format-Money $mo.price) = $(Format-Money $sub)")
    }
    foreach ($g in $missing.GetEnumerator()) { $null = $lines.Add("$($g.Value) $([char]0x00D7) $(Enc $g.Key): no approved model is set for this type, so it isn't in the estimate") }
    return @{ total = [math]::Round($total, 2); cost = $(if ($priced -and $costKnown) { [math]::Round($cost, 2) } else { $null }); priced = $priced; unpriced = ($devices.Count - $priced); lines = @($lines) }
}
# Upgrade in place, Retain, Human review: the parts a device's data shows it needs. Virtual machines have no hardware to buy.
# Live data: isSSD is false on every endpoint of a company that doesn't collect it, so it's trusted only where some endpoint
# reports true. Nominal 8 GB machines report about 7.8 GB (reserved memory), so the RAM line is below 7.5 GB.
function Get-PartNeeds { param($ep, [string]$cat, [bool]$ssdCollected)
    $needs = New-Object System.Collections.ArrayList
    if ($cat -notin @('Upgrade in place', 'Retain', 'Human review')) { return @($needs) }
    $ram = Get-RamGb $ep; if ($null -ne $ram -and $ram -lt 7.5) { $null = $needs.Add('RAM upgrade') }   # unknown memory is not low
    if ($ssdCollected -and [string](Get-Prop $ep 'isSSD') -eq 'False') { $null = $needs.Add('SSD upgrade') }
    if ((Get-Warranty $ep).status -in @('expired', 'expiring')) { $null = $needs.Add('Warranty extension') }
    return @($needs)
}
function Format-Hours { param([double]$h) "$($h.ToString('0.##', $ci)) $(if ($h -eq 1) { 'hour' } else { 'hours' })" }
# Service cards: each device's needed parts at the catalog price, plus the card's hours per device and each part's fitting hours.
function Get-ServiceEstimate { param($devices, [string]$cat)
    $partCounts = [ordered]@{}; $missing = [ordered]@{}; $hours = 0.0
    $perDevice = if ($Pricing.hours.ContainsKey($cat)) { $Pricing.hours[$cat] } else { 0.0 }
    foreach ($d in $devices) {
        $hours += $perDevice
        foreach ($need in @($d.needs)) {
            if ($Pricing.parts.ContainsKey($need)) { $partCounts[$need] = 1 + [int]$partCounts[$need]; if ($Pricing.hours.ContainsKey($need)) { $hours += $Pricing.hours[$need] } }
            else { $missing[$need] = 1 + [int]$missing[$need] }
        }
    }
    $lines = New-Object System.Collections.ArrayList; $total = 0.0; $cost = 0.0; $costKnown = $true; $partsTotal = 0
    foreach ($g in $partCounts.GetEnumerator()) {
        $pt = $Pricing.parts[$g.Key]; $n = [int]$g.Value; $sub = $n * $pt.price; $total += $sub; $partsTotal += $n
        if ($null -eq $pt.cost) { $costKnown = $false } else { $cost += $n * $pt.cost }
        $null = $lines.Add("$n $([char]0x00D7) $(Enc $g.Key) at $(Format-Money $pt.price) = $(Format-Money $sub)")
    }
    foreach ($g in $missing.GetEnumerator()) { $null = $lines.Add("$($g.Value) $([char]0x00D7) $(Enc $g.Key) needed: no price is set for this part, so it isn't in the estimate") }
    $labour = $null
    if ($hours -gt 0 -and $null -ne $Pricing.hourlyRate) { $labour = [math]::Round($hours * $Pricing.hourlyRate, 2); $total += $labour; $null = $lines.Add("Labor: $(Format-Hours $hours) at $(Format-Money $Pricing.hourlyRate) an hour = $(Format-Money $labour)") }
    return @{ total = [math]::Round($total, 2); cost = $(if ($partsTotal -and $costKnown) { [math]::Round($cost, 2) } else { $null }); parts = $partsTotal; labour = $labour; lines = @($lines) }
}
# Fallback when nothing on a service card can be priced: say how labour, parts and licenses will be quoted.
function Get-LabourNote { param([string]$cat)
    $what = switch ($cat) { 'Human review' { 'server' } 'Virtual machines' { 'virtual machine' } default { 'computer' } }
    if ($null -ne $Pricing.hourlyRate) { return "Labor is billed at $(Format-Money $Pricing.hourlyRate) an hour. Parts, software and licenses will be quoted once a technician has checked each $what." }
    return "Labor, parts, software and licenses will be quoted once a technician has checked each $what."
}

# ---- 1. read endpoints and sort them into categories ----
$filter = if ($CompanyIds.Count) { '?$filter=' + (($CompanyIds | ForEach-Object { "companyId eq $_" }) -join ' or ') } else { '' }
$endpoints = Get-CrAll "/v2/odata/endpoint$filter"
# The endpoint list still returns deleted endpoints of deleted companies (no deleted flag in the API);
# card writes for those fail with "Company not found", so skip any company not in the company list.
$knownCompanies = $null
try { $knownCompanies = New-Object System.Collections.Generic.HashSet[int]; foreach ($co in @(Get-CrAll '/v2/odata/company?$select=companyId')) { $null = $knownCompanies.Add([int](Get-Prop $co 'companyId')) } }
catch { $knownCompanies = $null }   # can't list companies: carry on without the check
if ($null -ne $knownCompanies -and $knownCompanies.Count -eq 0) { $knownCompanies = $null }
$counts = [ordered]@{ evaluated = 0; flaggedEndpoints = 0; excludedNonComputer = 0; skippedHealthy = 0; orphanedEndpoints = 0; companiesProcessed = 0; cardsCreated = 0; cardsUpdated = 0; cardsCompleted = 0; cardsSkipped = 0; errors = 0 }
$buckets = @{}; $evaluatedBy = @{}; $companiesInScope = New-Object System.Collections.Generic.HashSet[int]; $orphanedBy = @{}
$ssdCompanies = New-Object System.Collections.Generic.HashSet[int]   # companies whose endpoints report isSSD at all
foreach ($ep in $endpoints) { if ([string](Get-Prop $ep 'isSSD') -eq 'True') { $null = $ssdCompanies.Add([int](Get-Prop $ep 'companyId')) } }
foreach ($ep in $endpoints) {
    $cid = [int](Get-Prop $ep 'companyId')
    if ($CompanyIds.Count -and $CompanyIds -notcontains $cid) { continue }
    if ($null -ne $knownCompanies -and -not $knownCompanies.Contains($cid)) { $counts.orphanedEndpoints++; $orphanedBy[$cid] = 1 + [int]$orphanedBy[$cid]; continue }
    # Every key present: the runner runs in strict mode, where reading a missing key throws.
    $found = Get-Assessment $ep
    $a = @{ excluded = $false; flagged = $false; category = $null; tier = $null; line = $null; deviceType = $null; needs = @() }
    foreach ($k in @($found.Keys)) { $a[$k] = $found[$k] }
    if ($a.flagged -and $null -ne $Pricing) { $a.deviceType = Get-DeviceType $ep; $a.needs = @(Get-PartNeeds $ep $a.category $ssdCompanies.Contains($cid)) }
    if ($a.excluded) { $counts.excludedNonComputer++; continue }
    $null = $companiesInScope.Add($cid)
    $counts.evaluated++; $evaluatedBy[$cid] = 1 + [int]$evaluatedBy[$cid]
    if (-not $a.flagged) { $counts.skippedHealthy++; continue }
    $counts.flaggedEndpoints++
    if (-not $buckets.ContainsKey($cid)) { $buckets[$cid] = @{} }
    if (-not $buckets[$cid].ContainsKey($a.category)) { $buckets[$cid][$a.category] = New-Object System.Collections.ArrayList }
    $null = $buckets[$cid][$a.category].Add($a)
}
foreach ($c in $CompanyIds) { if ($null -eq $knownCompanies -or $knownCompanies.Contains($c)) { $null = $companiesInScope.Add($c) } elseif (-not $orphanedBy.ContainsKey($c)) { $orphanedBy[$c] = 0 } }   # a named company with no computers still gets its old cards closed

# ---- 2. one card per company and category ----
$results = New-Object System.Collections.ArrayList
function Add-Result { param($cid, $cat, $prio, $action, $prodId, $n, $note, $estimate = $null, $breakdown = $null) $null = $results.Add([ordered]@{ companyId = [string]$cid; category = $cat; priority = $prio; action = $action; productId = [string]$prodId; deviceCount = $n; note = $note; estimatedPrice = $estimate; priceBreakdown = $breakdown })
    if ($null -ne $estimate) { $state.estimatedTotal += $estimate } }   # only cards that were written (or would be, in plan mode)
# Run-wide totals live in one table: the runner runs this script in a child scope, where $script: variables are not ours.
$state = @{ estimatedTotal = 0.0; optionalDropped = $false }
function Send-Patch { param($id, $fields)
    $ops = @($fields.GetEnumerator() | ForEach-Object { @{ op = 'replace'; path = "/$($_.Key)"; value = $_.Value } })
    try { $null = Invoke-CrApi -Path "/v2/product/$id" -Method PATCH -Body $ops -ContentType 'application/json-patch+json' }
    catch {
        # Older portals may not take notes or the roadmap fields - write the card without them.
        $core = @($ops | Where-Object { $_.path -notin @('/notes', '/productType', '/scheduledQuarter', '/quarterOffset') })
        if ($core.Count -eq $ops.Count) { throw }
        $null = Invoke-CrApi -Path "/v2/product/$id" -Method PATCH -Body $core -ContentType 'application/json-patch+json'
        $state.optionalDropped = $true
    }
}
foreach ($oc in @($orphanedBy.Keys | Sort-Object)) { Add-Result $oc '' '' 'skipped' '' $orphanedBy[$oc] "Company $oc has been deleted, so its $(if ($orphanedBy[$oc] -eq 1) { 'leftover endpoint was' } else { "$($orphanedBy[$oc]) leftover endpoints were" }) skipped and no cards were written." }

foreach ($cid in @($companiesInScope | Sort-Object)) {
    $counts.companiesProcessed++
    $existing = @()
    try { $existing = Get-CrAll "/v2/odata/product?`$filter=companyId eq $cid" } catch { $counts.errors++; Add-Result $cid '' '' 'error' '' 0 "Couldn't read this company's Planner cards: $($_.Exception.Message)"; continue }
    $byCat = @{}
    foreach ($cat in $Categories) {
        $marker = "Refresh Plan Card: company $cid / $cat"
        $card = @($existing | Where-Object { ([string](Get-Prop $_ 'subject')).Trim() -eq "$SubjectPrefix$cat" -or ([string](Get-Prop $_ 'body')).Contains($marker) } | Select-Object -First 1)
        if ($card.Count) { $byCat[$cat] = $card[0] }
    }
    $mine = if ($buckets.ContainsKey($cid)) { $buckets[$cid] } else { @{} }

    foreach ($cat in $Categories) {
        $card = $byCat[$cat]; $devices = @(if ($mine.ContainsKey($cat)) { $mine[$cat] })
        $marker = "Refresh Plan Card: company $cid / $cat"
        try {
            if ($devices.Count -eq 0) {
                # Empty category: close this card (it reopens when devices return).
                if ($null -eq $card) { continue }
                if (Test-Completed $card) { $counts.cardsSkipped++; Add-Result $cid $cat '' 'skipped' (Get-Prop $card 'productId') 0 'Already closed; no computers in this category.'; continue }
                if (-not $CloseEmpty) { continue }
                # Write first, then count: a failed write is reported only as an error.
                # Clients see a price once a card is Completed, so hide it; the stored price and cost stay for the MSP.
                if ($Apply) { Send-Patch (Get-Prop $card 'productId') @{ status = 40; isShowPrice = $false; body = "<p>No computers need action in this category as of $today.</p><p><em>$marker</em></p>"; notes = "Internal: company $cid. $([int]$evaluatedBy[$cid]) computers evaluated on $today; none in $cat, so this card was closed. Marker: $marker." } }
                $counts.cardsCompleted++
                Add-Result $cid $cat '' 'completed' (Get-Prop $card 'productId') 0 "No computers need action in this category any more, so the card $(if ($Apply) { 'was' } else { 'would be' }) marked Completed."
                continue
            }
            $top = ($devices | Sort-Object { $TierRank[$_.tier] } -Descending | Select-Object -First 1).tier
            $tierCounts = [ordered]@{}; foreach ($tr in $TierOrder) { $k = @($devices | Where-Object { $_.tier -eq $tr }).Count; if ($k) { $tierCounts[$tr] = $k } }
            $tierText = (@($tierCounts.GetEnumerator() | ForEach-Object { "$($_.Value) $($_.Key)" })) -join ', '
            $n = $devices.Count
            $sb = New-Object System.Text.StringBuilder
            $plural = $n -ne 1
            $openLine = switch ($cat) {
                'Human review' { "This company has $(if ($plural) { "$n servers that need" } else { 'one server that needs' }) a technician's review." }
                'Virtual machines' { "This company has $(if ($plural) { "$n virtual machines that need" } else { 'one virtual machine that needs' }) attention." }
                default { "$(if ($plural) { "$n computers at this company are" } else { 'One computer at this company is' }) $($Opening[$cat])." }
            }
            $null = $sb.Append("<p>$openLine</p>")
            $null = $sb.Append("<h4>What we recommend</h4><p>$($Recommend[$cat])</p>")
            foreach ($tr in $TierOrder) {
                $inTier = @($devices | Where-Object { $_.tier -eq $tr }); if (-not $inTier.Count) { continue }
                $null = $sb.Append("<h4>$tr</h4><ul>"); foreach ($d in $inTier) { $null = $sb.Append("<li>$($d.line)</li>") }; $null = $sb.Append('</ul>')
            }
            # Pricing: replacement cards from the approved models; service cards from parts and labour hours, else the labour note.
            $priceFields = $null; $priceHtml = ''; $priceNote = ''; $estimate = $null; $breakdown = $null
            if ($null -ne $Pricing -and $cat -ne 'Needs data') {
                if ($cat -in @('Replace', 'Plan replacement')) {
                    if ($Pricing.models.Count) {
                        $est = Get-ReplacementEstimate $devices; $estimate = $est.total
                        $breakdown = @($est.lines | ForEach-Object { [System.Net.WebUtility]::HtmlDecode($_) })   # plain text for the run output, so plan runs show it
                        $priceFields = [ordered]@{ projectUnits = $(if ($est.total -gt 0) { 1 } else { 0 }); projectUnitPrice = $est.total; isShowPrice = $Pricing.showToClient }
                        if ($null -ne $est.cost) { $priceFields.projectUnitCost = $est.cost }
                        $totalTxt = if ($est.priced) { "Estimated replacement cost: $(Format-Money $est.total) for $($est.priced) $(if ($est.priced -eq 1) { 'computer' } else { 'computers' })$(if ($est.unpriced) { ", with $($est.unpriced) not priced" })." } else { 'No approved model is set for these computers yet, so there is no estimate.' }
                        $priceHtml = '<h4>Estimated cost</h4><ul>' + (($est.lines | ForEach-Object { "<li>$_</li>" }) -join '') + "</ul><p>$totalTxt</p>"
                        $priceNote = " $totalTxt$(if ($null -ne $est.cost) { " Our cost: $(Format-Money $est.cost)." }) Breakdown: $($est.lines -join '; ')."
                    }
                }
                else {
                    $est = Get-ServiceEstimate $devices $cat
                    if ($est.total -gt 0) {
                        $estimate = $est.total
                        $breakdown = @($est.lines | ForEach-Object { [System.Net.WebUtility]::HtmlDecode($_) })
                        $priceFields = [ordered]@{ projectUnits = 1; projectUnitPrice = $est.total; isShowPrice = $Pricing.showToClient }
                        if ($null -ne $est.cost) { $priceFields.projectUnitCost = $est.cost }
                        $what = switch ($cat) { 'Human review' { 'server' } 'Virtual machines' { 'virtual machine' } default { 'computer' } }
                        $extra = if ($null -eq $est.labour -and $null -ne $Pricing.hourlyRate) { " Labor is billed at $(Format-Money $Pricing.hourlyRate) an hour on top." } elseif ($null -eq $est.labour) { ' Labour is quoted separately.' } else { '' }
                        $totalTxt = "Estimated cost: $(Format-Money $est.total) for $n $(if ($n -eq 1) { $what } else { "$($what)s" }).$extra Software and licenses, if needed, are quoted once a technician has checked each $what."
                        $priceHtml = '<h4>Estimated cost</h4><ul>' + (($est.lines | ForEach-Object { "<li>$_</li>" }) -join '') + "</ul><p>$totalTxt</p>"
                        $priceNote = " $totalTxt$(if ($null -ne $est.cost) { " Our parts cost: $(Format-Money $est.cost)." }) Breakdown: $($est.lines -join '; ')."
                    }
                    else { $ln = Get-LabourNote $cat; $priceHtml = "<h4>Cost</h4><p>$ln</p>"; $priceNote = " $ln" }
                }
            }
            # Prices go in the client-readable body only when the MSP chooses to show them; the internal note always has them.
            if ($priceHtml -and $Pricing.showToClient) { $null = $sb.Append($priceHtml) }
            $null = $sb.Append("<h4>Summary</h4><p>$tierText.</p><p><em>$marker</em></p>")
            $summary = Get-Summary $cat $n $top $tierCounts
            $notes = "Internal: company $cid. $([int]$evaluatedBy[$cid]) computers evaluated on $today. This $cat card: $tierText.$priceNote Marker: $marker."
            $fields = [ordered]@{ subject = "$SubjectPrefix$cat"; body = (Format-ElmCard $cat $n $top $summary $devices $openLine ([string]$Recommend[$cat]) $(if ($priceHtml -and $Pricing.showToClient) { $priceHtml } else { '' }) $marker $TierOrder); summary = $summary; notes = $notes; category = $PlannerCategory; productCategoryId = $ProductCategoryId; priority = $PriorityInt[$top] }
            if ($priceFields) { foreach ($pk in $priceFields.Keys) { $fields[$pk] = $priceFields[$pk] } }
            $quarter = if ($cat -in @('Human review', 'Needs data')) { 1 } else { $RoadmapQuarter[$top] }
            if ($OnRoadmap) { $fields.productType = 1; $fields.scheduledQuarter = $quarter; $fields.quarterOffset = $quarter - 1 }

            if ($null -ne $card) {
                $id = Get-Prop $card 'productId'
                $reopen = Test-Completed $card
                if ($reopen) { $fields.status = $(if ($OnRoadmap) { 20 } else { 0 }); $fields.currentlyInstalled = $false } elseif ($OnRoadmap) { $fields.status = 20 }
                if ($Apply) { Send-Patch $id $fields }
                $counts.cardsUpdated++
                Add-Result $cid $cat $top $(if ($reopen) { 'reopened' } else { 'updated' }) $id $n $summary $estimate $breakdown
            }
            else {
                $newId = ''
                if ($Apply) {
                    $body = [ordered]@{ companyId = $cid; datePublished = $runDate.ToString('yyyy-MM-ddTHH:mm:ss.fffZ'); isRequired = $false; isShowPrice = $false; isClientVisible = $false; status = $(if ($OnRoadmap) { 20 } else { 0 }) }
                    foreach ($k in $fields.Keys) { $body[$k] = $fields[$k] }
                    $new = $null
                    try { $new = Invoke-CrApi -Path '/v2/product' -Method POST -Body $body }
                    catch {
                        foreach ($k in @('notes', 'productType', 'scheduledQuarter', 'quarterOffset')) { $body.Remove($k) }
                        $new = Invoke-CrApi -Path '/v2/product' -Method POST -Body $body; $state.optionalDropped = $true
                    }
                    # POST replies { success, message, data = { productId, ... } }.
                    $newId = [string](Get-Prop $new 'productId'); if (-not $newId) { $newId = [string](Get-Prop (Get-Prop $new 'data') 'productId') }
                }
                $counts.cardsCreated++
                Add-Result $cid $cat $top 'created' $newId $n $summary $estimate $breakdown
            }
        }
        catch { $counts.errors++; Add-Result $cid $cat '' 'error' $(if ($card) { Get-Prop $card 'productId' }) $devices.Count $_.Exception.Message }
    }
}

$scope = if ($CompanyIds.Count) { "companies $($CompanyIds -join ', ')" } else { 'all companies' }
$verb = if ($Apply) { '' } else { ' (plan - nothing written)' }
$out = [ordered]@{ status = $(if ($counts.errors) { 'completed_with_errors' } else { 'ok' }); mode = $Mode }
foreach ($k in $counts.Keys) { $out[$k] = $counts[$k] }
$out.optionalFieldsDropped = $state.optionalDropped
$out.pricingApplied = ($null -ne $Pricing)
if ($null -ne $Pricing) { $out.estimatedTotal = [math]::Round($state.estimatedTotal, 2) }
$out.warnings = @($warnings)
$out.results = @($results)
$out.message = "Endpoint LifeCycle Manager$verb for $scope : $($counts.evaluated) computers evaluated, $($counts.flaggedEndpoints) on cards, $($counts.excludedNonComputer) non-computers excluded$(if ($counts.orphanedEndpoints) { ", $($counts.orphanedEndpoints) skipped from deleted companies" }). Cards: $($counts.cardsCreated) created, $($counts.cardsUpdated) updated, $($counts.cardsCompleted) closed, $($counts.errors) errors."
Set-NodeOutput $out
