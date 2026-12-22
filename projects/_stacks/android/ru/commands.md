# Заготовка раздела Commands для Android

Файл для агента: в проект не копируется. Перенеси в `CLAUDE.md` проекта только то, что подтвердил по
файлам, с реальными именами. `Debug` здесь — variant без flavor; с flavor он выглядит как
`<Flavor>Debug` (`testDemoDebugUnitTest`). Список задач модуля: `./gradlew :<модуль>:tasks --all`
(запускает конфигурацию Gradle — на большом проекте долго, предупреди).

```bash
./gradlew :<модуль>:compileDebugKotlin                                   # компиляция одного модуля
./gradlew :<модуль>:testDebugUnitTest                                    # тесты модуля
./gradlew :<модуль>:testDebugUnitTest --tests "<пакет>.<Класс>"          # один тест-класс
./gradlew :<модуль>:testDebugUnitTest --rerun                            # перезапуск, даже если up-to-date
./gradlew :<модуль>:test                                                 # чистый Kotlin/JVM-модуль
./gradlew testDebugUnitTest                                              # все тесты, долго
./gradlew :<модуль>:lintDebug                                            # Android Lint
./gradlew :<модуль>:detekt                                               # только если подключён detekt
./gradlew :<модуль>:ktlintCheck                                          # только если подключён ktlint
./gradlew :<модуль>:koverHtmlReport                                      # только если подключён Kover
./gradlew :<app>:installDebug                                            # поставить на устройство
adb shell am start -n <applicationId>/<полное имя Activity>              # запустить
adb logcat --pid="$(adb shell pidof -s <applicationId>)"                 # лог приложения
adb exec-out screencap -p > <файл>.png                                   # скриншот
```

`--rerun` есть в Gradle 7.6 и новее; в более старых — `--rerun-tasks`, но он перезапускает и все
зависимости.

## Где отчёты

| Что | Путь от модуля |
|---|---|
| тесты, HTML | `build/reports/tests/testDebugUnitTest/index.html` |
| тесты, XML | `build/test-results/testDebugUnitTest/*.xml` |
| Android Lint | `build/reports/lint-results-debug.html` |
| detekt | `build/reports/detekt/` |
| Kover | `build/reports/kover/` |

Пути стандартные; проект мог их переопределить.

## Только с разрешения

Полная сборка (`assemble*`, `build`), тесты всех модулей, `connected*AndroidTest`, `clean`, публикация
(`publish*`, `bundleRelease`), установка поверх приложения с нужными данными.
