# === NODE: Summarize ===
# One line per record, the totals and the portal steps left to do by hand.
$ErrorActionPreference = 'Stop'
$st = Get-NodeInput -Name 'state'; if ($st -is [string]) { $st = $st | ConvertFrom-Json }
$kinds = @{ company = 'Company'; domain = 'Default domain'; group = 'Company group'; user = 'User'; token = 'Token'; form = 'Request form'; menu = 'Menu tile' }
$lines = @($st.records | ForEach-Object { "$($kinds[[string]$_.kind]) $($_.name): $($_.action)" + $(if ($_.note) { " ($($_.note))" } else { '' }) })
$count = { param($a) @($st.records | Where-Object { $_.action -eq $a }).Count }
$c = & $count 'created'; $w = & $count 'would create'; $s = & $count 'skipped'; $f = & $count 'failed'; $n = & $count 'not attempted'
$status = if ($st.blocked) { 'stopped' } elseif (-not $st.confirm) { 'preview' } elseif ($f) { 'partial' } else { 'done' }
$who = if ($st.companyId) { "$($st.companyName) (company $($st.companyId))" } else { $st.companyName }
$summary = switch ($status) {
    'stopped' { "Nothing more was set up for $who. $($st.blockMessage)" }
    'preview' { "Preview for $who`: $w record(s) would be created, $s skipped. Nothing was changed. Run again with `"confirm`": true to create them." }
    default   { "$who`: $c created, $s skipped, $f failed." }
}
$manual = @('Upload the logo and set the theme', 'Set up messaging', 'Link the PSA company and Microsoft 365 tenant', 'Assign security roles', 'Invite the new users or send the welcome email')
Set-NodeOutput ([ordered]@{ status = $status; companyId = $st.companyId; summary = $summary; records = $lines
    created = $c; wouldCreate = $w; skipped = $s; failed = $f; notAttempted = $n; manualSteps = $manual })
if ($f -and -not $c) { throw "Nothing was created: $f failed. See records." }
