# Secrets (runner Key Vault): CloudRadial-BaseUrl, CloudRadial-PublicKey, CloudRadial-PrivateKey.
$ErrorActionPreference = 'Stop'
function Get-Secret { param([string]$Name) Get-AzKeyVaultSecret -VaultName $env:RUNNER_KV_NAME -Name $Name -AsPlainText -ErrorAction SilentlyContinue }
$BaseUrl = Get-Secret 'CloudRadial-BaseUrl'; $PublicKey = Get-Secret 'CloudRadial-PublicKey'; $PrivateKey = Get-Secret 'CloudRadial-PrivateKey'
$missing = @(@{ n = 'CloudRadial-BaseUrl'; v = $BaseUrl }, @{ n = 'CloudRadial-PublicKey'; v = $PublicKey }, @{ n = 'CloudRadial-PrivateKey'; v = $PrivateKey } | Where-Object { [string]::IsNullOrWhiteSpace($_.v) } | ForEach-Object { $_.n })
if ($missing.Count) { $m = "Please add these secrets to your runner Key Vault and run again: $($missing -join ', ')"; Set-NodeOutput @{ status = 'error'; message = $m }; throw $m }
$base = $BaseUrl.TrimEnd('/')
$headers = @{ Authorization = 'Basic ' + [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("${PublicKey}:${PrivateKey}")); Accept = 'application/json'; 'Content-Type' = 'application/json' }
function Get-Rows { param([string]$Path, [string]$Filter, [string]$Select)
    $q = '$filter=' + [uri]::EscapeDataString($Filter); if ($Select) { $q += '&$select=' + $Select }
    return @((Invoke-RestMethod -Method Get -Uri "$base$Path`?$q&`$top=50" -Headers $headers).value)
}
function Send-Post { param([string]$Path, $Body)
    $json = ConvertTo-Json -InputObject $Body -Depth 6
    return Invoke-RestMethod -Method Post -Uri "$base$Path" -Headers $headers -Body ([Text.Encoding]::UTF8.GetBytes($json))
}
function Get-Q { param([string]$v) "'" + $v.Replace("'", "''") + "'" }
# The setup state passes from step to step as JSON: confirm, companyId, blocked, blockMessage and one record per thing to set up.
function Read-State { $s = Get-NodeInput -Name 'state'; if ($s -is [string]) { $s = $s | ConvertFrom-Json }; return $s }
function Write-State { param($st, [string]$msg) Set-NodeOutput ([ordered]@{ stateJson = (ConvertTo-Json -InputObject $st -Depth 8 -Compress); companyId = $st.companyId; message = $msg }) }
# Runs the create for every record of these kinds that is still 'create': preview -> 'would create', stopped -> 'not attempted'.
function Invoke-Creates { param($st, [string[]]$Kinds, [scriptblock]$Create)
    foreach ($r in @($st.records | Where-Object { $Kinds -contains $_.kind -and $_.action -eq 'create' })) {
        if ($st.blocked) { $r.action = 'not attempted'; $r.note = $st.blockMessage; continue }
        if (-not $st.confirm) { $r.action = 'would create'; continue }
        try { $note = & $Create $r; $r.action = 'created'; if ($note) { $r.note = [string]$note } }
        catch { $r.action = 'failed'; $r.note = $_.Exception.Message }
    }
}
