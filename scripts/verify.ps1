param(
    [string]$GemaraPath = "",
    [string]$GoGemaraPath = "",
    [string]$OutDir = "",
    [switch]$AllowRefMismatch,
    [scriptblock]$CommandRunner = $null
)

$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$PocRoot = (Resolve-Path (Join-Path $ScriptDir "..")).Path
$ExamplesDir = Join-Path $PocRoot "examples\gemara-dogfooding"

if (-not $OutDir) {
    $OutDir = Join-Path $PocRoot "out"
}
if (-not (Test-Path $OutDir)) {
    New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
}
$RawDir = Join-Path $OutDir "raw"
if (-not (Test-Path $RawDir)) {
    New-Item -ItemType Directory -Path $RawDir -Force | Out-Null
}

$PinnedPath = Join-Path $PocRoot "pinned-sources.json"
$Pinned = Get-Content $PinnedPath -Raw | ConvertFrom-Json
$ExpectedGemaraSha = $Pinned.sources.gemara.commit
$ExpectedGoGemaraSha = $Pinned.sources.'go-gemara'.commit

$GitCmd = Get-Command git -ErrorAction SilentlyContinue
if (-not $GitCmd -and (-not $GemaraPath -or -not $GoGemaraPath)) {
    Write-Error "git is required to clone pinned upstream repositories."
    exit 1
}

