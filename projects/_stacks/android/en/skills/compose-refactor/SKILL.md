---
name: compose-refactor
description: Moving a screen from XML (Fragment or Activity) to Jetpack Compose without regressions — behaviour inventory, state and actions, layout, wiring next to the old screen, tests, comparison. Use when asked to rewrite or move an existing screen to Compose. Not for new screens and not for small Compose edits.
---

# Moving a screen from XML to Compose

The goal is the same screen on a different technology. Behaviour and looks don't change unless asked.
Don't silently fix a defect of the old screen: report it and ask.

## 0. Reference and boundaries

1. Find a screen in the project that has already been moved to Compose and use it as the reference: base
   classes, names, DI, navigation, theme. This skill gives the order of work, the reference gives the
   specifics. If there is no such screen, propose a structure and wait for the answer before writing code.
2. Settle with the user what the task doesn't say:
   - whether the old screen stays behind a flag or is replaced right away;
   - whether the whole screen moves, or a part of it through `ComposeView`;
   - whether logic moves out of the old ViewModel or only the UI changes.

## 1. Inventory of the old screen, before any code

Read the layout, Fragment or Activity, adapters, ViewModel, styles and resources. Write down a list to
check against later:

- states: loading, content, empty, error, partial data;
- actions: taps, long taps, swipes, pull-to-refresh, search, pagination;
- one-off events: navigation, dialogs, snackbars, another screen's result, system permissions;
- lifecycle: what loads on start and on return, what survives rotation and process death;
- the back button, keyboard, system bar insets;
- analytics: the event and the moment it is sent;
- variants: dark theme, RTL, large font, tablet, flavor differences;
- `contentDescription`, `testTag` and ids that UI tests rely on.

## 2. State and actions

- The UI gets one immutable state and sends actions; there is no business logic in a composable.
- The ViewModel or a mapper prepares the UI state: formatting, choice of strings, visibility of blocks.
- Navigation and dialogs are one-off events or a state field, whichever the project uses. Don't lose them on
  rotation and don't show them twice.
- If the old ViewModel already exposes a usable state, don't rewrite it: smaller diff, smaller risk.

## 3. Layout

- The root composable connects the ViewModel and the UI; under it is a stateless function that can be shown
  in a `@Preview` for each state from the inventory.
- Collect state with `collectAsStateWithLifecycle()` if the dependency is there.
- Components, colors, spacing and strings come from the project's design system and resources. If a component
  is missing, ask before adding a shared one.
- `RecyclerView` → `LazyColumn` with a stable `key`; for different row types, `contentType`.
- In a Fragment, set `ViewCompositionStrategy.DisposeOnViewTreeLifecycleDestroyed` on the `ComposeView`.
- What isn't moved yet (a map, a WebView, a custom View) goes through `AndroidView`.
- Old dialog fragments may stay and be shown on an event: moving them is a separate task.

## 4. Wiring

- If the old screen stays behind a flag, don't change its code except for a rename or a move if that is the
  project's custom. There is one point of choice: where navigation creates the screen.
- Arguments, the screen result and deep links work the same in both versions.
- The old screen is removed only by the user's decision, together with the layout, styles, adapters and
  strings nobody else refers to (check by searching).

## 5. Tests and comparison

- ViewModel and mapper tests follow the `unit-tests` skill: every state and action from the inventory.
- Don't delete the old screen's tests while it is in the build.
- Go through the inventory item by item: where it is in the new code and what verified it. Say plainly what
  you didn't check.
- Looks and gestures are confirmed only by a run: give the "old and new screen side by side" scenario to
  `device-checker` or to the user.

## What often gets lost

- scroll position and typed text after rotation (`rememberSaveable`);
- the screen-shown event is sent on every recomposition instead of once;
- a double tap opens the screen twice;
- the keyboard covers the input field;
- touch targets smaller than 48dp, missing labels for TalkBack.
