# Strict-mode harness for Set Up a New Company's steps, run the way the runner runs them
# (child scope via [scriptblock]::Create, never dot-sourced). Placeholder data only; the API is faked below.
# Usage: pwsh -NoProfile -File cloudradial-ucp/src/test.ps1
param([string]$ScriptPath = (Join-Path $PSScriptRoot 'read-setup.ps1'))
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$Script = Get-Content -Raw $ScriptPath
$Node = @{ In = $null; Out = $null }
function Get-NodeInput { return $Node.In }
function Set-NodeOutput { param($o) $Node.Out = $o }
$tally = @{ pass = 0; fail = 0 }
function Check { param($n, [bool]$ok, $d = '') if ($ok) { $tally.pass++; Write-Host "PASS $n" } else { $tally.fail++; Write-Host "FAIL $n :: $d" -ForegroundColor Red } }
function Run { param($in) $Node.In = $in; $Node.Out = $null; try { & ([scriptblock]::Create("Set-StrictMode -Version Latest`n" + $Script)); return '' } catch { return [string]$_.Exception.Message } }

$full = '{"companyName":"Contoso Ltd","domain":"Contoso.com","companyGroup":"Managed","accountManager":"alex@examplemsp.com","psaKey":"123","users":[{"firstName":"Pat","lastName":"Lee","email":"Pat.Lee@contoso.com"}],"tokens":{"@SupportPhone":"555-0100"},"requestForms":[{"subject":"New laptop","category":"Hardware"}],"menuTiles":[{"name":"Support","url":"https://support.examplemsp.com","category":"Help"}]}' | ConvertFrom-Json
$e = Run @{ trigger = $full }
$o = $Node.Out
Check 'full: ok' ($e -eq '' -and $o.status -eq 'ok') $e
Check 'full: normalised plan' ($o.plan.domain -eq 'contoso.com' -and $o.plan.company.psaKey -eq 123 -and $o.plan.users[0].email -eq 'pat.lee@contoso.com' -and $o.plan.tokens[0].token -eq 'SupportPhone') ($o.plan | ConvertTo-Json -Depth 6 -Compress)
Check 'full: planJson carries the plan' ($o.planJson -match '"name":"Contoso Ltd"' -and $o.confirm -eq $false) $o.planJson
Check 'full: preview message lists what would be set up' ($o.message -match '^Preview' -and $o.message -match 'default domain contoso.com' -and $o.message -match '1 users') $o.message
$e = Run '{"companyName":"Contoso Ltd","confirm":true}'
Check 'confirm true: ready, not preview' ($e -eq '' -and $Node.Out.confirm -eq $true -and $Node.Out.message -match '^Ready to set up') $e

$e = Run @{ trigger = @{ companyName = 'Contoso Ltd' } }
Check 'name only: ok, empty lists' ($e -eq '' -and $Node.Out.status -eq 'ok' -and $Node.Out.counts.users -eq 0 -and -not $Node.Out.plan.company.Contains('psaKey')) $e

$e = Run '{"companyName":"Contoso Ltd","tokens":[{"token":"SupportPhone","value":"555-0100"}]}'
Check 'string input, token list form' ($e -eq '' -and $Node.Out.plan.tokens[0].value -eq '555-0100') $e

$e = Run $null
Check 'no input: rejected' ($e -match 'No run input' -and $Node.Out.status -eq 'rejected') $e
$e = Run @{ trigger = @{ domain = 'contoso.com' } }
Check 'no name: rejected' ($e -match 'companyName is required') $e
$e = Run @{ trigger = @{ companyName = 'Contoso'; domain = 'not a domain'; psaKey = 'abc'; users = @(@{ firstName = 'Pat'; lastName = 'Lee'; email = 'nope' }) } }
Check 'bad domain, psaKey and email: all named at once' ($e -match 'domain' -and $e -match 'psaKey' -and $e -match 'valid email') $e
$many = @(1..6 | ForEach-Object { @{ firstName = "User$_"; lastName = 'Test'; email = "user$_@contoso.com" } })
$e = Run @{ trigger = @{ companyName = 'Contoso'; users = $many } }
Check 'too many users: rejected with the bulk workflow named' ($e -match '6 users is more than the 5' -and $e -match 'Onboard Many Portal Users') $e
$e = Run @{ trigger = @{ companyName = 'Contoso'; menuTiles = @(@{ name = 'X'; url = 'ftp://x'; category = 'Help' }) } }
Check 'bad menu url: rejected' ($e -match 'menu tile') $e

