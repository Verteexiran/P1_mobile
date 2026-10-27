# scripts/check.ps1 - one-command truth check (does not depend on what Cline says)
# Run from the repository root:  powershell -ExecutionPolicy Bypass -File .\scripts\check.ps1
# Add -SkipBuild to skip the slow APK build.
param([switch]$SkipBuild)

$root = Split-Path -Parent $PSScriptRoot
$py = Join-Path $root "backend\.venv\Scripts\python.exe"
$script:results = @()

function Run-Check {
    param([string]$Name, [string]$Dir, [scriptblock]$Cmd, [switch]$Soft)
    Write-Host ""
    Write-Host "=== $Name ===" -ForegroundColor Cyan
    Push-Location (Join-Path $root $Dir)
    $global:LASTEXITCODE = 0
    $out = & $Cmd 2>&1 | Out-String
    $code = $LASTEXITCODE
    Pop-Location
    $lines = $out -split "`r?`n" | Where-Object { $_.Trim() }
    $tail = ($lines | Select-Object -Last 3) -join " | "
    if ($code -eq 0) { $status = "PASS" } elseif ($Soft) { $status = "WARN" } else { $status = "FAIL" }
    Write-Host "$status (exit $code)"
    $script:results += [pscustomobject]@{ Check = $Name; Status = $status; Exit = $code; Last = $tail }
}

Run-Check "backend: pytest"         "backend" { & $py -m pytest -q }
Run-Check "backend: ruff check"     "backend" { & $py -m ruff check . }
Run-Check "backend: ruff format"    "backend" { & $py -m ruff format --check . } -Soft
Run-Check "mobile: flutter analyze" "mobile"  { flutter analyze }
Run-Check "mobile: dart format"     "mobile"  { dart format --output=none --set-exit-if-changed . }
Run-Check "mobile: flutter test"    "mobile"  { flutter test }
if (-not $SkipBuild) {
    Run-Check "mobile: apk debug build" "mobile" { flutter build apk --debug -t lib/main.dart }
}

Write-Host ""
Write-Host "=== git ===" -ForegroundColor Cyan
Push-Location $root
$branch = git rev-parse --abbrev-ref HEAD
$dirty = (git status --short | Measure-Object -Line).Lines
Pop-Location
Write-Host "branch: $branch, uncommitted files: $dirty"

Write-Host ""
$script:results | Format-Table Check, Status, Exit -AutoSize
$failed = @($script:results | Where-Object { $_.Status -eq "FAIL" })
if ($failed.Count -eq 0) {
    Write-Host "RESULT: ALL REQUIRED CHECKS PASS" -ForegroundColor Green
    exit 0
}
Write-Host "RESULT: $($failed.Count) CHECK(S) FAILED" -ForegroundColor Red
$failed | ForEach-Object { Write-Host (" - " + $_.Check + ": " + $_.Last) }
exit 1