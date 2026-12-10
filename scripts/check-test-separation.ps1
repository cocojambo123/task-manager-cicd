# Проверка индивидуального задания № 3 (часть 1).
#
# Режим record (этап Unit Tests):
#   сохраняет количество модульных тестов и SHA-256 XML-отчёта Surefire.
#
# Режим verify (этап Check Test Separation):
#   повторно вычисляет SHA-256 отчёта Surefire. Если хеш изменился,
#   значит модульные тесты были выполнены повторно на этапе интеграционных
#   тестов (например, командой mvn verify без -Dskip.unit.tests=true).
#   Дополнительно проверяется количество тестов в обоих наборах.

param(
    [ValidateSet('record', 'verify')]
    [string]$Mode = 'verify'
)

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$surefireDir = Join-Path $root 'target\surefire-reports'
$failsafeDir = Join-Path $root 'target\failsafe-reports'
$stateFile = Join-Path $root 'target\test-separation.json'

function Get-SurefireFingerprint {
    param([string]$Directory)

    $files = @(Get-ChildItem (Join-Path $Directory 'TEST-*.xml') -ErrorAction SilentlyContinue)
    if ($files.Count -eq 0) {
        throw "XML reports not found in $Directory"
    }

    $hashes = $files | Sort-Object Name | ForEach-Object {
        (Get-FileHash $_.FullName -Algorithm SHA256).Hash
    }

    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = $sha.ComputeHash([Text.Encoding]::UTF8.GetBytes(($hashes -join ',')))
        $fingerprint = ($bytes | ForEach-Object { $_.ToString('x2') }) -join ''
    }
    finally {
        $sha.Dispose()
    }

    $count = ($files | ForEach-Object {
        ([xml](Get-Content -Raw $_.FullName)).testsuite.tests
    } | Measure-Object -Sum).Sum

    return [pscustomobject]@{
        Count = [int]$count
        Hash = $fingerprint
        Files = $files.Count
    }
}

$unit = Get-SurefireFingerprint -Directory $surefireDir

if ($Mode -eq 'record') {
    $state = [pscustomobject]@{
        unitTests = $unit.Count
        unitHash = $unit.Hash
        recordedAt = (Get-Date).ToString('o')
    }
    $json = $state | ConvertTo-Json
    [IO.File]::WriteAllText($stateFile, $json, (New-Object Text.UTF8Encoding($false)))

    Write-Host ("Recorded after Unit Tests : {0} tests, SHA-256 {1}" -f $unit.Count, $unit.Hash.Substring(0, 16))
    exit 0
}

if (-not (Test-Path $stateFile)) {
    throw "State file $stateFile not found: Unit Tests stage did not record its result"
}

$saved = Get-Content -Raw $stateFile | ConvertFrom-Json
$integration = Get-SurefireFingerprint -Directory $failsafeDir

Write-Host ("Surefire (unit) tests        : {0} (recorded {1}, expected {2})" -f $unit.Count, $saved.unitTests, $env:EXPECTED_UNIT_TESTS)
Write-Host ("Surefire report SHA-256      : {0}" -f $unit.Hash.Substring(0, 16))
Write-Host ("Failsafe (integration) tests : {0} (expected {1})" -f $integration.Count, $env:EXPECTED_IT_TESTS)
Write-Host ("Total tests                  : {0}" -f ($unit.Count + $integration.Count))

if ($unit.Hash -ne $saved.unitHash) {
    throw "Unit tests were re-executed during the integration stage: Surefire report changed."
}
if ($unit.Count -ne [int]$env:EXPECTED_UNIT_TESTS) {
    throw "Unit tests count mismatch: $($unit.Count) instead of $($env:EXPECTED_UNIT_TESTS)"
}
if ($integration.Count -ne [int]$env:EXPECTED_IT_TESTS) {
    throw "Integration tests count mismatch: $($integration.Count) instead of $($env:EXPECTED_IT_TESTS)"
}

Write-Host 'OK: unit tests were not re-executed; each suite ran exactly once.'
exit 0
