$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$VerifyScript = Join-Path $ScriptDir "verify.ps1"

$TempOut = Join-Path ([System.IO.Path]::GetTempPath()) ("gemara poc test " + [Guid]::NewGuid().ToString("N").Substring(0,6))
$FakeGemara = Join-Path $TempOut "gemara"
$FakeGoGemara = Join-Path $TempOut "go-gemara"
New-Item -ItemType Directory -Path $FakeGemara, $FakeGoGemara -Force | Out-Null

try {
    # Case 1: All checks pass (output path with spaces)
    $OutPass = Join-Path $TempOut "out pass"
    $PassRunner = {
        param($id, $wd, $cmd)
        return [PSCustomObject]@{ Result="Passed"; ExitCode=0; Message="ok" }
    }
    & $VerifyScript -GemaraPath $FakeGemara -GoGemaraPath $FakeGoGemara -OutDir $OutPass -CommandRunner $PassRunner
    if ($LASTEXITCODE -ne 0) { throw "Expected exit 0 for passing fixture, got $LASTEXITCODE" }
    $eval = Get-Content (Join-Path $OutPass "evaluation-log.yaml") -Raw
    $audit = Get-Content (Join-Path $OutPass "audit-log.yaml") -Raw
    if ($eval -notmatch "result: Passed") { throw "Expected Passed in evaluation-log.yaml" }
    if ($audit -notmatch "type: Observation") { throw "Expected Observation in audit-log.yaml" }

    # Case 2: One check fails, others still run, audit records Gap, nonzero exit
    $OutFail = Join-Path $TempOut "out fail"
    $FailRunner = {
        param($id, $wd, $cmd)
        if ($id -eq "CTL-CUE-FMT.1") {
            return [PSCustomObject]@{ Result="Failed"; ExitCode=1; Message="format error" }
        }
        return [PSCustomObject]@{ Result="Passed"; ExitCode=0; Message="ok" }
    }
    $null = & $VerifyScript -GemaraPath $FakeGemara -GoGemaraPath $FakeGoGemara -OutDir $OutFail -CommandRunner $FailRunner
    if ($LASTEXITCODE -eq 0) { throw "Expected nonzero exit for failing fixture" }
    $evalFail = Get-Content (Join-Path $OutFail "evaluation-log.yaml") -Raw
    $auditFail = Get-Content (Join-Path $OutFail "audit-log.yaml") -Raw
    if ($evalFail -notmatch "result: Failed") { throw "Expected result: Failed in evaluation-log.yaml" }
    if ($evalFail -notmatch "CTL-POC-SCHEMA\.1") { throw "Expected remaining checks to run after failure" }
    if ($auditFail -notmatch "type: Gap") { throw "Expected Gap in audit-log.yaml" }

    Write-Host "Fixture tests passed (all-pass with spaces in path, failure-continuation + Gap)."
} finally {
    if (Test-Path $TempOut) { Remove-Item -Recurse -Force $TempOut -ErrorAction SilentlyContinue }
}
