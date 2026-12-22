# Стек Android

Файл для агента, который подключает проект (`onboard-project`). В проект не копируется.

## Признаки

Хватает первого пункта и любого из остальных:

- в `build.gradle(.kts)` или `gradle/libs.versions.toml` есть плагин `com.android.application` или
  `com.android.library`;
- есть `AndroidManifest.xml`;
- есть `settings.gradle(.kts)` и `gradlew`.

Kotlin Multiplatform с Android-таргетом — тоже этот стек, но предупреди: команды и пути тестов
написаны под обычные Android-модули. Flutter и React Native с папкой `android/` — не этот стек.

## Что есть

| Элемент | Зачем | Когда предлагать |
|---|---|---|
| `skills/unit-tests` | стандарты юнит-тестов: JUnit 5, MockK, Turbine, корутины, тесты на свойствах, Kover; вместо общего `unit-tests` | в проекте есть или планируются тесты на Kotlin |
| `agents/unit-test-writer` | пишет тесты и доводит их до зелёного, прод-код не меняет | вместе с `unit-tests` |
| `agents/reviewer` | добавка к общему ревьюеру: Compose, UDF, Kotlin, корутины | всегда |
| `skills/compose-refactor` | перевод экрана с XML на Compose без регрессий | есть и `res/layout/`, и Compose (или его собираются вводить) |

`unit-test-writer` без `skills/unit-tests` из этого стека работает хуже: он опирается на его разделы.

## Что подогнать под проект

Только по тому, что видно в файлах. Не нашёл — оставь как есть и назови пользователю.

| Где | Что проверить | Где смотреть |
|---|---|---|
| `unit-tests` §1 | JUnit 4 или 5, MockK или Mockito, есть ли Turbine, kotest-property, Kover; чего нет — раздел убрать, а не добавлять библиотеку | `libs.versions.toml`, `build.gradle*`, convention-плагины |
| `unit-tests` §1, §4 | свой базовый класс, extension или правило для `Dispatchers.Main`; как подменяют диспетчеры | соседние тесты, модуль с тестовыми утилитами |
| `unit-tests` §2 | как на деле называют тесты; расходится со скиллом — спроси, что считать правилом | 5–10 существующих тестов |
| `reviewer`, раздел Android | есть ли Compose; как называются состояние, действие, событие и маппер; чем собирают immutable-списки | 2–3 экрана |
| `compose-refactor` | базовые классы экрана и ViewModel, DI (Hilt, Dagger, Koin), навигация, флаги, дизайн-система | 2–3 новых экрана на Compose |
| `CLAUDE.md`, Commands | заготовка — `commands.md` рядом; variant и имена модулей — реальные | `settings.gradle*`, `build.gradle*`, CI |
