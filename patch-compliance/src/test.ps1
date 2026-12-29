# Tests for the Patch Compliance workflow. Runs each step exactly as it is in patch-compliance.yml, under
# Set-StrictMode -Version Latest, with the Key Vault, Invoke-RestMethod and Start-Sleep mocked. Made-up data only.
# Usage: pwsh -NoProfile -File patch-compliance/src/test.ps1   (needs node and js-yaml: JS_YAML_PATH, or npm install in _shared)
. (Join-Path $PSScriptRoot '..\..\_shared\tests\mock.ps1')
$node = (Get-Command node -ErrorAction Stop).Source
& $node (Join-Path $PSScriptRoot 'build.js') --check
if ($LASTEXITCODE -ne 0) { Write-Host 'FAIL the .yml is out of date' -ForegroundColor Red; exit 1 }
$js = "const y=(()=>{try{return require('js-yaml')}catch{return require(process.env.JS_YAML_PATH)}})();const o={};for(const a of y.load(require('fs').readFileSync(process.argv[1],'utf8')).definition.activities)if(a.type==='powershell-script')o[a.id]=a.properties.script;console.log(JSON.stringify(o));"
$Steps = (& $node -e $js (Join-Path $PSScriptRoot '..\patch-compliance.yml')) | ConvertFrom-Json -AsHashtable