# An existing company (company_id): add to it, never create or change it.
$e = Run @{ trigger = @{ company_id = 23; domain = 'contoso.com'; users = @(@{ firstName = 'Pat'; lastName = 'Lee'; email = 'pat.lee@contoso.com' }) } }
$o = $Node.Out
Check 'company_id: ok without a name' ($e -eq '' -and $o.status -eq 'ok' -and $o.companyId -eq 23 -and $o.plan.existingCompanyId -eq 23) $e
Check 'company_id: plan carries existingCompanyId' ($o.planJson -match '"existingCompanyId":23') $o.planJson
Check 'company_id: message lists only what would be added' ($o.message -match '^Preview \(nothing will be created\): would add to existing company 23: default domain contoso.com, 1 users\.$') $o.message
$e = Run '{"companyId":"23","companyName":"Contoso Ltd","menuTiles":[{"name":"Support","url":"https://support.examplemsp.com","category":"Help"}]}'
Check 'companyId alias as a string, with the name for the message' ($e -eq '' -and $Node.Out.companyId -eq 23 -and $Node.Out.message -match "existing company 23 \('Contoso Ltd'\)") $e
$e = Run @{ trigger = @{ companyName = 'Contoso Ltd'; domain = 'contoso.com' } }
Check 'no company_id: still a new company, existingCompanyId 0' ($e -eq '' -and $Node.Out.plan.existingCompanyId -eq 0 -and $Node.Out.message -match 'would set up the company') $e
$e = Run @{ trigger = @{ company_id = 23; accountManager = 'alex@examplemsp.com'; psaKey = '5'; domain = 'contoso.com' } }
Check 'company_id with company fields: rejected, names them' ($e -match 'accountManager, psaKey only apply when this run creates the company' -and $Node.Out.status -eq 'rejected') $e
$e = Run @{ trigger = @{ company_id = 'abc'; domain = 'contoso.com' } }
Check 'company_id not a number: rejected' ($e -match "company_id must be a CloudRadial company number" -and $e -notmatch 'companyName is required') $e
$e = Run @{ trigger = @{ company_id = 0; domain = 'contoso.com' } }
Check 'company_id 0: rejected' ($e -match 'company_id must be') $e
$e = Run @{ trigger = @{ company_id = 23 } }
Check 'company_id with nothing to add: rejected' ($e -match 'Nothing to add to company 23' -and $Node.Out.status -eq 'rejected') $e

# --- The API steps, end to end against a fake CloudRadial (a few rows in memory). ---
$Fake = @{ companies = @([pscustomobject]@{ companyId = 9; name = 'Taken Ltd' }); domains = @([pscustomobject]@{ companyDomainId = 1; companyId = 9; name = 'taken.com' })
    groups = @([pscustomobject]@{ companyGroupId = 4; group = 'Managed' }); users = @([pscustomobject]@{ userId = 'u1'; companyId = 9; email = 'old@contoso.com' }); posts = New-Object System.Collections.ArrayList }
