# Проверка индивидуального задания № 3 (часть 1).
#
# Скрипт читает XML-отчёты Surefire и Failsafe и подтверждает, что
# модульные и интеграционные тесты выполнены ровно по одному разу.
# Если Surefire-отчёт содержит 28 тестов вместо 14, значит модульные
# тесты были запущены повторно (например, обычной командой mvn verify).

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$surefireDir = Join-Path $root 'target\surefire-reports'
$failsafeDir = Join-Path $root 'target\failsafe-reports'

$unitFiles = @(Get-ChildItem (Join-Path $surefireDir 'TEST-*.xml') -ErrorAction SilentlyContinue)
$itFiles = @(Get-ChildItem (Join-Path $failsafeDir 'TEST-*.xml') -ErrorAction SilentlyContinue)

if ($unitFiles.Count -eq 0) {
    throw "Surefire XML reports not found in $surefireDir"
}
if ($itFiles.Count -eq 0) {
    throw "Failsafe XML reports not found in $failsafeDir"
}

[int]$unit = ($unitFiles | ForEach-Object {
    ([xml](Get-Content -Raw $_.FullName)).testsuite.tests
} | Measure-Object -Sum).Sum

[int]$integration = ($itFiles | ForEach-Object {
    ([xml](Get-Content -Raw $_.FullName)).testsuite.tests
} | Measure-Object -Sum).Sum

Write-Host ("Surefire (unit) tests          : {0} (expected {1})" -f $unit, $env:EXPECTED_UNIT_TESTS)
Write-Host ("Failsafe (integration) tests   : {0} (expected {1})" -f $integration, $env:EXPECTED_IT_TESTS)
Write-Host ("Total tests                    : {0}" -f ($unit + $integration))

if ($unit -ne [int]$env:EXPECTED_UNIT_TESTS) {
    throw "Unit tests were executed more than once: $unit instead of $($env:EXPECTED_UNIT_TESTS)"
}
if ($integration -ne [int]$env:EXPECTED_IT_TESTS) {
    throw "Integration tests count mismatch: $integration instead of $($env:EXPECTED_IT_TESTS)"
}

Write-Host 'OK: unit and integration tests were executed exactly once.'
exit 0