$global:NodeIn = $null; $global:NodeOut = $null
function Get-NodeInput { return $global:NodeIn }
function Set-NodeOutput { param($o) $global:NodeOut = $o }
function Invoke-Step {
    param([string]$Id, $In = $null, [string]$Swap = '', [string]$With = '')
    $global:NodeIn = $In; $global:NodeOut = $null; $err = ''; $code = $Steps[$Id]
    if ($Swap) { if (-not $code.Contains($Swap)) { throw "test: '$Swap' isn't in $Id" }; $code = $code.Replace($Swap, $With) }
    try { & ([scriptblock]::Create("Set-StrictMode -Version Latest`n$code")) } catch { $err = [string]$_.Exception.Message }
    $o = $null; if ($null -ne $global:NodeOut) { $o = ($global:NodeOut | ConvertTo-Json -Depth 14 | ConvertFrom-Json) }
    return @{ out = $o; error = $err }
}
# The three steps in a row, each fed the one before's output as JSON.
function Invoke-Flow {
    param($Body = $null, [string]$Swap = '', [string]$With = '')
    $m = Invoke-Step 'node-match' $(if ($null -ne $Body) { $Body | ConvertTo-Json -Depth 6 | ConvertFrom-Json }) $Swap $With
    if ($m.error) { return @{ m = $m; r = $null; c = $null; error = $m.error } }
    $r = Invoke-Step 'node-read' $m.out; if ($r.error) { return @{ m = $m; r = $r; c = $null; error = $r.error } }
    $c = Invoke-Step 'node-cards' $r.out
    return @{ m = $m; r = $r; c = $c; error = $c.error }
}
$TDA = 'https://platform-api.example.net'; $TCR = 'https://api.example.com'
$TSecrets = @{ 'Datto-ApiUrl' = "$TDA/api/"; 'Datto-ApiKey' = 'k'; 'Datto-ApiSecret' = 's'; 'CloudRadial-BaseUrl' = $TCR; 'CloudRadial-PublicKey' = 'p'; 'CloudRadial-PrivateKey' = 'q' }
$TN = @{ i = 0 }
function TDev { param([string]$Name, [string]$Status, [string]$Class = 'device', [string]$Cat = 'Desktop', [bool]$Deleted = $false, [string]$Uid = '') $TN.i++; $d = [ordered]@{ uid = $(if ($Uid) { $Uid } else { "d$($TN.i)" }); hostname = $Name; deviceClass = $Class; deviceType = @{ category = $Cat }; deleted = $Deleted }; if ($Status) { $d.patchManagement = @{ patchStatus = $Status } }; return $d }
$TW = @{}
function Reset-World {
    $TW.sites = @(
        @{ uid = 's1'; name = 'Contoso, Ltd.' }, @{ uid = 's2'; name = 'CON East'; autotaskCompanyId = '900' }, @{ uid = 's3'; name = 'Fabrikam'; autotaskCompanyId = '901' },
        @{ uid = 's4'; name = 'Northwind HQ' }, @{ uid = 's5'; name = 'Managed' }, @{ uid = 's6'; name = 'Tailspin' }, @{ uid = 's7'; name = 'Contoso'; autotaskCompanyId = '901' })
    $TW.companies = @(
        @{ companyId = 1; name = 'Contoso'; psaKey = 900; psaIdentifier = 'Contoso' }, @{ companyId = 2; name = 'Fabrikam Inc'; psaKey = 0; psaIdentifier = '901' },
        @{ companyId = 3; name = 'Northwind'; psaKey = $null; psaIdentifier = $null }, @{ companyId = 4; name = 'Tailspin LLC'; psaKey = 5 }, @{ companyId = 5; name = 'Tailspin Group'; psaKey = 6 })
    $TW.devices = @{
        s1 = @((TDev 'C-01' 'FullyPatched'), (TDev 'C-02' 'FullyPatched'), (TDev 'C-03' 'ApprovedPending'), (TDev 'C-04' 'RebootRequired'), (TDev 'C-05' 'InstallError'), (TDev 'C-06' 'NoPolicy'), (TDev 'C-07' 'NoData'), (TDev 'C-08' ''), (TDev 'C-SW' '' 'snmp' 'Network Device'), (TDev 'C-OLD' 'InstallError' -Deleted $true), (TDev 'C-<b>' 'Mystery'))
        s2 = @((TDev 'E-01' 'FullyPatched'), (TDev 'E-PRN' 'NoData' 'printer' 'Printer')); s3 = @((TDev 'F-01' 'FullyPatched')); s4 = @((TDev 'N-ESX' '' 'esxihost' 'ESXi Host')); s6 = @(); s7 = @(); s5 = @((TDev 'X' 'InstallError'))
    }
    $TW.cards = @(); $TW.fail = @{}
    $TW.nextId = 700
    Reset-Mock $TSecrets {
        param($call, $n)
        $u = [uri]::UnescapeDataString($call.Uri)
        foreach ($k in $TW.fail.Keys) { if ("$($call.Method) $u" -like $k) { New-HttpError $TW.fail[$k] 'made-up failure' } }
        if ($u -like '*/auth/oauth/token') { return [pscustomobject]@{ access_token = 't' } }
        if ($u -like '*/account/sites*') { return ([pscustomobject]@{ sites = $TW.sites; pageDetails = @{ nextPageUrl = $null } } | ConvertTo-Json -Depth 8 | ConvertFrom-Json) }
        if ($u -match '/site/(s\d)/devices') {
            $all = @($TW.devices[$Matches[1]]); $next = $null
            # A long list comes back in two pages, as Datto does.
            if ($all.Count -gt 6) { if ($u -like '*page=2*') { $all = @($all | Select-Object -Skip 6) } else { $all = @($all | Select-Object -First 6); $next = "$TDA/api/v2/site/$($Matches[1])/devices?max=250&page=2" } }
            return ([pscustomobject]@{ devices = $all; pageDetails = @{ nextPageUrl = $next } } | ConvertTo-Json -Depth 8 | ConvertFrom-Json)
        }
        if ($u -like '*/v2/odata/company*') { return ([pscustomobject]@{ value = $TW.companies } | ConvertTo-Json -Depth 5 | ConvertFrom-Json) }
        if ($u -match '/v2/odata/product\?\$filter=companyId eq (\d+) and') { $id = [int]$Matches[1]; return ([pscustomobject]@{ value = @($TW.cards | Where-Object { $_.companyId -eq $id }) } | ConvertTo-Json -Depth 5 | ConvertFrom-Json) }
        if ($call.Method -eq 'POST' -and $u -like '*/v2/product') { $b = $call.Body | ConvertFrom-Json; $TW.nextId++; $TW.cards += @{ productId = $TW.nextId; companyId = [int]$b.companyId; subject = $b.subject; isDeleted = $false }; return [pscustomobject]@{ success = $true; data = [pscustomobject]@{ productId = $TW.nextId } } }
        if ($call.Method -eq 'PATCH' -and $u -like '*/v2/product/*') { return [pscustomobject]@{ success = $true } }
        throw "unexpected call $($call.Method) $u"
    }
}
function Writes { return @($Mock.Calls | Where-Object { $_.Uri -notlike '*/oauth/token' -and $_.Method -ne 'GET' }) }