function Get-AzKeyVaultSecret { param($VaultName, $Name, [switch]$AsPlainText) @{ 'CloudRadial-BaseUrl' = 'https://api.example'; 'CloudRadial-PublicKey' = 'p'; 'CloudRadial-PrivateKey' = 'k' }[$Name] }
function Invoke-RestMethod { param($Method, $Uri, $Headers, $Body)
    if ($Method -eq 'Post') {
        $b = [Text.Encoding]::UTF8.GetString($Body) | ConvertFrom-Json; $path = ([uri]$Uri).AbsolutePath; $null = $Fake.posts.Add("$path $($b | ConvertTo-Json -Compress -Depth 5)")
        if ($path -eq '/v2/company') { $Fake.companies += [pscustomobject]@{ companyId = 77; name = $b.name } }
        if ($path -eq '/v2/user' -and $b.email -eq 'boom@contoso.com') { throw 'HTTP 400 bad user' }
        return [pscustomobject]@{ id = 5 }
    }
    $f = [uri]::UnescapeDataString(([regex]::Match($Uri, 'filter=([^&]*)')).Groups[1].Value)
    $v = ([regex]::Match($f, "eq '?([^']*)'?$")).Groups[1].Value
    $rows = switch -Regex ($Uri) {
        '/odata/company\?' { if ($f -match '^companyId') { $Fake.companies | Where-Object { $_.companyId -eq [int]$v } } else { $Fake.companies | Where-Object { $_.name -eq $v } } }
        '/odata/domain\?'  { $Fake.domains | Where-Object { $_.name -eq $v } }
        '/odata/companygroup\?' { $Fake.groups | Where-Object { $_.group -eq $v } }
        '/odata/user\?'    { $Fake.users | Where-Object { $_.email -eq $v } }
        default { @() }
    }
    return [pscustomobject]@{ value = @($rows) }
}
$Node2 = @{ Params = @{} }
function Step { param([string]$file, [hashtable]$params, [switch]$NoConnect)
    $body = Get-Content -Raw (Join-Path $PSScriptRoot $file); if (-not $NoConnect) { $body = (Get-Content -Raw (Join-Path $PSScriptRoot 'connect.ps1')) + "`n" + $body }
    $Node.Out = $null
    Set-Item function:Get-NodeInput -Value { param($Name) if ($Name) { $Node2.Params[$Name] } else { $Node.In } }.GetNewClosure()
    $Node2.Params = $params
    try { & ([scriptblock]::Create("Set-StrictMode -Version Latest`n" + $body)); return '' } catch { return [string]$_.Exception.Message }
}
function Chain { param($trigger)
    $Fake.posts.Clear(); $Node.In = @{ trigger = $trigger }
    $e = Step 'read-setup.ps1' @{} -NoConnect; if ($e) { return $e }
    $r = $Node.Out
    $e = Step 'check-duplicates.ps1' @{ planJson = $r.planJson; confirm = [string]$r.confirm }; if ($e) { return "check: $e" }
    foreach ($f in 'create-company.ps1', 'add-people.ps1', 'add-content.ps1') { $s = $Node.Out.stateJson; $e = Step $f @{ state = $s }; if ($e) { return "${f}: $e" } }
    $e = Step 'summarize.ps1' @{ state = $Node.Out.stateJson } -NoConnect
    return $e
}
$plan = @{ companyName = 'New Co (Demo)'; domain = 'newco-demo.com'; companyGroup = 'Managed'; users = @(@{ firstName = 'Pat'; lastName = 'Lee'; email = 'pat@newco-demo.com' }, @{ firstName = 'Old'; lastName = 'User'; email = 'old@contoso.com' }); tokens = @{ SupportPhone = '555-0100' }; requestForms = @(@{ subject = 'New laptop'; category = 'Hardware' }); menuTiles = @(@{ name = 'Support'; url = 'https://support.example'; category = 'Help' }) }
$e = Chain $plan; $o = $Node.Out
Check 'chain preview: no POSTs, would create 7, skips the existing user' ($e -eq '' -and $o.status -eq 'preview' -and $Fake.posts.Count -eq 0 -and $o.wouldCreate -eq 7 -and $o.skipped -eq 1) "$e $($o | ConvertTo-Json -Depth 4 -Compress)"
$plan.confirm = $true
$e = Chain $plan; $o = $Node.Out
Check 'chain live: company then everything on company 77' ($e -eq '' -and $o.status -eq 'done' -and $o.created -eq 7 -and $o.companyId -eq 77 -and $Fake.posts[0] -match '^/v2/company ' -and @($Fake.posts | Where-Object { $_ -match '"companyId":77' }).Count -eq 6) "$e $($Fake.posts -join ' | ')"
Check 'chain live: group membership uses the found group id, menu tile shown to Everyone' (@($Fake.posts | Where-Object { $_ -match '^/v2/companygroupcompany .*"companyGroupId":4' }).Count -eq 1 -and @($Fake.posts | Where-Object { $_ -match '^/v2/menu .*"Everyone"' }).Count -eq 1) ($Fake.posts -join ' | ')
$Fake.companies = @($Fake.companies | Where-Object { $_.companyId -ne 77 })
$e = Chain @{ companyName = 'Taken Ltd'; domain = 'free.com'; confirm = $true }; $o = $Node.Out
Check 'chain: existing name stops everything, no POSTs' ($e -eq '' -and $o.status -eq 'stopped' -and $Fake.posts.Count -eq 0 -and $o.summary -match 'company_id 9') "$e $($o.summary)"
$e = Chain @{ companyName = 'Fresh Ltd'; domain = 'taken.com'; confirm = $true }; $o = $Node.Out
Check 'chain: domain owned by another company stops everything' ($o.status -eq 'stopped' -and $Fake.posts.Count -eq 0 -and $o.summary -match 'taken.com already belongs to company 9') "$e $($o.summary)"
$e = Chain @{ company_id = 9; domain = 'taken.com'; users = @(@{ firstName = 'Bo'; lastName = 'Om'; email = 'boom@contoso.com' }, @{ firstName = 'Ok'; lastName = 'Fine'; email = 'ok@contoso.com' }); confirm = $true }; $o = $Node.Out
Check 'chain existing company: skips its own domain, one user fails, the other is created' ($o.status -eq 'partial' -and $o.created -eq 1 -and $o.failed -eq 1 -and $o.skipped -eq 1 -and -not @($Fake.posts | Where-Object { $_ -match '^/v2/company ' }).Count) "$e $($o | ConvertTo-Json -Depth 4 -Compress)"

Write-Host "$($tally.pass) passed, $($tally.fail) failed"; if ($tally.fail) { exit 1 }
