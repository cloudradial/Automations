# Harness for status-page-watcher.yml. Runs the step as the runner does (child scope via [scriptblock]::Create)
# with Key Vault, the status pages and CloudRadial mocked. Checks what the client banner and Service Status
# article do when an incident resolves while another for the same service is still open.
# Usage: pwsh -NoProfile -File status-page-watcher/src/test.ps1   (needs js-yaml on NODE_PATH or JS_YAML_PATH)
param([string]$Root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path)
$ErrorActionPreference = 'Stop'
$env:RUNNER_KV_NAME = 'kv-test'
$yamlMod = if ($env:JS_YAML_PATH) { $env:JS_YAML_PATH.Replace('\', '/') } else { 'js-yaml' }
$js = "const y=require('$yamlMod'),fs=require('fs');const w=y.load(fs.readFileSync(process.argv[1],'utf8'));process.stdout.write(w.definition.activities.find(a=>a.properties&&a.properties.script).properties.script)"
$script = node -e $js (Join-Path $Root 'status-page-watcher/status-page-watcher.yml') | Out-String
if (-not $script.Trim()) { throw 'Could not read the script from status-page-watcher.yml.' }
$fail = 0
function Check { param($Name, [bool]$Ok, $Detail) if ($Ok) { Write-Host "PASS $Name" } else { Write-Host "FAIL $Name :: $Detail"; $script:fail++ } }

function Get-AzKeyVaultSecret { param($VaultName, $Name, [switch]$AsPlainText, $ErrorAction) @{ 'CloudRadial-BaseUrl' = 'https://cr.example.com'; 'CloudRadial-PublicKey' = 'p'; 'CloudRadial-PrivateKey' = 'k' }[$Name] }
function Set-NodeOutput { param($o) $global:NodeOut = $o }
function Get-NodeInput { $global:NodeIn }
# Zoom status page: whatever is in $global:ZoomOpen.
function Invoke-WebRequest { param($Uri, $Method, $TimeoutSec, [switch]$UseBasicParsing, [switch]$SkipHttpErrorCheck, $Headers)
    $inc = @($global:ZoomOpen | ForEach-Object { [ordered]@{ id = $_.id; name = $_.name; impact = 'minor'; status = 'investigating'; shortlink = "https://stspg.io/$($_.id)"; created_at = '2026-12-18T10:00:00Z'; incident_updates = @(@{ body = "Update for $($_.name)" }); components = @() } })
    [pscustomobject]@{ StatusCode = 200; Content = (ConvertTo-Json -InputObject ([ordered]@{ incidents = $inc }) -Depth 8) }
}
function Invoke-RestMethod { param($Uri, $Method = 'GET', $Headers, $ContentType, $Body, $ErrorAction)
    $b = if ($Body) { $Body | ConvertFrom-Json -AsHashtable } else { $null }
    $global:Calls += , [ordered]@{ m = $Method; u = $Uri; b = $b }
    if ($Uri -like '*/v2/odata/token*') { return [pscustomobject]@{ value = @([pscustomobject]@{ value = $global:StateJson }) } }
    if ($Uri -like '*/v2/odata/article*') { return [pscustomobject]@{ value = @([pscustomobject]@{ articleId = 5008 }) } }
    if ($Uri -like '*/v2/signalmessage') { return [pscustomobject]@{ data = [pscustomobject]@{ id = 'sig-1' } } }
    if ($Method -in 'POST', 'PUT') { return [pscustomobject]@{ success = $true } }
    throw "Unmocked $Method $Uri"
}
function Invoke-Run { param($In, $StateJson, $ZoomOpen)
    $global:NodeIn = $In; $global:StateJson = $StateJson; $global:ZoomOpen = $ZoomOpen; $global:NodeOut = $null; $global:Calls = @()
    $err = $null; try { & ([scriptblock]::Create($script)) } catch { $err = $_.Exception.Message }
    $banner = @($global:Calls | Where-Object { $_.m -eq 'POST' -and $_.u -like '*/v2/token' -and $_.b.token -eq 'ServiceStatus' })
    $article = @($global:Calls | Where-Object { $_.m -eq 'PUT' -and $_.u -like '*/v2/article/*' })
    $signals = @($global:Calls | Where-Object { $_.u -like '*/v2/signalmessage' -and $_.b.companyIds -contains 54 })
    $saved = @($global:Calls | Where-Object { $_.m -eq 'POST' -and $_.b.token -eq 'StatusWatcherState' }) | Select-Object -Last 1
    [pscustomobject]@{ err = $err; out = $global:NodeOut; banner = $banner; article = $article; signals = $signals; saved = $(if ($saved) { $saved.b.value | ConvertFrom-Json -AsHashtable } else { $null }) }
}
$base = [ordered]@{ mode = 'direct'; confirm = $true; statusPages = 'Zoom | https://status.zoom.us'; notifyCompanyId = 1; notifyUserIds = @('tech'); broadcastCompanyIds = @(54); clientUserIds = @('client') }
$twoReal = '{"zoom:aaa":{"t":"Zoom Phone call quality","s":"Zoom","f":"Zoom"},"zoom:bbb":{"t":"Zoom Meetings join errors","s":"Zoom","f":"Zoom"}}'
$real = @(@{ id = 'aaa'; name = 'Zoom Phone call quality' }, @{ id = 'bbb'; name = 'Zoom Meetings join errors' })

# 1. Simulated all-clear while two real Zoom incidents are still open: banner and article keep the real one.
$in = [ordered]@{}; foreach ($k in $base.Keys) { $in[$k] = $base[$k] }; $in.simulateResolved = 'Zoom'
$r = Invoke-Run $in $twoReal $real
Check 'sim all-clear, others open: no error' ($null -eq $r.err) $r.err
Check 'sim all-clear, others open: banner kept, shows a still-open incident' ($r.banner.Count -eq 1 -and $r.banner[0].b.value -match '^Zoom: Zoom is still reporting a problem: Zoom (Phone|Meetings)') ($r.banner | ConvertTo-Json -Depth 5 -Compress)
Check 'sim all-clear, others open: article stays live (no "(resolved)", front page)' ($r.article.Count -eq 1 -and $r.article[0].b.subject -eq 'Service Status: Zoom' -and $r.article[0].b.isFrontPage -and $r.article[0].b.body -match 'Updated') ($r.article | ConvertTo-Json -Depth 5 -Compress)
Check 'sim all-clear, others open: client Signal is an update, not "Resolved"' ($r.signals.Count -eq 1 -and $r.signals[0].b.title -eq 'Update: Zoom' -and $r.signals[0].b.body -match 'Still open') ($r.signals | ConvertTo-Json -Depth 5 -Compress)
Check 'sim all-clear, others open: real incidents still remembered' ($r.saved -and $r.saved.Contains('zoom:aaa') -and $r.saved.Contains('zoom:bbb')) ($r.saved | ConvertTo-Json -Compress)

# 2. One real incident resolves, the other stays open: banner and article switch to the open one.
$in = [ordered]@{}; foreach ($k in $base.Keys) { $in[$k] = $base[$k] }
$r = Invoke-Run $in $twoReal @($real[1])
Check 'one of two resolves: banner shows the remaining incident' ($null -eq $r.err -and $r.banner.Count -eq 1 -and $r.banner[0].b.value -match 'Zoom Meetings join errors' -and $r.banner[0].b.value -match 'Update for Zoom Meetings join errors') "$($r.err) $($r.banner | ConvertTo-Json -Depth 5 -Compress)"
Check 'one of two resolves: article live' ($r.article.Count -eq 1 -and $r.article[0].b.subject -eq 'Service Status: Zoom') ($r.article | ConvertTo-Json -Depth 5 -Compress)
Check 'one of two resolves: resolved one forgotten, open one kept' ($r.saved -and -not $r.saved.Contains('zoom:aaa') -and $r.saved.Contains('zoom:bbb')) ($r.saved | ConvertTo-Json -Compress)

# 3. Both resolve in the same run: the last one clears the banner and marks the article resolved.
$r = Invoke-Run $in $twoReal @()
Check 'both resolve: no error' ($null -eq $r.err) $r.err
Check 'both resolve: banner ends cleared' ($r.banner.Count -eq 2 -and $r.banner[-1].b.value -eq '') ($r.banner | ConvertTo-Json -Depth 5 -Compress)
Check 'both resolve: article ends resolved' ($r.article.Count -eq 2 -and $r.article[-1].b.subject -eq 'Service Status: Zoom (resolved)' -and -not $r.article[-1].b.isFrontPage) ($r.article | ConvertTo-Json -Depth 5 -Compress)
Check 'both resolve: last client Signal is "Resolved"' ($r.signals[-1].b.title -eq 'Resolved: Zoom') ($r.signals | ConvertTo-Json -Depth 5 -Compress)

# 4. Only incident resolves (nothing else remembered): cleared as before.
$in = [ordered]@{}; foreach ($k in $base.Keys) { $in[$k] = $base[$k] }; $in.simulateResolved = 'Zoom'
$r = Invoke-Run $in '{}' @()
Check 'sim all-clear, nothing else open: banner cleared, article resolved' ($null -eq $r.err -and $r.banner.Count -eq 1 -and $r.banner[0].b.value -eq '' -and $r.article[0].b.subject -eq 'Service Status: Zoom (resolved)') "$($r.err) $($r.banner | ConvertTo-Json -Depth 5 -Compress)"

# 5. Another service's open incident doesn't keep the Zoom banner.
$r = Invoke-Run $in '{"slack:ccc":{"t":"Slack messages delayed","s":"Slack","f":"Slack"}}' @()
Check 'other service open: Zoom banner still cleared' ($null -eq $r.err -and $r.banner.Count -eq 1 -and $r.banner[0].b.value -eq '') "$($r.err) $($r.banner | ConvertTo-Json -Depth 5 -Compress)"

if ($fail) { Write-Host "$fail failed"; exit 1 } else { Write-Host 'all passed' }
