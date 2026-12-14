$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$PocRoot = (Resolve-Path (Join-Path $ScriptDir "..")).Path
$ExamplesDir = Join-Path $PocRoot "examples\gemara-dogfooding"

$ControlCatalog = Get-Content (Join-Path $ExamplesDir "control-catalog.yaml") -Raw
$Policy = Get-Content (Join-Path $ExamplesDir "policy.yaml") -Raw
$Pinned = Get-Content (Join-Path $PocRoot "pinned-sources.json") -Raw | ConvertFrom-Json

$RequiredControls = @("CTL-CUE-FMT.1", "CTL-GEMARA-TEST.1", "CTL-SDK-UNIT-TEST.1", "CTL-SDK-LOAD-CHECK.1", "CTL-POC-SCHEMA.1")
$Errors = @()

foreach ($id in $RequiredControls) {
    if ($ControlCatalog -notmatch [regex]::Escape($id)) {
        $Errors += "Missing requirement $id in control-catalog.yaml"
    }
    if ($Policy -notmatch [regex]::Escape($id)) {
        $Errors += "Missing requirement-id $id in policy.yaml"
    }
}

if (-not $Pinned.sources.gemara.commit -or -not $Pinned.sources.'go-gemara'.commit) {
    $Errors += "pinned-sources.json is missing gemara or go-gemara commit SHAs"
}

if ($Errors.Count -gt 0) {
    $Errors | ForEach-Object { Write-Error $_ }
    exit 1
}

Write-Host "POC offline consistency check passed (5 controls/plans verified, pinned-sources.json valid)."
exit 0