# ---- preview, matching and counting ----
Reset-World; $f = Invoke-Flow
Check 'runs with no input, in preview, without an error' (-not $f.error -and $f.c.out.preview -eq $true -and $f.c.out.status -eq 'success') $f.error
Check 'a preview writes nothing' (@(Writes).Count -eq 0) (Show-Calls)
$con = @($f.r.out.clients | Where-Object { $_.companyId -eq 1 })[0]
Check 'two sites of one client make one entry' (@($con.sites).Count -eq 2 -and ($con.matchedBy -join ',') -eq 'name,psaId') ($con | ConvertTo-Json -Depth 5)
Check 'an Autotask id kept in psaIdentifier matches too' (@($f.m.out.clients | Where-Object { $_.companyId -eq 2 })[0].sites[0].matchedBy -eq 'psaId')
$why = @{}; foreach ($u in $f.m.out.unmatchedSites) { $why[$u.site] = $u.reason }
Check 'no match, two names and conflicting matches are left out with a reason' ($why.Count -eq 3 -and $why['Northwind HQ'] -match '^no ' -and $why['Tailspin'] -match 'more than one' -and $why['Contoso'] -match 'different clients') ($why | ConvertTo-Json)
Check 'the built-in Managed site is skipped' ($f.m.out.builtInSitesSkipped -eq 1 -and -not @(Get-Calls 'GET' '*/site/s5/*').Count)
$k = $con.counts
Check 'every device is in one group, over two pages' ($k.compliant -eq 3 -and $k.pending -eq 2 -and $k.failing -eq 1 -and $k.noPolicy -eq 1 -and $k.noData -eq 3 -and $k.notPatchable -eq 2) ($k | ConvertTo-Json)
Check 'score leaves out no data and not patchable, rounded down' ($con.score -eq 42 -and $con.needsAttention -eq 4) $con.score
$fl = $f.r.out.fleet; $sum = 0; $fl.counts.PSObject.Properties | ForEach-Object { $sum += $_.Value }
Check 'fleet groups add up' ($sum -eq $fl.devicesAssessed -and $sum -eq 13 -and $fl.score -eq 50) "$sum $($fl.score)"
Check 'an unknown status is reported' (@($f.c.out.warnings | Where-Object { $_ -match "'Mystery' for 1 device," }).Count -eq 1) ($f.c.out.warnings -join '|')
$body = @($f.c.out.clients | Where-Object { $_.companyId -eq 1 })[0].body
Check 'card text reads well' ($body.Contains('<strong>Patch compliance: 42%.</strong> 3 of 7 computers have every approved update installed.') -and $body.Contains('Updates on the way (2):</strong> C-03 and C-04. ') -and $body.Contains('2 devices were left out')) $body
Check 'device names are escaped' ($body.Contains('C-&lt;b&gt;') -and -not $body.Contains('C-<b>'))
Check 'one fully patched computer reads well' (@($f.c.out.clients | Where-Object { $_.companyId -eq 2 })[0].body.Contains('100%.</strong> The one computer we checked has every approved'))

# ---- live: create, then update the same card ----
Reset-World; $f = Invoke-Flow -Swap '$PreviewOnly = $true ' -With '$PreviewOnly = $false '
Check 'going live by the setting creates one card per client' (-not $f.error -and $f.c.out.cardsWritten -eq 2 -and @(Get-Calls 'POST' '*/v2/product').Count -eq 2) $f.c.out.message
$b = Read-Body @(Get-Calls 'POST' '*/v2/product')[0]
Check 'the new card has every field CloudRadial requires' ($b.companyId -eq 1 -and $b.subject -eq 'Patch Compliance Report' -and $b.category -eq 'Security' -and $b.productCategoryId -eq 6 -and $b.summary -and $b.body -and $b.isRequired -eq $false -and $b.isShowPrice -eq $false -and $b.status -eq 0)
Check 'a new card starts hidden from clients' ($b.isClientVisible -eq $false)
$Mock.Calls.Clear(); $f = Invoke-Flow @{ preview = $false }
$pt = @(Get-Calls 'PATCH' '*/v2/product/*')
Check 'the second run updates the same cards' (@(Get-Calls 'POST' '*/v2/product').Count -eq 0 -and $pt.Count -eq 2 -and @($pt | Where-Object { $_.Uri -like '*/701' }).Count -eq 1 -and $f.c.out.message -match '^Created 0 cards and updated 2') $f.c.out.message
Check 'an update leaves category, status and visibility alone' ((@(Read-Body $pt[0]).path | Sort-Object) -join ',' -eq '/body,/subject,/summary') $pt[0].Body

