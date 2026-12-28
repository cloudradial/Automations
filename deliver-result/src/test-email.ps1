# Strict-mode harness for the Deliver Result email step.
# Runs the step exactly as it is in deliver-result-email.yml (and in ../../weekly-fleet-audit/weekly-fleet-audit.yml)
# with the runner Key Vault, Postmark, Start-Sleep and node I/O mocked (_shared/tests/mock.ps1). Placeholder data only.
# Test variables start with T, so a step variable never hides one from the mocks.
# Usage: pwsh -NoProfile -File deliver-result/src/test-email.ps1   (needs node and js-yaml, as test.ps1 does)
. (Join-Path $PSScriptRoot '..\..\_shared\tests\mock.ps1')

$node = (Get-Command node -ErrorAction Stop).Source
& $node (Join-Path $PSScriptRoot 'build.js') --check
if ($LASTEXITCODE -ne 0) { Write-Host 'FAIL a .yml is out of date: run node src/build.js' -ForegroundColor Red; exit 1 }
$js = "const y=(()=>{try{return require('js-yaml')}catch{return require(process.env.JS_YAML_PATH)}})();const a=y.load(require('fs').readFileSync(process.argv[1],'utf8')).definition.activities;console.log(JSON.stringify({p:a.find(x=>x.id===process.argv[2]).properties,types:a.map(x=>x.type)}));"
$TFlow = (& $node -e $js (Join-Path $PSScriptRoot '..\deliver-result-email.yml') 'node-email') | ConvertFrom-Json
$TAudit = (& $node -e $js (Join-Path $PSScriptRoot '..\..\weekly-fleet-audit\weekly-fleet-audit.yml') 'node-deliver') | ConvertFrom-Json
$TSource = (Get-Content -Raw (Join-Path $PSScriptRoot 'send-email.ps1')).Replace("`r`n", "`n").Trim()

$global:NodeIn = $null; $global:NodeOut = $null
function Get-NodeInput { return $global:NodeIn }
function Set-NodeOutput { param($o) $global:NodeOut = $o }
function TJ { param($h) return ($h | ConvertTo-Json -Depth 10 | ConvertFrom-Json) }

$TPm = 'https://api.postmarkapp.com'
$TSecrets = @{ 'Postmark-ServerToken' = 'pm-token'; 'Postmark-FromEmail' = 'alerts@examplemsp.example' }
# A tiny Postmark: every accepted email is searchable afterwards by its metadata.
$TS = @{ sent = (New-Object System.Collections.ArrayList); fail = 0; saveFirst = $false; searchFail = 0; hideFor = 0; errorCode = 0 }
$THandler = {
    param($c, $n)
    if ($c.Method -eq 'POST' -and $c.Uri -eq "$TPm/email") {
        $b = [Text.Encoding]::UTF8.GetString([byte[]]$c.BodyObj) | ConvertFrom-Json
        if ($TS.errorCode) { return [pscustomobject]@{ ErrorCode = $TS.errorCode; Message = 'Inactive recipient' } }
        $m = TJ @{ MessageID = "msg-$($TS.sent.Count + 1)"; Subject = $b.Subject; Metadata = $b.Metadata; ReceivedAt = [DateTimeOffset]::UtcNow.ToOffset([timespan]::FromHours(-5)).ToString('o') }
        if (-not $TS.fail -or $TS.saveFirst) { $null = $TS.sent.Add($m) }
        if ($TS.fail) { New-HttpError $TS.fail '{"ErrorCode":300,"Message":"Nope"}' }
        return [pscustomobject]@{ ErrorCode = 0; Message = 'OK'; MessageID = $m.MessageID }
    }
    if ($c.Method -eq 'GET' -and $c.Uri -like "$TPm/messages/outbound?*") {
        if ($TS.searchFail) { New-HttpError $TS.searchFail '{"ErrorCode":10,"Message":"No access"}' }
        if ($c.Uri -notmatch 'count=\d+&offset=0' -or $c.Uri -notmatch 'metadata_deliverref=[0-9a-f]{16}$') { throw "bad search: $($c.Uri)" }
        if ($n -le $TS.hideFor) { return [pscustomobject]@{ TotalCount = 0; Messages = @() } }
        return [pscustomobject]@{ TotalCount = $TS.sent.Count; Messages = @($TS.sent) }   # filter ignored on purpose
    }
    throw "Unexpected call: $($c.Method) $($c.Uri)"
}
$TBase = @{ preview = $false; toEmail = @('team@contoso.example', 'lead@contoso.example'); subject = 'Weekly check'; body = "<p>Two devices</p>" }
function Invoke-T {
    param([hashtable]$With = @{}, [string[]]$Without = @(), [switch]$Keep, [hashtable]$State = @{}, [hashtable]$Secrets = $TSecrets)
    if (-not $Keep) { $TS.sent.Clear() }
    $TS.fail = 0; $TS.saveFirst = $false; $TS.searchFail = 0; $TS.hideFor = 0; $TS.errorCode = 0
    foreach ($k in $State.Keys) { $TS[$k] = $State[$k] }
    Reset-Mock $Secrets $THandler
    $b = $TBase.Clone(); foreach ($k in $With.Keys) { $b[$k] = $With[$k] }; foreach ($k in $Without) { $b.Remove($k) }
    $global:NodeIn = TJ $b; $global:NodeOut = $null; $err = ''
    try { $null = & ([scriptblock]::Create("Set-StrictMode -Version Latest`n" + $TFlow.p.script)) } catch { $err = [string]$_.Exception.Message }
    $posts = @($Mock.Calls | Where-Object { $_.Method -eq 'POST' })
    return @{ out = $(if ($null -ne $global:NodeOut) { TJ $global:NodeOut }); error = $err; sends = $posts.Count; body = $(if ($posts.Count) { [Text.Encoding]::UTF8.GetString([byte[]]$posts[0].BodyObj) | ConvertFrom-Json }) }
}
function TSay { param($r) return "err=[$($r.error)] sends=$($r.sends) out=$($r.out | ConvertTo-Json -Depth 6 -Compress)" }

