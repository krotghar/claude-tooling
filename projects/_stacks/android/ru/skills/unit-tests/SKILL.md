---
name: unit-tests
description: Стандарты юнит-тестов Android-проекта — JUnit 5, MockK, kotlinx-coroutines-test, Turbine для Flow, тесты на свойствах (kotest-property), покрытие Kover; именование WHEN/EXPECT, блоки Prepare/Do/Check. Используй при написании или правке любого теста в src/test.
---

# Правила юнит-тестов

Командная документация по тестам, если она есть, главнее этого файла.

## 1. Стек и окружение

- JUnit 5, MockK, kotlinx-coroutines-test, Turbine, kotest-property. Библиотеки, которой в модуле
  нет, не добавляй без согласования: пиши на том, что уже подключено.
- JUnit 5 в Android-модуле запускается, только если тестовая задача переведена на JUnit Platform
  (`useJUnitPlatform()` или отдельный Gradle-плагин). Первый тест в модуле — проверь по отчёту, что он
  действительно выполнился: иначе Gradle зелёный, а тестов ноль.
- Не смешивай `org.junit.Test` (JUnit 4) и `org.junit.jupiter.api.Test` в одном классе.
- Есть в проекте общий базовый класс или extension для моков и диспетчеров — бери его, свой не заводи.
- Моки: `@MockK`, `@RelaxedMockK`, `@InjectMockKs` с `MockKAnnotations.init(this)` или
  `@ExtendWith(MockKExtension::class)`. После `mockkStatic`, `mockkObject` и `mockkConstructor` — снять
  в `@AfterEach`, иначе мок протечёт в соседние тесты.
- В `@BeforeEach` — только то, что нужно каждому тесту; частные подмены — в `Prepare` теста.
- Не меняй видимость прод-кода ради теста: ни `@VisibleForTesting`, ни рефлексии. Не проверить через
  публичный контракт — скажи об этом, а не обходи.
- Без методов-фабрик и дополнительных классов, если проект не договорился об ином: варианты
  входных данных — именованными `private val` тестового класса.

## 2. Структура и имена

- Имя: `` `WHEN [действие] EXPECT [результат]` ``, без слова `FAILED` и без номеров.
- Внутри — три блока с комментариями:

  ```kotlin
  @Test
  fun `WHEN profile is loaded EXPECT content state`() = runTest {
      // Prepare
      coEvery { repository.getProfile() } returns profile
      val expected = ProfileUiState.Content(name = "Анна")

      // Do
      viewModel.onAction(ProfileAction.Open)
      advanceUntilIdle()

      // Check
      val actual = viewModel.uiState.value
      assertEquals(expected, actual)
      coVerify(exactly = 1) { repository.getProfile() }
  }
  ```

## 3. Проверки

- Один тест — одна логическая проверка. Проверка вызовов (`verify`, `coVerify`, `confirmVerified`) идёт
  в том же тесте и второй проверкой не считается.
- Переменные — `expected` и `actual`; модель сравнивай целиком, а не по полям.
- `data class` не мокай: у мока ломаются `equals` и `copy()`. Нужен настоящий объект.
- Тип коллекции в ожидании — тот же, что возвращает код (`persistentListOf`, а не `listOf`).
- Тест обязан упасть, если сломать проверяемый код. Не падает — он ничего не проверяет.

## 4. Корутины и Flow

- Suspend-код — в `runTest`. Реальных задержек, `Thread.sleep` и `runBlocking` ради ожидания нет.
- Код с `viewModelScope` требует `Dispatchers.setMain(testDispatcher)` до создания ViewModel и
  `Dispatchers.resetMain()` после теста. `runTest` подхватит планировщик из подменённого `Main`.
- Все тестовые диспетчеры — на одном `TestCoroutineScheduler`: на разных виртуальное время расходится.
- Диспетчеры прод-код получает снаружи. `Dispatchers.IO`, зашитый внутри класса, тест не
  контролирует — это замечание к коду, а не повод подобрать задержку.
