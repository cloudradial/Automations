$ErrorActionPreference = 'Stop'

# Reads a field that may be missing. The runner uses strict mode, where reading a missing field stops the step,
# and KnowBe4 leaves out fields that don't apply (its users have no name, its enrollments no user_id or due_date).
function Get-KbProp {
  param($Object, [string]$Name)
  if ($null -eq $Object) { return $null }
  if ($Object -is [System.Collections.IDictionary]) { if ($Object.Contains($Name)) { return $Object[$Name] }; return $null }
  $p = $Object.PSObject.Properties[$Name]
  if ($p) { return $p.Value }
  return $null
}
function Get-KbText { param($Object, [string]$Name) return ([string](Get-KbProp $Object $Name)).Trim() }

$kb4ApiUrl = Get-AzKeyVaultSecret -VaultName $env:RUNNER_KV_NAME -Name 'KnowBe4-ApiUrl' -AsPlainText -ErrorAction SilentlyContinue
$kb4ApiKey = Get-AzKeyVaultSecret -VaultName $env:RUNNER_KV_NAME -Name 'KnowBe4-ApiKey' -AsPlainText -ErrorAction SilentlyContinue

$missing = @()
if ([string]::IsNullOrWhiteSpace($kb4ApiUrl)) { $missing += 'KnowBe4-ApiUrl' }
if ([string]::IsNullOrWhiteSpace($kb4ApiKey)) { $missing += 'KnowBe4-ApiKey' }
if ($missing.Count -gt 0) {
  $message = "Please add the following secret(s) to your runner Key Vault and re-run this workflow: $($missing -join ', ')"
  Set-NodeOutput @{ status = 'error'; message = $message }
  throw $message
}

# Strip any region label like "https://us.api.knowbe4.com (US)" -> first token, no trailing slash
$baseUrl = ($kb4ApiUrl.Trim() -split '\s+')[0].TrimEnd('/')
$headers = @{ Authorization = "Bearer $kb4ApiKey"; Accept = 'application/json' }

function Get-Kb4PagedArray {
  param([Parameter(Mandatory = $true)][string]$Path)
  $page = 1
  $perPage = 100
  $all = [System.Collections.Generic.List[object]]::new()
  while ($true) {
    $sep = if ($Path -match '\?') { '&' } else { '?' }
    $uri = "$baseUrl$Path${sep}page=$page&per_page=$perPage"
    # Assign first: @(Invoke-RestMethod ...) keeps a JSON array as one item, so a whole page counted as one row
    # and the later pages were never read.
    $response = Invoke-RestMethod -Method Get -Uri $uri -Headers $headers
    $batch = @($response | Where-Object { $null -ne $_ })
    foreach ($row in $batch) { [void]$all.Add($row) }
    if ($batch.Count -lt $perPage) { break }
    $page++
  }
  $all.ToArray()
}

$users = @(Get-Kb4PagedArray -Path '/v1/users')
$enrollments = @(Get-Kb4PagedArray -Path '/v1/training/enrollments')

$userMap = @{}
foreach ($u in $users) {
  $id = Get-KbText $u 'id'
  if ($id) { $userMap[$id] = $u }
}

$grouped = @{}
$incompleteEnrollmentCount = 0

foreach ($e in $enrollments) {
  # Incomplete = not completed and status is not passed/completed
  $status = Get-KbText $e 'status'
  if ((Get-KbText $e 'completion_date') -or $status -match '(?i)complete|passed') { continue }

  $enrolled = Get-KbProp $e 'user'
  $userId = Get-KbText $e 'user_id'
  if (-not $userId) { $userId = Get-KbText $enrolled 'id' }
  if (-not $userId) { continue }

  if (-not $grouped.ContainsKey($userId)) {
    $user = if ($userMap.ContainsKey($userId)) { $userMap[$userId] } else { $enrolled }
    $displayName = Get-KbText $user 'name'
    if (-not $displayName) { $displayName = "$(Get-KbText $user 'first_name') $(Get-KbText $user 'last_name')".Trim() }
    if (-not $displayName) { $displayName = "User $userId" }
    $grouped[$userId] = [ordered]@{
      userId = $userId
      userName = $displayName
      email = Get-KbText $user 'email'
      courses = [System.Collections.Generic.List[object]]::new()
    }
  }

  $courseName = Get-KbText $e 'campaign_name'
  if (-not $courseName) { $courseName = Get-KbText $e 'module_name' }
  if (-not $courseName) { $courseName = 'Unknown Course' }
  [void]$grouped[$userId].courses.Add([pscustomobject]@{
    courseName = $courseName
    status = $status
    enrollmentDate = Get-KbText $e 'enrollment_date'
    dueDate = Get-KbText $e 'due_date'
  })
  $incompleteEnrollmentCount++
}

$resultUsers = foreach ($key in $grouped.Keys) {
  $entry = $grouped[$key]
  $courses = @($entry.courses.ToArray())
  $assetName = if ($entry.email) { $entry.email } else { $entry.userName }

  [pscustomobject]@{
    userId = [string]$entry.userId
    userName = [string]$entry.userName
    email = [string]$entry.email
    assetName = [string]$assetName
    courseCount = $courses.Count
    coursesText = [string](($courses | ForEach-Object { $_.courseName }) -join '; ')
    traitsJson = ([ordered]@{
      source = 'KnowBe4'
      knowBe4UserId = [string]$entry.userId
      userName = [string]$entry.userName
      email = [string]$entry.email
      incompleteCourseCount = $courses.Count
      incompleteCourses = $courses
    } | ConvertTo-Json -Depth 10 -Compress)
  }
}

$resultUsers = @($resultUsers | Where-Object { $null -ne $_ } | Sort-Object userName, email)

Set-NodeOutput @{
  status = 'success'
  message = "Found $($resultUsers.Count) users with $incompleteEnrollmentCount incomplete KnowBe4 enrollments"
  users = @($resultUsers)
  count = $resultUsers.Count
  enrollmentCount = $incompleteEnrollmentCount
}