Check 'the step is never retried by AutomationAI' ($TFlow.p.retryCount -eq 0 -and $TAudit.p.retryCount -eq 0)
Check 'the test input is a preview' (($TFlow.p.testInput | ConvertFrom-Json).preview -eq $true)
Check 'Weekly Fleet Audit has the same step, and no agent' ($TAudit.p.script.Replace("`r`n", "`n").Trim().EndsWith($TSource) -and $TAudit.types -notcontains 'agent') "$($TAudit.types)"

$r = Invoke-T @{ preview = $true }; Check 'preview sends nothing' ($r.out.status -eq 'preview' -and -not $r.out.delivered -and $r.sends -eq 0 -and -not $r.error) (TSay $r)
$r = Invoke-T -Without preview; Check 'no preview input means preview' ($r.out.status -eq 'preview' -and $r.sends -eq 0) (TSay $r)
$r = Invoke-T @{ preview = '{{ nodes.x.output.preview }}' }; Check 'an unfilled preview binding means preview' ($r.out.status -eq 'preview' -and $r.sends -eq 0) (TSay $r)
$r = Invoke-T; Check 'live sends one email' ($r.out.status -eq 'sent' -and $r.out.delivered -and $r.sends -eq 1 -and $r.out.emailMessageId -eq 'msg-1') (TSay $r)
Check 'request: sender, people, HTML body, stream and code' ($r.body.From -eq 'alerts@examplemsp.example' -and $r.body.To -eq 'team@contoso.example,lead@contoso.example' -and $r.body.HtmlBody -eq '<p>Two devices</p>' -and -not $r.body.PSObject.Properties['TextBody'] -and $r.body.MessageStream -eq 'outbound' -and $r.body.Metadata.deliverref -match '^[0-9a-f]{16}$') ($r.body | ConvertTo-Json -Compress)
$r = Invoke-T -Keep; Check 'a repeated run sends nothing' ($r.out.status -eq 'duplicate' -and $r.sends -eq 0 -and $r.out.emailMessageId -eq 'msg-1') (TSay $r)
$r = Invoke-T @{ toEmail = 'LEAD@contoso.example; team@contoso.example' } -Keep; Check 'the same people in another order or case is a repeat' ($r.out.status -eq 'duplicate') (TSay $r)
$r = Invoke-T @{ preview = $true } -Keep; Check 'preview reports a repeat' ($r.out.status -eq 'duplicate' -and -not $r.out.delivered) (TSay $r)
$r = Invoke-T @{ body = '<p>Three devices</p>' } -Keep; Check 'new content under the same subject is sent' ($r.out.status -eq 'sent') (TSay $r)
$null = Invoke-T; $r = Invoke-T @{ toEmail = 'someone@contoso.example' } -Keep; Check 'other people get their own email' ($r.out.status -eq 'sent') (TSay $r)
$null = Invoke-T @{ deliveryKey = 'k1' }; $r = Invoke-T @{ deliveryKey = 'k1'; body = 'changed' } -Keep; Check 'deliveryKey matches when the content changes' ($r.out.status -eq 'duplicate') (TSay $r)
$null = Invoke-T; $r = Invoke-T @{ duplicateMinutes = 0 } -Keep; Check 'duplicateMinutes 0 turns the check off' ($r.out.status -eq 'sent' -and $r.sends -eq 1) (TSay $r)
$null = Invoke-T; $TS.sent[0].ReceivedAt = [DateTimeOffset]::UtcNow.AddMinutes(-90).ToOffset([timespan]::FromHours(-5)).ToString('o')
$r = Invoke-T -Keep; Check 'the same email 90 minutes ago is not a repeat' ($r.out.status -eq 'sent') (TSay $r)

