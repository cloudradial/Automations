# Checks that a script read from stdin parses. Run by test.js for every PowerShell step in the workflow.
$errors = $null
$null = [System.Management.Automation.Language.Parser]::ParseInput([Console]::In.ReadToEnd(), [ref]$null, [ref]$errors)
foreach ($e in $errors) { Write-Host "line $($e.Extent.StartLineNumber): $($e.Message)" }
if ($errors.Count -gt 0) { exit 1 }
