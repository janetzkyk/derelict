# DERELICT: gezielte Tests nach docs/TESTPLAN.md.
#   .\tools\run_tests.ps1                         Vorschlag aus git diff (nur anzeigen)
#   .\tools\run_tests.ps1 -Files scenes/items/thrown_bottle.gd -Run   Vorschlag für diese Dateien ausführen
#   .\tools\run_tests.ps1 -Select impact:items -Run                    Auswahl direkt ausführen (alle Suiten mit Treffern)
#   .\tools\run_tests.ps1 -Full                   voller Lauf (all, p2, art, restart, menu), Pflicht vor EXE-Export
# Optionen: -Depth 2 (eine Ecke weiter), -Godot <Pfad zur Konsolen-EXE>
param(
	[string[]]$Files = @(),
	[string]$Select = "",
	[switch]$Run,
	[switch]$Full,
	[int]$Depth = 1,
	[string]$Godot = "D:\Godot\Godot_v4.7.2-stable_win64_console.exe"
)

# Godot schreibt Warnungen nach stderr; in PowerShell 5.1 darf das den Lauf nicht abbrechen.
$ErrorActionPreference = "Continue"
$project = Split-Path -Parent $PSScriptRoot
$suiteOrder = @("p1", "p2", "art", "restart", "menu")
$fullArgs = @{ p1 = "--test=all"; p2 = "--test=p2"; art = "--test=art"; restart = "--test=restart"; menu = "--test=menu" }

function Invoke-Suite([string]$argLine) {
	$argList = @("--headless", "--fixed-fps", "60", "--path", $project, "--") + ($argLine -split " ")
	Write-Host "`n>> $argLine" -ForegroundColor Cyan
	$watch = [Diagnostics.Stopwatch]::StartNew()
	$output = & $Godot @argList 2>&1 | ForEach-Object { "$_" }
	$code = $LASTEXITCODE
	$output | Where-Object { $_ -match "^(PASS|FAIL)|^====|^Auswahl|SCRIPT ERROR" } | ForEach-Object {
		if ($_ -match "^FAIL|SCRIPT ERROR") { Write-Host $_ -ForegroundColor Red } else { Write-Host $_ }
	}
	Write-Host ("   exit {0}, {1:N0} s" -f $code, $watch.Elapsed.TotalSeconds)
	return $code
}

$runs = @()
if ($Full) {
	$runs = $suiteOrder | ForEach-Object { $fullArgs[$_] }
} else {
	$toolArgs = @("--headless", "--path", $project, "--script", "res://tools/test_impact.gd", "--", "--depth=$Depth")
	if ($Select -ne "") { $toolArgs += "--select=$Select" }
	elseif ($Files.Count -gt 0) { $toolArgs += "--files=" + ($Files -join ",") }
	$report = & $Godot @toolArgs 2>&1 | ForEach-Object { "$_" }
	$report | Where-Object { $_ -notmatch "^Godot Engine|^(WARNING|ERROR|\s+at:)" } | ForEach-Object { Write-Host $_ }
	$runs = $report | Where-Object { $_ -match "^RUN: " } | ForEach-Object { $_.Substring(5).Trim() }
}

if (-not $Run -and -not $Full) {
	if ($runs.Count -gt 0) { Write-Host "`nMit -Run ausführen." -ForegroundColor Yellow }
	exit 0
}
$failed = 0
foreach ($r in $runs) {
	if ((Invoke-Suite $r) -ne 0) { $failed++ }
}
Write-Host ("`n{0} Läufe, {1} fehlgeschlagen" -f $runs.Count, $failed) -ForegroundColor ($(if ($failed -gt 0) { "Red" } else { "Green" }))
exit $failed
