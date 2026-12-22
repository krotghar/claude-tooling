# Android stack

For the agent connecting a project (`onboard-project`). Not copied into the project.

## Signs

The first item plus any of the others is enough:

- `build.gradle(.kts)` or `gradle/libs.versions.toml` has the `com.android.application` or
  `com.android.library` plugin;
- there is an `AndroidManifest.xml`;
- there are `settings.gradle(.kts)` and `gradlew`.

Kotlin Multiplatform with an Android target is this stack too, but warn the user: commands and test
paths are written for regular Android modules. Flutter and React Native with an `android/` folder are
not this stack.

## What's in it

| Item | What for | When to offer |
|---|---|---|
| `skills/unit-tests` | unit test standards: JUnit 5, MockK, Turbine, coroutines, property tests, Kover; replaces the common `unit-tests` | the project has or plans Kotlin tests |
| `agents/unit-test-writer` | writes tests and gets them green, doesn't change production code | together with `unit-tests` |
| `agents/reviewer` | an addition to the common reviewer: Compose, UDF, Kotlin, coroutines | always |
| `skills/compose-refactor` | moving a screen from XML to Compose without regressions | there is both `res/layout/` and Compose (or Compose is about to be introduced) |

`unit-test-writer` works worse without this stack's `skills/unit-tests`: it relies on its sections.

## What to adapt to the project

Only from what is visible in the files. Not found — leave as is and tell the user.

| Where | What to check | Where to look |
|---|---|---|
| `unit-tests` §1 | JUnit 4 or 5, MockK or Mockito, whether Turbine, kotest-property and Kover are there; for what's missing remove the section, don't add the library | `libs.versions.toml`, `build.gradle*`, convention plugins |
| `unit-tests` §1, §4 | an own base class, extension or rule for `Dispatchers.Main`; how dispatchers are substituted | neighbouring tests, the test utilities module |
| `unit-tests` §2 | how tests are actually named; if it differs from the skill, ask which one is the rule | 5–10 existing tests |
| `reviewer`, the Android section | whether Compose is used; what state, action, event and mapper are called; what immutable lists are built with | 2–3 screens |
| `compose-refactor` | screen and ViewModel base classes, DI (Hilt, Dagger, Koin), navigation, flags, design system | 2–3 recent Compose screens |
| `CLAUDE.md`, Commands | the draft is `commands.md` next to this file; use the real variant and module names | `settings.gradle*`, `build.gradle*`, CI |
