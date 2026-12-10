# task-manager-cicd

Учебное Java-приложение для лабораторной работы № 4 по ИППРПО: управление задачами
с приоритетами через REST API, автоматическая сборка и тестирование в Jenkins и
GitHub Actions.

## Технологии

| Компонент | Значение |
|---|---|
| Java | 21 (сборка проверена на JDK 21.0.10) |
| Spring Boot | 3.5.16 |
| Сборка | Apache Maven 3.9.12 |
| Модульные тесты | JUnit 5, Surefire 3.5.4 — 14 тестов |
| Интеграционные тесты | Spring Boot Test, Failsafe 3.5.4 — 11 тестов |
| Покрытие | JaCoCo 0.8.15 |
| CI № 1 | Jenkins, Declarative Pipeline (`Jenkinsfile`) |
| CI № 2 | GitHub Actions (`.github/workflows/ci.yml`) |

## Структура

```
task-manager-cicd/
├── .github/workflows/ci.yml
├── Jenkinsfile
├── Dockerfile
├── pom.xml
├── README.md
└── src/
    ├── main/java/by/edu/example/taskmanager/
    │   ├── TaskManagerApplication.java
    │   ├── dto/       ApiError, CreateTaskRequest, UpdateTaskPriorityRequest, UpdateTaskStatusRequest
    │   ├── exception/ TaskNotFoundException
    │   ├── model/     Task, TaskPriority, TaskStatus
    │   ├── service/   TaskService
    │   └── web/       TaskController, ApiExceptionHandler, JsonUtf8ResponseAdvice
    └── test/java/by/edu/example/taskmanager/
        ├── service/TaskServiceTest.java   (14 модульных тестов)
        └── web/TaskControllerIT.java      (11 интеграционных тестов)
```

## REST API

| Метод | Путь | Назначение |
|---|---|---|
| GET | `/api/tasks` | Все задачи; параметр `priority` фильтрует по приоритету |
| GET | `/api/tasks/{id}` | Задача по идентификатору |
| POST | `/api/tasks` | Создание задачи (`title`, `description`, `priority`) |
| PATCH | `/api/tasks/{id}/status` | Изменение статуса |
| PATCH | `/api/tasks/{id}/priority` | Изменение приоритета |
| DELETE | `/api/tasks/{id}` | Удаление задачи |

Приоритеты: `LOW`, `NORMAL` (по умолчанию), `HIGH`.
Статусы: `NEW`, `IN_PROGRESS`, `DONE`.

## Локальная сборка

Полный цикл (модульные + интеграционные тесты, JaCoCo, JAR):

```powershell
mvn -B -ntp clean verify
```

Раздельный запуск (используется в Jenkins, индивидуальное задание № 3):

```powershell
# только модульные тесты (Surefire, 14 шт.)
mvn -B -ntp clean test

# только интеграционные тесты (Failsafe, 11 шт.);
# модульные тесты пропускаются и повторно не выполняются
mvn -B -ntp verify "-Dskip.unit.tests=true"
```

HTML-отчёты:

```powershell
mvn -B -ntp surefire-report:report-only          # target/reports/surefire.html
mvn -B -ntp surefire-report:failsafe-report-only # target/reports/failsafe.html
mvn -B -ntp jacoco:report                        # target/site/jacoco/index.html
```

## Jenkins

`Jenkinsfile` — Declarative Pipeline для узла с меткой `windows-java21-agent`.
Этапы: `Checkout` → `Toolchain` → `Unit Tests` → `Integration Tests` →
`Check Test Separation` → `Generate Reports`.

Индивидуальное задание № 3 (часть 1): модульные и интеграционные тесты вынесены
в отдельные этапы, каждый набор выполняется ровно один раз. Этап
`Check Test Separation` проверяет по XML-отчётам, что Surefire содержит 14 тестов,
а Failsafe — 11, и завершает сборку ошибкой при повторном выполнении.

## GitHub Actions

`.github/workflows/ci.yml` запускается по `push` в `main` и `feature/**`,
по `pull_request` в `main` и вручную через `workflow_dispatch`.

Индивидуальное задание № 3 (часть 2): отчёты Failsafe публикуются отдельным
артефактом `failsafe-reports-windows`, независимо от артефакта
`test-reports-windows` с отчётами Surefire и JaCoCo. JAR публикуется только при
успешном выполнении Job.
