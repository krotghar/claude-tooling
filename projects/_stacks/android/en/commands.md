# Draft of the Commands section for Android

For the agent: not copied into the project. Move into the project's `CLAUDE.md` only what you confirmed
from the files, with real names. `Debug` here is the variant without a flavor; with one it looks like
`<Flavor>Debug` (`testDemoDebugUnitTest`). A module's task list: `./gradlew :<module>:tasks --all`
(it runs Gradle configuration, which is slow on a large project, so warn the user).

```bash
./gradlew :<module>:compileDebugKotlin                                   # compile one module
./gradlew :<module>:testDebugUnitTest                                    # module tests
./gradlew :<module>:testDebugUnitTest --tests "<package>.<Class>"        # one test class
./gradlew :<module>:testDebugUnitTest --rerun                            # rerun even if up-to-date
./gradlew :<module>:test                                                 # pure Kotlin/JVM module
./gradlew testDebugUnitTest                                              # all tests, slow
./gradlew :<module>:lintDebug                                            # Android Lint
./gradlew :<module>:detekt                                               # only if detekt is set up
./gradlew :<module>:ktlintCheck                                          # only if ktlint is set up
./gradlew :<module>:koverHtmlReport                                      # only if Kover is set up
./gradlew :<app>:installDebug                                            # install on a device
adb shell am start -n <applicationId>/<full Activity name>               # launch
adb logcat --pid="$(adb shell pidof -s <applicationId>)"                 # app log
adb exec-out screencap -p > <file>.png                                   # screenshot
```

`--rerun` exists in Gradle 7.6 and newer; older versions have `--rerun-tasks`, but it reruns all
dependencies too.

## Where the reports are

| What | Path from the module |
|---|---|
| tests, HTML | `build/reports/tests/testDebugUnitTest/index.html` |
| tests, XML | `build/test-results/testDebugUnitTest/*.xml` |
| Android Lint | `build/reports/lint-results-debug.html` |
| detekt | `build/reports/detekt/` |
| Kover | `build/reports/kover/` |

These are the defaults; the project may override them.

## Only with permission

A full build (`assemble*`, `build`), tests of all modules, `connected*AndroidTest`, `clean`, publishing
(`publish*`, `bundleRelease`), installing over an app that holds data someone needs.