# ---- one site, map, duplicates ----
Reset-World; $f = Invoke-Flow @{ siteUid = 'CON East' }
Check 'one site reads the whole client it belongs to, and nobody else' (@($f.c.out.clients).Count -eq 1 -and $f.c.out.clients[0].companyId -eq 1 -and @(Get-Calls 'GET' '*/site/s1/*').Count -and -not @(Get-Calls 'GET' '*/site/s3/*').Count -and -not @($f.c.out.unmatchedSites).Count) $f.error
Reset-World; $f = Invoke-Flow @{ siteUid = 's4' }
Check 'one unmatched site is reported, with no error' (-not $f.error -and @($f.c.out.clients).Count -eq 0 -and @($f.c.out.unmatchedSites).Count -eq 1 -and $f.c.out.status -eq 'success') $f.error
Reset-World; $f = Invoke-Flow @{ siteUid = 'nope' }
Check 'an unknown site stops the run' ($f.error -match "no site with the uid or name 'nope'") $f.error
Reset-World; $f = Invoke-Flow @{ siteCompanyMap = @{ 'northwind hq' = 3; S6 = 5 } }
$n = @($f.c.out.clients | Where-Object { $_.companyId -eq 3 })[0]
Check 'the site map wins, by name or uid' ($n.matchedBy -eq 'siteMap' -and @($f.m.out.clients | Where-Object { $_.companyId -eq 5 }).Count -eq 1)
Check 'a client with nothing to patch and no card gets none' ($n.card -eq 'skipped' -and $null -eq $n.score) $n.card
Reset-World; $f = Invoke-Flow -Swap "`$SiteCompanyMap = '{}'" -With "`$SiteCompanyMap = '{`"Northwind HQ`": 99}'"
Check 'a map to a missing company is reported, not guessed' (@($f.m.out.unmatchedSites | Where-Object { $_.reason -match 'company 99' }).Count -eq 1) $f.error
Reset-World; $f = Invoke-Flow @{ siteCompanyMap = 'nonsense' }
Check 'a bad map stops before any call' ($f.error -match 'SiteCompanyMap must be' -and $Mock.Calls.Count -eq 0) $f.error
Reset-World; $f = Invoke-Flow -Swap '$PlannerCategoryId = 6 ' -With '$PlannerCategoryId = 7 '
Check 'a category name and number that disagree stop the run' ($f.error -match "doesn't match PlannerCategory 'Security', which is 6") $f.error
Reset-World; $f = Invoke-Flow @{ preview = 'maybe' }
Check 'an unclear preview value stops the run' ($f.error -match 'preview must be true or false') $f.error
Reset-World; $TW.cards = @(@{ productId = 10; companyId = 2; subject = 'Patch Compliance Report' }, @{ productId = 12; companyId = 2; subject = 'Patch Compliance Report' }, @{ productId = 15; companyId = 2; subject = 'Patch Compliance Report'; isDeleted = $true })
$f = Invoke-Flow @{ preview = $false }
Check 'duplicates: newest live card updated, the other reported' (@(Get-Calls 'PATCH' '*/v2/product/12').Count -eq 1 -and @(Get-Calls 'PATCH' '*').Count -eq 1 -and $f.c.out.duplicateCards[0].extraCardIds[0] -eq 10) (Show-Calls)
Reset-World; $TW.devices.s3 = @(1..30 | ForEach-Object { TDev ('F-{0:d2}' -f $_) 'InstallError' }); $TW.devices.s3 = @($TW.devices.s3 | Select-Object -First 30)
$f = Invoke-Flow; $fb = @($f.c.out.clients | Where-Object { $_.companyId -eq 2 })[0].body
Check 'a long list is cut short but counted in full' ($fb.Contains('failed to install (30):') -and $fb.Contains('F-25 and 5 more.') -and $fb.Contains('compliance: 0%')) $fb

# ---- failures ----
Reset-World; $TW.fail['GET */site/s2/devices*'] = 400; $f = Invoke-Flow @{ preview = $false }
Check 'a client whose devices could not all be read keeps its old card' ($f.c.out.status -eq 'incomplete' -and @($f.c.out.failedClients).Count -eq 1 -and @(Writes).Count -eq 1) $f.c.out.message
Reset-World; $TW.fail['GET */devices*'] = 400; $f = Invoke-Flow
Check 'no devices readable fails the run' ($f.error -match "Couldn't read any client") $f.error
Reset-World; $TW.fail['POST */v2/product'] = 400; $f = Invoke-Flow @{ preview = $false }
Check 'every write failing fails the run, once per client' ($f.error -match '^No card could be written' -and @(Get-Calls 'POST' '*/v2/product').Count -eq 2) $f.error
Reset-World; $Mock.Secrets = @{}; $f = Invoke-Flow
Check 'missing keys are named' ($f.error -match 'CloudRadial-BaseUrl') $f.error
$r = Invoke-Step 'node-cards' $null
Check 'a later step run on its own stops' ($r.error -match 'Run the workflow from the start')
Complete-Test
