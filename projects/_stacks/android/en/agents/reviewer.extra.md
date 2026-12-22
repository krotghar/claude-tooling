## Android: Compose, UDF, Kotlin, coroutines

An addition to the sections above: they come first, then this one. The project's agreements in `CLAUDE.md`
win. A finding needs a consequence: what breaks, gets lost or slows down, and under what conditions.

**UDF and layers**

- A composable shows state and sends actions. Requests, formatting, sorting and choices by business rules
  belong in the ViewModel or a mapper.
- State is immutable and changes atomically (`update { }`), not by separately reading and writing `value`:
  a concurrent update gets lost.
- A one-off event (navigation, snackbar) isn't lost without a subscriber and isn't repeated after rotation.
- A mapper has no side effects. A light conversion doesn't need its own use case.
- `StateFlow` / `Flow` is exposed, not the mutable type.

**Compose**

- Side effects only in `LaunchedEffect`, `DisposableEffect`, `SideEffect`; the effect's keys match what it
  depends on. A long-lived effect gets the fresh lambda through `rememberUpdatedState`.
- A computing `remember` has keys for all its inputs, otherwise it shows stale data. User input is
  `rememberSaveable`.
- `LazyColumn` and `LazyRow`: a stable unique `key`; a duplicate key crashes the app.
- Extra recompositions: reading frequently changing state (scroll, animation) high in the tree. An unstable
  parameter is a finding only on a hot path: with strong skipping (the default since Kotlin 2.0.20) such
  components are skipped too, but compared by reference.
- `modifier: Modifier = Modifier` is the first optional parameter, applied to the root and once.
- Modifier order: `clickable` before and after `padding` gives different touch areas.
- A loading placeholder matches the content's size; parts of one animation share one source.
- Colors, sizes and strings come from the theme and resources; meaningful icons have `contentDescription`.

**Coroutines and lifecycle**

- `CancellationException` isn't swallowed: `catch (e: Exception)` and `runCatching` around a suspend call
  break cancellation.
- The scope matches the lifetime; `GlobalScope` and an own `CoroutineScope` without cancellation are findings.
- A repeated action: the previous load is cancelled or ignored, an old response doesn't overwrite a new one.
- Collecting a Flow in the UI is tied to the lifecycle (`repeatOnLifecycle`, `collectAsStateWithLifecycle`).
- In a Fragment it's `viewLifecycleOwner`, not the fragment itself; the binding is cleared in `onDestroyView`.
- A blocking call doesn't run on `Main`; the dispatcher is passed from outside.
- `stateIn` and `shareIn` aren't created anew on every function call.

**Kotlin and the platform**

- `!!` and an unchecked `as` are findings if the value comes from outside: network, `Bundle`, deep link.
- `when` over `sealed` and `enum` is exhaustive, without an `else` that swallows a new variant.
- Server response: a missing field or an unknown enum value doesn't crash the screen.
- Process death: what's needed to restore is in `SavedStateHandle` or the arguments.
- Reflection and serialization: R8 rules cover the new models, otherwise only release crashes.
- No Context or View is kept in a ViewModel or a singleton.