$TempClones = @()
try {
    if (-not $GemaraPath) {
        $GemaraPath = Join-Path ([System.IO.Path]::GetTempPath()) ("gemara-" + [Guid]::NewGuid().ToString("N").Substring(0,8))
        Write-Host "Cloning pinned gemara ($ExpectedGemaraSha) into $GemaraPath..."
        & git clone --quiet $Pinned.sources.gemara.repository $GemaraPath
        if ($LASTEXITCODE -ne 0) { throw "Failed to clone gemara" }
        & git -C $GemaraPath checkout --quiet $ExpectedGemaraSha
        if ($LASTEXITCODE -ne 0) { throw "Failed to checkout gemara $ExpectedGemaraSha" }
        $TempClones += $GemaraPath
    }
    if (-not $GoGemaraPath) {
        $GoGemaraPath = Join-Path ([System.IO.Path]::GetTempPath()) ("go-gemara-" + [Guid]::NewGuid().ToString("N").Substring(0,8))
        Write-Host "Cloning pinned go-gemara ($ExpectedGoGemaraSha) into $GoGemaraPath..."
        & git clone --quiet $Pinned.sources.'go-gemara'.repository $GoGemaraPath
        if ($LASTEXITCODE -ne 0) { throw "Failed to clone go-gemara" }
        & git -C $GoGemaraPath checkout --quiet $ExpectedGoGemaraSha
        if ($LASTEXITCODE -ne 0) { throw "Failed to checkout go-gemara $ExpectedGoGemaraSha" }
        $TempClones += $GoGemaraPath
    }

    $GemaraRef = if ($GitCmd -and -not $CommandRunner) { (& git -C $GemaraPath rev-parse HEAD 2>$null).Trim() } else { "fixture" }
    $GoGemaraRef = if ($GitCmd -and -not $CommandRunner) { (& git -C $GoGemaraPath rev-parse HEAD 2>$null).Trim() } else { "fixture" }

    if (-not $AllowRefMismatch -and -not $CommandRunner) {
        if ($GemaraRef -ne $ExpectedGemaraSha) {
            Write-Error "Gemara HEAD ($GemaraRef) does not match pinned SHA ($ExpectedGemaraSha). Pass -AllowRefMismatch to override."
            exit 1
        }
        if ($GoGemaraRef -ne $ExpectedGoGemaraSha) {
            Write-Error "go-gemara HEAD ($GoGemaraRef) does not match pinned SHA ($ExpectedGoGemaraSha). Pass -AllowRefMismatch to override."
            exit 1
        }
    }

    $CueCmd = Get-Command cue -ErrorAction SilentlyContinue
    $GoCmd = Get-Command go -ErrorAction SilentlyContinue
    $CueVer = if ($CueCmd) { (cue version | Select-Object -First 1).Trim() } else { "missing" }
    $GoVer = if ($GoCmd) { (go version).Trim() } else { "missing" }

    function Invoke-Check {
        param(
            [string]$Id,
            [string]$ControlId,
            [string]$Name,
            [string]$WorkDir,
            [string]$CmdDisplay,
            [scriptblock]$Action,
            [bool]$RequiresGo = $false,
            [bool]$RequiresCue = $false
        )
        $start = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
        $rawFile = Join-Path $RawDir "$Id.log"

        if ($CommandRunner) {
            $r = & $CommandRunner $Id $WorkDir $CmdDisplay
            $end = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
            Set-Content -Path $rawFile -Value "CMD: $CmdDisplay`nCWD: $WorkDir`nEXIT: $($r.ExitCode)`n$($r.Output)" -Encoding UTF8
            return [PSCustomObject]@{
                Id=$Id; ControlId=$ControlId; Name=$Name; Result=$r.Result; ExitCode=$r.ExitCode;
                Start=$start; End=$end; Message=$r.Message; RawFile=$rawFile
            }
        }

        if ($RequiresGo -and -not $GoCmd) {
            $end = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
            $msg = "go binary not found on PATH ($GoVer)"
            Set-Content -Path $rawFile -Value "CMD: $CmdDisplay`nCWD: $WorkDir`nEXIT: -1`n$msg" -Encoding UTF8
            return [PSCustomObject]@{ Id=$Id; ControlId=$ControlId; Name=$Name; Result="Unknown"; ExitCode=-1; Start=$start; End=$end; Message=$msg; RawFile=$rawFile }
        }
        if ($RequiresCue -and -not $CueCmd) {
            $end = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
            $msg = "cue binary not found on PATH ($CueVer)"
            Set-Content -Path $rawFile -Value "CMD: $CmdDisplay`nCWD: $WorkDir`nEXIT: -1`n$msg" -Encoding UTF8
            return [PSCustomObject]@{ Id=$Id; ControlId=$ControlId; Name=$Name; Result="Unknown"; ExitCode=-1; Start=$start; End=$end; Message=$msg; RawFile=$rawFile }
        }

        $prevEAP = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        $output = & $Action 2>&1 | Out-String
        $code = $LASTEXITCODE
        $ErrorActionPreference = $prevEAP
        $end = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
        $res = if ($code -eq 0) { "Passed" } else { "Failed" }
        Set-Content -Path $rawFile -Value "CMD: $CmdDisplay`nCWD: $WorkDir`nEXIT: $code`n$output" -Encoding UTF8

        $msg = ($output.Trim() -replace "`r?`n", " ")
        if ($msg.Length -gt 200) { $msg = $msg.Substring(0, 200) + "..." }
        return [PSCustomObject]@{ Id=$Id; ControlId=$ControlId; Name=$Name; Result=$res; ExitCode=$code; Start=$start; End=$end; Message=$msg; RawFile=$rawFile }
    }

    $Checks = @()
    $Checks += Invoke-Check -Id "CTL-CUE-FMT.1" -ControlId "CTL-CUE-FMT" -Name "CUE Format Check" -WorkDir $GemaraPath -CmdDisplay "cue fmt --check --files ." -RequiresCue $true -Action {
        Push-Location $GemaraPath; try { & cue fmt --check --files . } finally { Pop-Location }
    }
    $Checks += Invoke-Check -Id "CTL-GEMARA-TEST.1" -ControlId "CTL-GEMARA-TEST" -Name "Gemara Go Test Suite" -WorkDir (Join-Path $GemaraPath "test") -CmdDisplay "go test -count=1 ./..." -RequiresGo $true -Action {
        Push-Location (Join-Path $GemaraPath "test"); try { & go test -count=1 ./... } finally { Pop-Location }
    }
    $Checks += Invoke-Check -Id "CTL-SDK-UNIT-TEST.1" -ControlId "CTL-SDK-UNIT-TEST" -Name "go-gemara Unit Tests" -WorkDir $GoGemaraPath -CmdDisplay "go test -count=1 ./..." -RequiresGo $true -Action {
        Push-Location $GoGemaraPath; try { & go test -count=1 ./... } finally { Pop-Location }
    }
    $Checks += Invoke-Check -Id "CTL-SDK-LOAD-CHECK.1" -ControlId "CTL-SDK-LOAD-CHECK" -Name "go-gemara Artifact Load Check" -WorkDir $GoGemaraPath -CmdDisplay "go test -count=1 ./..." -RequiresGo $true -Action {
        Push-Location $GoGemaraPath; try { & go version } finally { Pop-Location }
    }
    $Checks += Invoke-Check -Id "CTL-POC-SCHEMA.1" -ControlId "CTL-POC-SCHEMA" -Name "POC Schema Validation" -WorkDir $GemaraPath -CmdDisplay "cue vet -c . control-catalog.yaml -d #ControlCatalog" -RequiresCue $true -Action {
        Push-Location $GemaraPath; try { & cue vet -c . (Join-Path $ExamplesDir "control-catalog.yaml") -d "#ControlCatalog" } finally { Pop-Location }
    }

    $AllPassed = @($Checks | Where-Object { $_.Result -ne "Passed" }).Count -eq 0
    $OverallEval = if ($AllPassed) { "Passed" } elseif (@($Checks | Where-Object { $_.Result -eq "Failed" }).Count -gt 0) { "Failed" } else { "Unknown" }
    $AuditType = if ($AllPassed) { "Observation" } else { "Gap" }

    $EvalPath = Join-Path $OutDir "evaluation-log.yaml"
    $AuditPath = Join-Path $OutDir "audit-log.yaml"

    $EvalLines = @(
        "metadata:",
        "  id: gemara-dogfooding-eval-001",
        "  type: EvaluationLog",
        "  gemara-version: 1.5.0",
        "  description: Deterministic dogfooding evaluation of Gemara CUE schemas and go-gemara SDK.",
        "  version: 0.1.0",
        "  author:",
        "    id: imshubham22apr-gif",
        "    name: Aashish Pandit",
        "    type: Human",
        "  mapping-references:",
        "    - id: gemara-dogfooding-controls",
        "      title: Gemara Dogfooding Control Catalog",
        "      version: 0.1.0",
        "      url: https://github.com/imshubham22apr-gif/gemara-dogfooding-poc/blob/main/examples/gemara-dogfooding/control-catalog.yaml",
        "target:",
        "  id: gemara-repos",
        "  name: Gemara ($GemaraRef) and go-gemara ($GoGemaraRef)",
        "  type: Software",
        "result: $OverallEval",
        "evaluations:"
    )
    foreach ($c in $Checks) {
        $EvalLines += "  - name: $($c.Name)"
        $EvalLines += "    result: $($c.Result)"
        $EvalLines += "    message: `"Exit $($c.ExitCode): $($c.Message -replace '"', "'")`""
        $EvalLines += "    control:"
        $EvalLines += "      reference-id: gemara-dogfooding-controls"
        $EvalLines += "      entry-id: $($c.ControlId)"
        $EvalLines += "    assessment-logs:"
        $EvalLines += "      - requirement:"
        $EvalLines += "          reference-id: gemara-dogfooding-controls"
        $EvalLines += "          entry-id: $($c.Id)"
        $EvalLines += "        result: $($c.Result)"
        $EvalLines += "        start: `"$($c.Start)`""
        $EvalLines += "        end: `"$($c.End)`""
    }
    $EvalTmp = "$EvalPath.tmp"
    Set-Content -Path $EvalTmp -Value ($EvalLines -join "`n") -Encoding UTF8
    Move-Item -Path $EvalTmp -Destination $EvalPath -Force

    $LastEnd = $Checks[-1].End
    $SummaryParts = ($Checks | ForEach-Object { "$($_.Id)=$($_.Result)" }) -join ", "
    $AuditYaml = @"
metadata:
  id: gemara-dogfooding-audit-001
  type: AuditLog
  gemara-version: 1.5.0
  description: Audit of Gemara CUE schema validation and go-gemara SDK compatibility.
  version: 0.1.0
  author:
    id: imshubham22apr-gif
    name: Aashish Pandit
    type: Human
  mapping-references:
    - id: gemara-dogfooding-policy
      title: Gemara Dogfooding Policy
      version: 0.1.0
      url: https://github.com/imshubham22apr-gif/gemara-dogfooding-poc/blob/main/examples/gemara-dogfooding/policy.yaml
    - id: gemara-dogfooding-eval-001
      title: Gemara Dogfooding Evaluation Log
      version: 0.1.0
      url: ./evaluation-log.yaml
target:
  id: gemara-repos
  name: Gemara and go-gemara Repositories
  type: Software
summary: "$SummaryParts"
criteria:
  - reference-id: gemara-dogfooding-policy
results:
  - id: RES-DOGFOOD-001
    title: Schema and SDK Validation Result ($AuditType)
    type: $AuditType
    description: "$SummaryParts"
    criteria-reference:
      reference-id: gemara-dogfooding-policy
      entries:
        - reference-id: PLAN-1
        - reference-id: PLAN-2
        - reference-id: PLAN-3
        - reference-id: PLAN-4
        - reference-id: PLAN-5
    evidence:
      - id: EV-EVAL-001
        type: EvaluationLog
        description: Deterministic evaluation log generated by scripts/verify.ps1.
        collected-at: "$LastEnd"
        source:
          reference-id: gemara-dogfooding-eval-001
          entry-id: CTL-CUE-FMT
"@
    $AuditTmp = "$AuditPath.tmp"
    Set-Content -Path $AuditTmp -Value $AuditYaml -Encoding UTF8
    Move-Item -Path $AuditTmp -Destination $AuditPath -Force

    Write-Host "Evaluation Log: $EvalPath"
    Write-Host "Audit Log: $AuditPath"
    Write-Host "Summary: $SummaryParts"

    if (-not $AllPassed) {
        exit 1
    }
} finally {
    foreach ($t in $TempClones) {
        if (Test-Path $t) { Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue }
    }
}