$r = Invoke-T -State @{ fail = 503 }; Check 'a server error is never resent' ($r.sends -eq 1 -and $r.out.status -eq 'failed' -and $r.error -match 'may have been sent') (TSay $r)
$r = Invoke-T -State @{ fail = 504; saveFirst = $true; hideFor = 2 }; Check 'accepted but answered with an error: found, not resent' ($r.sends -eq 1 -and $r.out.status -eq 'sent' -and $r.out.emailMessageId -eq 'msg-1' -and @($r.out.warnings).Count -eq 1) (TSay $r)
$r = Invoke-T -State @{ fail = 429 }; Check 'too many requests: one try, plain failure' ($r.sends -eq 1 -and $r.out.status -eq 'failed' -and $r.error -notmatch 'may have been') (TSay $r)
$r = Invoke-T -State @{ fail = 422 }; Check "a refusal gives Postmark's reason" ($r.sends -eq 1 -and $r.error -match 'Nope \(HTTP 422\)' -and $r.error -notmatch 'may have been') (TSay $r)
$r = Invoke-T -State @{ errorCode = 406 }; Check 'a refusal inside a 200 fails' ($r.sends -eq 1 -and $r.out.status -eq 'failed' -and $r.error -match 'Inactive recipient') (TSay $r)
$r = Invoke-T -State @{ searchFail = 401 }; Check 'a search that fails warns and still sends once' ($r.sends -eq 1 -and $r.out.status -eq 'sent' -and "$($r.out.warnings)" -match "Couldn't check") (TSay $r)

foreach ($t in @(@('no recipient', @{ toEmail = '' }, 'Pass toEmail'), @('bad recipient', @{ toEmail = 'team@contoso.example, nope' }, 'nope'), @('bad cc', @{ cc = 'nope' }, 'cc has'), @('no subject', @{ subject = '' }, 'subject'), @('no body', @{ body = '' }, 'body'),
        @('ticket channel', @{ channel = 'psa' }, 'Create ticket once'), @('51 people', @{ toEmail = @(1..51 | ForEach-Object { "p$_@contoso.example" }) }, 'at most 50'))) {
    foreach ($pv in @($true, $false)) { $r = Invoke-T ($t[1] + @{ preview = $pv }); Check "$($t[0]) stops the run (preview $pv)" ($r.out.status -eq 'failed' -and $r.sends -eq 0 -and $r.error -match $t[2]) (TSay $r) }
}
$r = Invoke-T @{ preview = $true } -Secrets @{}; Check 'missing secrets are named, in preview too' ($r.error -match 'Postmark-ServerToken, Postmark-FromEmail') (TSay $r)
$r = Invoke-T @{ fromEmail = 'desk@examplemsp.example'; messageStream = 'reports'; cc = 'team@contoso.example, boss@contoso.example'; body = "Free < 5%`nLine 2" }
Check 'sender, stream, cc without repeats, and plain text' ($r.body.From -eq 'desk@examplemsp.example' -and $r.body.MessageStream -eq 'reports' -and $r.body.Cc -eq 'boss@contoso.example' -and $r.body.TextBody -eq "Free < 5%`nLine 2" -and -not $r.body.PSObject.Properties['HtmlBody']) ($r.body | ConvertTo-Json -Compress)
Complete-Test
