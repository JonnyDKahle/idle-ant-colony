# Ant Colony — a passive focus game

Keep the app open and your underground ant colony grows: the queen lays eggs,
eggs hatch into workers, and workers dig out a predefined cave. **Leave the
app and termites attack** — the longer you were gone, the bigger the wave.
Short distractions are survivable by a developed colony; long or repeated
absences can wipe it out. There are no upgrades, currencies, timers, or taps —
just a calm scene that rewards staying off your phone.

- **Platform:** iOS (portrait only), fully offline, no backend, no accounts.
- **Built with:** Flutter 3.44 / Dart 3.12, [Flame](https://flame-engine.org) 1.37 for the scene.

---

## 1. Engine choice

The colony scene uses **Flame**; everything else (menus, overlays, the
hold-to-end gesture) is plain Flutter. The spec asks for a lightweight
Flutter-native approach *unless* a game framework gives a clear advantage —
here it does:

- `SpriteAnimation` sprite-sheet playback for ants/termites/queen/eggs/effects.
- A component tree with object pooling for up to 100 ambient ants.
- A single, cleanly **pausable** game loop (`pauseWhenBackgrounded`) that stops
  the scene the instant the app leaves the foreground.
- Effect/timer primitives for the combat choreography.

Crucially, **Flame only renders**. The authoritative simulation lives in pure
Dart (`lib/features/**/domain`), so all the important logic is unit-testable
with a fake clock and has no dependency on the render layer.

---

## 2. Architecture

Layered, with immutable state and pure functions at the core:

```
Presentation  (screens, widgets, Flame render)   lib/features/**/presentation, lib/features/game
    │  observes
Simulation    (ColonyController — coordinator)    lib/features/colony/simulation
    │  calls
Domain        (immutable models + pure functions) lib/features/**/domain
    ▲  used by
Platform      (persistence, audio, haptics,       lib/core/**
               keep-awake, clock, lifecycle)
```

### Authoritative-state principle
Logical state (`workerCount`, `totalWorkersProduced`, `excavationStep`,
fractional progress) is **separate** from visual state (sprite positions,
animation frames). Combat is resolved **transactionally the instant the app
resumes** and persisted *before* any animation plays; the Flame layer merely
**replays** the already-decided outcome. An interruption mid-combat therefore
never double-applies deaths.

### Lifecycle state machine (`lib/core/lifecycle/`)
```
idle ──startSession──▶ foreground ──paused──▶ backgroundDepartureRecorded
                          ▲                          │ resumed
                          │                          ▼
                          └── attackSurvived ── resolvingAttack ◀─ pendingAttack
                                                                    │ (0 termites)
                          └───────────── attackEmpty ───────────────┘
```
- The departure timestamp is written on the **first** confirmed `paused`/
  `hidden` transition and **ignored on duplicates**. A transient `inactive`
  (Control Centre, a passing banner) is **not** treated as leaving.
- The timestamp is cleared only after the return is fully processed + persisted.
- On cold start, a persisted departure + `sessionActive` reconstructs
  `backgroundDepartureRecorded`, and the focus screen resolves the owed attack.

### Simulation formulas (`lib/core/config/balance.dart`)
| Quantity | Value |
|---|---|
| Worker production | 1 worker / **180 s** of active foreground focus |
| Population cap | **100** |
| Excavation steps | **100** (1 per new worker, gated by monotonic `totalWorkersProduced`) |
| Full colony time | 100 × 180 s = **5 hours** uninterrupted |
| Termite generation | 1 termite / **36 s** of absence |
| Wave cap | **40** termites (reached at 24 min away) |
| Combat | `losses = min(w,t)`, `survivingTermites = max(0, t−w)`, any survivor kills the queen |

**Termite accumulation:** `termiteProgress += absence/36`; `count =
min(40, floor(termiteProgress))`. Only the **fractional remainder** is carried
forward — any whole surplus above the cap is **discarded**, so one long absence
can't chain into a second maximum wave.

### Persistence schema (`SharedPreferences`, versioned JSON)
- `colony_state_v1` — queen/population/cave/fractional progress/session +
  departure timestamps/lifetime maxima/current-session stats.
- `high_scores_v1` — largest population, longest unbroken focus, deepest cave,
  longest session, biggest wave survived.
- `settings_v1` — sound effects / ambience / haptics.

Loads are **defensive**: corrupt JSON never crashes; it recovers to a valid
state (preserving settings/high scores where possible) and logs in debug.
State is saved on every meaningful event (worker born, excavation, session
start/end, background, resume, before/after combat, destruction, high scores).

---

## 3. Project structure

```
lib/
  main.dart                     boot: orientation, load assets, wire services
  app/                          App shell, ColonyScope, theme, shared widgets
  core/
    config/balance.dart         all tunable constants
    clock/                      injectable Clock (System / Fake)
    lifecycle/                  pure state machine + WidgetsBindingObserver
    persistence/                ColonyRepository (defensive, versioned)
    audio/ haptics/ keep_awake/ platform services (settings-gated, guarded)
    utils/                      time recovery, formatting
  features/
    colony/       domain (ColonyState, Production), data (CaveLayout), simulation (ColonyController), presentation (Home)
    attack/       domain (termite math + combat)
    focus_session/presentation (FocusScreen: Flame + hold-to-end + resume)
    summary/      domain + presentation (session summary, game over)
    settings/     domain + presentation
    high_scores/  domain + presentation
    game/         ant_colony_game.dart + components (queen/worker/termite/egg/dirt/effects/attack director)
  debug/          debug_panel.dart (kDebugMode only)
assets/
  images/{sprites,backgrounds,illustrations}/  generated PNG sprite sheets & art
  data/cave_layout.json                          generated cave geometry (source of truth)
  audio/                                         generated offline WAVs
tool/generate_assets/          Python asset generators (Pillow + stdlib)
test/                          unit, controller-integration and widget tests
```

---

## 4. Running the app

```bash
flutter pub get

# iOS (requires macOS + Xcode):
flutter run -d ios                 # on a simulator or device
open ios/Runner.xcworkspace        # or build/archive from Xcode

# Quick look on any platform during development:
flutter run -d chrome              # or -d windows / -d macos
```

> **Note:** this project is configured for **iOS** (portrait-locked in
> `Info.plist`, app icon + launch screen set). Building the final `.ipa`
> requires macOS + Xcode. All logic, tests, and asset generation run on any
> platform.

---

## 5. Running the tests

```bash
flutter analyze      # 0 issues
flutter test         # 61 tests
```

Coverage includes the spec's required pure-function tests plus controller
integration for the lifecycle edge cases:

- Worker production from elapsed active time; fractional progress preservation.
- Termite count, fractional accumulation, the 40-cap, and excess discarding.
- Combat outcomes (survive / mutual / destroyed / zero workers).
- Cave progression, population cap, monotonic excavation after losses.
- High-score updates; negative & absurd durations; timestamp recovery.
- Lifecycle transitions (duplicate-pause ignore, resume-without-departure).
- Controller flows: start→focus→produce→end; leave→return→survive;
  leave→return→destroyed; **recovery after process termination**; rapid
  leave/return fractional accumulation; new-colony resets keeping high scores.
- End-to-end boot smoke test (loads real bundled assets, renders home).

Tests use an injectable `Clock`/`FakeClock` and drive lifecycle events
directly — **no real multi-minute waits**.

---

## 6. Regenerating assets

All art and audio are **original** and generated programmatically (no
third-party packs). Sprites/backgrounds/illustrations/icons use
[Pillow](https://python-pillow.org); audio uses only the Python stdlib.

```bash
pip install Pillow
python tool/generate_assets/build_all.py
```

Outputs into `assets/` and the iOS `AppIcon`/`LaunchImage` sets. Sprite-sheet
specs (base resolution, frame sizes, frame counts, naming) are documented in
[`tool/generate_assets/README.md`](tool/generate_assets/README.md).

`assets/data/cave_layout.json` is the **single source of truth** for cave
geometry — `generate_background.py` emits both the painted background and the
ordered excavation cells, so the simulation and the art can never drift.

---

## 7. iOS release checklist

- Bundle id: set `PRODUCT_BUNDLE_IDENTIFIER` in Xcode (default org
  `com.antcolony`).
- Portrait-only + full-screen: configured in `ios/Runner/Info.plist`.
- App icon: `ios/Runner/Assets.xcassets/AppIcon.appiconset` (all sizes filled).
- Launch screen: dark background + centred ant (`LaunchScreen.storyboard`).
- No network / Screen Time / Accessibility / VPN permissions are requested —
  the lifecycle-timestamp method needs none.
- Set version via `flutter build ipa --build-name=1.0.0 --build-number=1`.
- App Store metadata placeholders live in
  [`docs/app_store_metadata.md`](docs/app_store_metadata.md).

---

## 8. Design decisions & documented defaults

- **Cave cells vs steps:** the generated layout has ~145 art cells but the
  domain uses a canonical **100 excavation steps**; the renderer reveals cells
  *proportionally* to the step, so 100 workers = 5 hours = 100% regardless of
  cell count.
- **Confirmed-exit rule:** only `paused`/`hidden`/`detached` record a
  departure; `inactive` does not (spec §8: don't treat transient inactive as a
  confirmed exit). Every real background exit during a session counts — no
  grace period, no whitelist.
- **At the population cap** stored worker progress is clamped to ≤1.0 so it
  can't accumulate unbounded; a later attack that frees a slot lets it complete.
- **Excess termite progress above the 40 cap is discarded** (spec-preferred) to
  avoid repeated maximum waves from a single absence.
- **Foreground timing** is driven by the scene's frame delta, capped at 1 s per
  tick to survive long frame stalls; absence uses wall-clock timestamps.

---

## 9. Known limitations

- The final `.ipa` archive must be produced on macOS + Xcode (Apple
  requirement). Everything else — logic, tests, assets — is cross-platform.
- Pixel art is procedurally generated: cohesive and original, but intentionally
  simple. Re-running the generators (or hand-editing the PNGs) is the intended
  path to richer art.
- Audio is generated (calm drones/blips), low-volume by default and fully
  offline; swap the WAVs for bespoke sound without code changes.

---

## 10. Manual iPhone test checklist

1. Launch → home shows the saved colony; no production starts.
2. Start Focus Session → scene only, screen stays awake, no persistent UI.
3. Watch: queen lays, egg hatches, worker digs, cave grows.
4. Press-and-hold the surface 2 s → circular indicator → session summary (no
   termites). Partial worker progress is preserved.
5. Start a session, background via the home gesture, return after ~5 min →
   ~8 termites attack; workers fight 1:1; survivors return.
6. Background for 30+ min → 40-termite wave; if it exceeds your workers, the
   queen dies → game over → Start New Colony.
7. Force-quit while away, relaunch → the owed attack still resolves.
8. Lock screen / take a call mid-session → counts as leaving.
9. Toggle sound/ambience/haptics in Settings; confirm no Settings access during
   a session. Reset All Data asks for confirmation.
10. Verify portrait lock, safe-area layout, and crisp pixels across iPhone sizes.