- `StandardTestDispatcher` запускает корутину, когда время двинули (`advanceUntilIdle()`,
  `runCurrent()`); `UnconfinedTestDispatcher` — сразу. Проверяешь порядок или промежуточные состояния —
  нужен первый.
- `advanceTimeBy(d)` не выполняет задачу, назначенную ровно на `now + d`: после него нужен
  `runCurrent()`. «Запас» ко времени не добавляй.
- Бесконечный сбор в тесте запускай в `backgroundScope`, иначе `runTest` не завершится.

**Flow — через Turbine:**

- Действие, вызывающее событие, выполняй внутри `.test { }`: на `SharedFlow` без replay событие до
  подписки теряется.
- `StateFlow` первым отдаёт текущее значение — прочитай его `awaitItem()` или пропусти `skipItems(1)`.
  Он же схлопывает одинаковые и быстро сменившиеся значения: промежуточное состояние может не прийти.
- Непрочитанные события роняют тест. Закрывай блок осознанно: `cancelAndIgnoreRemainingEvents()`, если
  остальное не важно, `expectNoEvents()`, если важно, что больше ничего нет.
- Ошибка потока — `awaitError()`, завершение — `awaitComplete()`.
- `verify` — после закрытия блока `.test { }`.

## 5. MockK: где ошибаются

- Suspend-функции — `coEvery` / `coVerify`; с `every` код не скомпилируется.
- Функция верхнего уровня и extension из файла — `mockkStatic("пакет.ИмяФайлаKt")`; Kotlin `object` —
  `mockkObject`.
- Стаб, возвращающий свой аргумент (`answers { firstArg() }`), делает проверку слепой: обёртку можно
  удалить, а тест останется зелёным. Возвращай отличимое значение.
- `any()` в проверке навигации, аналитики или параметров запроса прячет ошибку. Указывай конкретное
  значение, `ofType<T>()` или `match { }`.
- Relaxed-мок молча вернёт `0`, `""` или `false`. Если значение влияет на результат, задай его явно.
- Вложенные зависимости проверяй на один уровень вниз; глубже — отдельные тесты.

## 6. Тесты на свойствах (kotest-property)

Дополнение к примерам, а не замена. Подходят чистым функциям со входом переменного размера:
порядок сохраняется, ничего не теряется, преобразование туда и обратно даёт исходное. Нет ни
ветвлений, ни переменного размера — такой тест не нужен.

```kotlin
@Test
fun `WHEN list is mapped EXPECT order is kept`() = runTest {
    checkAll(PropTestConfig(seed = 42L, iterations = 100), Arb.list(Arb.string(0..20), 0..30)) { names ->
        // Prepare
        val expected = names
        // Do
        val actual = mapper.map(names).map { item -> item.name }
        // Check
        assertEquals(expected, actual, "Порядок изменился для $names")
    }
}
```

- `seed` и `iterations` задавай явно: вход одинаков локально и в CI.
- Диапазоны — из реальных ограничений модели, включая пустые строку и список.
- Упало — вынеси минимальный контрпример отдельным обычным тестом.

## 7. Покрытие (Kover)

- Раздел действует, если Kover подключён. Задачи: `koverHtmlReport`, `koverXmlReport`, `koverLog`; для
  отдельного variant — с суффиксом (`koverHtmlReportDebug`). Отчёты — `build/reports/kover/`.
- Смотри на domain, data, мапперы и ViewModel. UI, DI и сгенерированный код в цель не входят.
- Порог — из настроек проекта. Не задан — не выдумывай: покажи цифры и непокрытые ветки.
- Тесты ради процента не пиши; что не покрыто и почему — в отчёт.

## 8. Отключение и запуск

- `@Disabled("причина или PROJ-123")`, без причины нельзя.
- Команды — из раздела Commands в `CLAUDE.md` проекта.
- Контрольный прогон после правок — с `--rerun`; падение разбирай по отчёту, а не повтором команды.
