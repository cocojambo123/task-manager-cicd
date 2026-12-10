pipeline {
    /*
     * Конвейер выполняется на Windows-агенте с меткой windows-java21-agent.
     * В локальном учебном стенде агент зарегистрирован на той же машине,
     * что и контроллер, но это отдельный узел Jenkins.
     */
    agent {
        label 'windows-java21-agent'
    }

    options {
        timestamps()
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '20'))
    }

    environment {
        /*
         * Служба Jenkins (LocalSystem) не видит пользовательский PATH,
         * поэтому инструменты заданы явными путями.
         * JDK 21 обязателен: проект собран под Java 21.
         */
        JAVA_HOME  = 'C:\\Users\\User\\.jdks\\ms-21.0.10'
        MAVEN_HOME = 'C:\\Program Files\\Java\\apache-maven-3.9.12'
        PATH       = "C:\\Program Files\\Git\\cmd;${env.MAVEN_HOME}\\bin;${env.JAVA_HOME}\\bin;${env.PATH}"

        /*
         * Контрольные значения проекта: 14 модульных и 11 интеграционных тестов.
         * Используются этапом Check Test Separation, чтобы доказать отсутствие
         * повторного выполнения тестов.
         */
        EXPECTED_UNIT_TESTS = '14'
        EXPECTED_IT_TESTS   = '11'
    }

    stages {
        stage('Checkout') {
            steps {
                echo 'Получение исходного кода из Git'
                checkout scm
            }
        }

        stage('Toolchain') {
            steps {
                echo 'Проверка Java (ожидается 21)'
                bat 'java -version'
                echo 'Проверка Maven'
                bat 'mvn -version'
                echo 'Проверка Git'
                bat 'git --version'
            }
        }

        /*
         * Индивидуальное задание № 3, часть 1.
         * Модульные и интеграционные тесты выполняются в отдельных этапах,
         * при этом каждый набор запускается ровно один раз.
         */
        stage('Unit Tests') {
            steps {
                echo "Этап 1/2: только модульные тесты Surefire (${env.EXPECTED_UNIT_TESTS} шт.)"
                bat 'mvn -B -ntp clean test'
            }
        }

        stage('Integration Tests') {
            steps {
                echo "Этап 2/2: только интеграционные тесты Failsafe (${env.EXPECTED_IT_TESTS} шт.)"
                echo 'Модульные тесты на этом этапе пропускаются: -Dskip.unit.tests=true'
                bat 'mvn -B -ntp verify "-Dskip.unit.tests=true"'
            }
        }

        /*
         * Доказательство выполнения условия варианта: Surefire-отчёт остался
         * с 14 тестами (не 28), Failsafe-отчёт содержит 11 тестов.
         */
        stage('Check Test Separation') {
            steps {
                powershell '''
                    $unitFiles = @(Get-ChildItem 'target\\surefire-reports\\TEST-*.xml' -ErrorAction SilentlyContinue)
                    $itFiles   = @(Get-ChildItem 'target\\failsafe-reports\\TEST-*.xml' -ErrorAction SilentlyContinue)

                    if ($unitFiles.Count -eq 0) { throw 'Surefire XML reports not found' }
                    if ($itFiles.Count -eq 0)   { throw 'Failsafe XML reports not found' }

                    [int]$unit = ($unitFiles | ForEach-Object { ([xml](Get-Content -Raw $_.FullName)).testsuite.tests } | Measure-Object -Sum).Sum
                    [int]$it   = ($itFiles   | ForEach-Object { ([xml](Get-Content -Raw $_.FullName)).testsuite.tests } | Measure-Object -Sum).Sum

                    Write-Host ("Surefire (unit) tests : {0} (expected {1})" -f $unit, $env:EXPECTED_UNIT_TESTS)
                    Write-Host ("Failsafe (integration) tests : {0} (expected {1})" -f $it, $env:EXPECTED_IT_TESTS)
                    Write-Host ("Total tests : {0}" -f ($unit + $it))

                    if ($unit -ne [int]$env:EXPECTED_UNIT_TESTS) {
                        throw "Unit tests were executed more than once: $unit instead of $($env:EXPECTED_UNIT_TESTS)"
                    }
                    if ($it -ne [int]$env:EXPECTED_IT_TESTS) {
                        throw "Integration tests count mismatch: $it instead of $($env:EXPECTED_IT_TESTS)"
                    }

                    Write-Host 'OK: unit and integration tests were executed exactly once.'
                '''
            }
        }

        stage('Generate Reports') {
            steps {
                echo 'HTML-отчёт модульных тестов (Surefire)'
                bat 'mvn -B -ntp surefire-report:report-only'
                echo 'HTML-отчёт интеграционных тестов (Failsafe)'
                bat 'mvn -B -ntp surefire-report:failsafe-report-only'
                echo 'HTML-отчёт покрытия JaCoCo'
                bat 'mvn -B -ntp jacoco:report'
            }
        }
    }

    post {
        always {
            /*
             * Публикация XML-отчётов обоих наборов тестов.
             * allowEmptyResults не отменяет проверку: этап Check Test Separation
             * уже подтвердил наличие и количество отчётов.
             */
            junit(
                allowEmptyResults: true,
                testResults: 'target/surefire-reports/TEST-*.xml,target/failsafe-reports/TEST-*.xml'
            )
            archiveArtifacts(
                artifacts: 'target/surefire-reports/**,target/failsafe-reports/**,target/site/**,target/reports/**',
                allowEmptyArchive: true
            )
        }
        success {
            archiveArtifacts(
                artifacts: 'target/task-manager-cicd-1.0.0.jar',
                fingerprint: true
            )
        }
        failure {
            echo 'Pipeline завершился с ошибкой: изучите Console Output и отчёты тестирования.'
        }
        unstable {
            echo 'Pipeline имеет статус UNSTABLE: проверьте результаты тестирования.'
        }
    }
}
