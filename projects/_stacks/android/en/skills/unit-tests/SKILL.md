---
name: unit-tests
description: Unit test standards for an Android project — JUnit 5, MockK, kotlinx-coroutines-test, Turbine for Flow, property tests (kotest-property), Kover coverage; WHEN/EXPECT naming, Prepare/Do/Check blocks. Use when writing or editing any test in src/test.
---

# Unit test rules

The team's own testing docs, if there are any, win over this file.

## 1. Stack and setup

- JUnit 5, MockK, kotlinx-coroutines-test, Turbine, kotest-property. Don't add a library the module
  doesn't have without agreement: write with what is already there.
- JUnit 5 runs in an Android module only if the test task is switched to the JUnit Platform
  (`useJUnitPlatform()` or a separate Gradle plugin). For the first test in a module, check in the report
  that it actually ran: otherwise Gradle is green with zero tests.
- Don't mix `org.junit.Test` (JUnit 4) and `org.junit.jupiter.api.Test` in one class.
- If the project has a shared base class or extension for mocks and dispatchers, use it, don't add your own.
- Mocks: `@MockK`, `@RelaxedMockK`, `@InjectMockKs` with `MockKAnnotations.init(this)` or
  `@ExtendWith(MockKExtension::class)`. After `mockkStatic`, `mockkObject` and `mockkConstructor`, unmock
  in `@AfterEach`, otherwise the mock leaks into other tests.
- `@BeforeEach` holds only what every test needs; specific stubs go into the test's `Prepare`.
- Don't change production visibility for a test: no `@VisibleForTesting`, no reflection. If it can't be
  checked through the public contract, say so instead of working around it.
- No factory methods or extra classes unless the project agreed otherwise: input variants are named
  `private val`s of the test class.

## 2. Structure and names

- Name: `` `WHEN [action] EXPECT [result]` ``, without the word `FAILED` and without numbers.
- Inside, three blocks marked by comments:

  ```kotlin
  @Test
  fun `WHEN profile is loaded EXPECT content state`() = runTest {
      // Prepare
      coEvery { repository.getProfile() } returns profile
      val expected = ProfileUiState.Content(name = "Anna")

      // Do
      viewModel.onAction(ProfileAction.Open)
      advanceUntilIdle()

      // Check
      val actual = viewModel.uiState.value
      assertEquals(expected, actual)
      coVerify(exactly = 1) { repository.getProfile() }
  }
  ```

## 3. Assertions

- One test, one logical check. Call verification (`verify`, `coVerify`, `confirmVerified`) goes into the
  same test and doesn't count as a second check.
- The variables are `expected` and `actual`; compare the whole model, not field by field.
- Don't mock a `data class`: a mock breaks `equals` and `copy()`. Use a real object.
- The expected collection type is the one the code returns (`persistentListOf`, not `listOf`).
- A test must fail when the code under test is broken. If it doesn't, it checks nothing.

## 4. Coroutines and Flow

- Suspend code runs in `runTest`. No real delays, `Thread.sleep` or `runBlocking` used for waiting.
- Code with `viewModelScope` needs `Dispatchers.setMain(testDispatcher)` before the ViewModel is created
  and `Dispatchers.resetMain()` after the test. `runTest` picks up the scheduler from the replaced `Main`.
- All test dispatchers share one `TestCoroutineScheduler`: on different ones virtual time diverges.
- Production code receives dispatchers from outside. A `Dispatchers.IO` hardcoded in a class is beyond the
  test's control: that's a remark about the code, not a reason to tune a delay.
- `StandardTestDispatcher` runs a coroutine when time is advanced (`advanceUntilIdle()`, `runCurrent()`);
  `UnconfinedTestDispatcher` runs it right away. To check order or intermediate states, use the first.
- `advanceTimeBy(d)` doesn't run a task scheduled exactly at `now + d`: follow it with `runCurrent()`.
  Don't add a time "margin".
- Start endless collection in `backgroundScope`, otherwise `runTest` never completes.

**Flow goes through Turbine:**

- Perform the action that triggers an event inside `.test { }`: a `SharedFlow` without replay loses events
  sent before the subscription.
- A `StateFlow` emits its current value first: read it with `awaitItem()` or skip it with `skipItems(1)`.
  It also conflates equal and quickly replaced values, so an intermediate state may never arrive.
- Unread events fail the test. Close the block deliberately: `cancelAndIgnoreRemainingEvents()` if the rest
  doesn't matter, `expectNoEvents()` if it matters that nothing else came.
- A flow error is `awaitError()`, completion is `awaitComplete()`.
- `verify` goes after the `.test { }` block.

## 5. MockK: common mistakes

- Suspend functions take `coEvery` / `coVerify`; with `every` the code doesn't compile.
- A top-level function or an extension from a file is `mockkStatic("package.FileNameKt")`; a Kotlin
  `object` is `mockkObject`.
- A stub returning its own argument (`answers { firstArg() }`) makes the check blind: the wrapper can be
  removed and the test stays green. Return a distinguishable value.
- `any()` in a check of navigation, analytics or request parameters hides the bug. Use a specific value,
  `ofType<T>()` or `match { }`.
- A relaxed mock silently returns `0`, `""` or `false`. If the value affects the result, set it explicitly.
- Verify nested dependencies one level down; deeper ones get their own tests.

## 6. Property tests (kotest-property)

An addition to examples, not a replacement. They suit pure functions with variable-size input: order is
kept, nothing is lost, a round trip gives the original. With neither branching nor variable size, such a
test isn't needed.

```kotlin
@Test
fun `WHEN list is mapped EXPECT order is kept`() = runTest {
    checkAll(PropTestConfig(seed = 42L, iterations = 100), Arb.list(Arb.string(0..20), 0..30)) { names ->
        // Prepare
        val expected = names
        // Do
        val actual = mapper.map(names).map { item -> item.name }
        // Check
        assertEquals(expected, actual, "Order changed for $names")
    }
}
```

- Set `seed` and `iterations` explicitly: the input is the same locally and in CI.
- Ranges come from the model's real limits, including an empty string and an empty list.
- When it fails, turn the minimal counterexample into a separate regular test.

## 7. Coverage (Kover)

- Applies if Kover is set up. Tasks: `koverHtmlReport`, `koverXmlReport`, `koverLog`; for a single variant,
  with a suffix (`koverHtmlReportDebug`). Reports are in `build/reports/kover/`.
- Look at domain, data, mappers and ViewModels. UI, DI and generated code are not part of the goal.
- The threshold comes from the project's settings. If there is none, don't make one up: show the numbers
  and the uncovered branches.
- Don't write tests for the percentage; what isn't covered and why goes into the report.

## 8. Disabling and running

- `@Disabled("reason or PROJ-123")`, never without a reason.
- Commands come from the Commands section of the project's `CLAUDE.md`.
- The control run after edits uses `--rerun`; analyse a failure from the report, not by repeating the command.
