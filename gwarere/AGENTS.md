# Flutter & Serverpod project

This project is a Flutter app (frontend) backed by a Serverpod server (backend). Always build the app's backend with Serverpod.
Build for multiple users, use Serverpod's built-in authentication, which is already set up in `lib/server.dart`.

## What Gwaréré is

- A party game app for players in the same room, each on their own phone. The server owns the game; the phone shows the state and sends actions.
- First online game: Name Place Animal Thing (NPAT). Prompt card games run offline on one phone.
- Server: `gwarere_server/` (Serverpod 4 + Postgres). Pure game engines live in `lib/src/games/`; room code lives in `lib/src/rooms/`.
- Flutter app: `gwarere_flutter/`. Character-led style from `../skills/Gwaréré UI and UX guide.md`: almond-cream page, white 24 dp cards, pill buttons, Inter bundled in `assets/fonts/` (weights 400/600/700/800; `GText` styles `display`, `headline`, `title`, `body`, `label`), and animated wobbo sticker characters. Import Material from `package:material_ui/material_ui.dart`, not `flutter/material.dart`.
- Auth is anonymous only. `SessionCubit` restores the stored session or signs in anonymously on first launch using `AnonymousIdpEndpoint` in `lib/src/auth/anonymous_idp_endpoint.dart`.
- Tables: `Room`, `Player`, `Round`. Wire models: `RoomView`, `PlayerView`, sealed `GameView`. The design is in `../architecture.md` and `../skills/Gwaréré UI and UX guide.md`.
- Current state: steps 1 and 2 are done; the Flutter UI follows the 26 Dec UI/UX guide and `../skills/wobbo_guide.md` (wobbo 0.4.0). Server: anonymous sign-in, models/migrations, and the room lobby endpoints (`RoomEndpoint`: `createRoom`, `joinRoom`, `watchRoom`, `leaveRoom`; `startGame`, `act`, `nextRound` are step 3–4) with `RoomException`/`RoomErrorCode`, `RoomRules`, `JoinAttemptLimiter`, server-only `RoomChanged` stream events, and integration + unit tests. Flutter: `SessionCubit` (session, name, character, onboarding progress) with SharedPreferences stores for name, character and onboarding; `OnboardingFlow` (5 steps: Hello → Try it with letter T → pick a character from 11 → type name → result card with Create room/Join room; Back keeps answers, saved each step); `SignedInFlow`/`SessionGate` with `EntryIntent`; `RoomBloc` + `RoomRepository`; `HomeScreen`, `JoinRoomScreen`, `LobbyScreen` (tour on first visit, join/reconnect `LiquidBanner`, leave `showStickerDialog`, offline/closed/empty `StickerEmpty`, host `SlideButton` disabled until step 3); shared UI kit in `lib/ui/` — `GameCharacter` (wraps wobbo `Sticker`; maps product moods to wobbo states, thinking/ready badges, `still`/reduced-motion support, `loadGameCharacters()` calls `Stickers.load()` before `runApp`), `StickerAvatar` (tap to react with a 1 s cooldown), `PlayerStage` (Hero-linked stickers on a stage; "Invite a friend" slot while alone), `GStickerButton`/`GWorkButton`/`GSlideButton` in `g_buttons.dart`, `RoomCode`, `GameCard`, `GTextField`, `GBanner`, `SoftButton` uses wobbo `Bouncy`, `SoftIconButton`. `LookAtPointer` wraps the app in `main.dart`, and `wobboLocalizationsDelegates` (`lib/core/wobbo_localizations.dart`) supplies legacy Material localizations for wobbo dialogs/tour. Tests: `flutter test` (61) and `dart test` in `gwarere_server` (38) pass.
- UI design notes: palette `GColors` (`cream #F1DAC4`, `white`, `ink #0D0C1D`, `spruce #214E34`, `olive #5C7457`, `mauve #754F44`, plus dark page `#0D0C1D`/card `#1B1A2E`/ink `#F1DAC4`); spacing `GSpace` 4/8/16/24/32; radii `GRadius` card 24, sheet 32, field 20, pill; `bouncySpring` from the guide. Root navigation is a floating pill (`lib/ui/g_nav_bar.dart` `GNavBar`: ink pill, three round `Bouncy` buttons, middle one 56 dp, selected one filled with spruce) hosted as `bottomNavigationBar` by `HomeShell` (`lib/features/home/view/home_shell.dart`) — three tabs: `GamesScreen` (`lib/features/games/`, list built from `game_catalog.dart`, one game today: `npat`), `HomeScreen` (middle button), and `PlaceholderScreen` (deliberately empty). Join and Lobby still take the whole screen and hide the pill. `GameCard` takes an optional `character` and `onTap` so the Games list can reuse it. Home is animated, one widget per motion, each owning and disposing its own controller and falling back to a fade under reduce motion: wobbo's `Enter` staggers the blocks in, `lib/ui/floating_bits.dart` `FloatingBits` drifts faint dice and stars behind the page, `lib/ui/tease_bubble.dart` `TeaseBubble` pops a teasing line with the player's name over the character, `GameCharacter` breathes (its shadow scales with it) and, with `reactsToTap`, answers a tap with a jump, wink or laugh while the app-wide `LookAtPointer` turns its eyes, and `lib/features/home/view/join_stack.dart` `JoinStack` is a deck of `gameCatalog` cards under Join room — drag tilts the front card, letting go springs it back or flies it off to deal the next, and a tap flips it to the one-line `rule`. Pills squash and give a light haptic (wobbo's buttons already do), and the selected nav icon bounces once on `bouncySpring`. `HomeScreen` wraps the player's character in a `Hero` with tag `character-<userId>`; `PlayerStage` layouts keep two stickers per row and grow the stage height for 5+ players. Widget tests call `loadGameCharacters()` in `setUpAll`, include `wobboLocalizationsDelegates`, wrap `MaterialApp.builder` in `MediaQuery(disableAnimations: true)` where motion is off, and pump fixed durations (wobbo timers live longer than `pumpAndSettle` tolerates — see the `settle` helper in `room_flow_test.dart`/`widget_test.dart`). Reactions are local UI only; a server `react` endpoint, game `startGame`/`act`/`nextRound`, awards and wardrobe are still to come.
- Server room rules: player name trimmed 1–20 runes; `gameId` in `[a-z0-9_-]{1,32}`; `duplicatePoints` in `{5, 0, -5}`; 4-letter room code from `ABCDEFGHJKLMNPQRSTUVWXYZ`; 10 failed joins per user per minute; rejoin is idempotent; host leaving passes host to the next player by lowest id, and the last player leaving deletes the room. Every change goes through transaction → room row lock → mutate → version+1 → commit → post `RoomChanged` on `room_$roomId`.
- Flutter room layer: `RoomBloc` handles create/join/watch/leave, reconnect backoff (1s doubling to 16s, state `RoomReconnecting`), and the host-change notice; `RoomWatchStopped`/`RoomWatchStarted` internal events are not used (`restartable()` drops them) — the watch loop is driven by a token and a manual `StreamSubscription`. Leaving stops the watch synchronously (without awaiting cancel) before calling `leaveRoom`.
- Next step: step 3 — NPAT engine (`lib/src/games/`), `startGame`/`act`/`nextRound` endpoints and timer, engine unit + endpoint integration tests, then the game screens (Letter with `FlipCard`, Answers with `TimerRing` and `WorkButton`, Waiting with `TypingDots`, Review with swipe cards and `right_answer`/`wrong_answer`/`time_out` stickers, Results with `ScoreColumn` and `showRecap`/`RecapBar`, winners with `crown`/`trophy`/`medal` stickers and `Mood.happy + Act.hop` / `Mood.laugh + Act.spin`). Add server reactions and later awards/wardrobe as the guide orders.

The server and Flutter app run under the Serverpod runner, a background process per server package. The user attaches to it with `serverpod start`. There is no need to check if the server is running: make the changes and call the `serverpod` MCP tools as needed. If the server is not running, an informative error message will be received from the MCP server. Then call `tail_runner_logs` to learn whether it is still starting or why it stopped. If nothing is running, start it with `serverpod runner start` in `gwarere_server`, which returns once the server is up and leaves it running for the user to attach to. If it fails, fix the cause it reports (a build error, a port held by another process, Docker) instead of retrying; only a `serverpod runner start` your shell killed on a timeout is run again, since the runner keeps starting. Flutter apps declared with `auto_launch` launch once the user attaches; launch any app before that with the MCP tool `spawn_flutter_app`. Leave the runner running, and run `serverpod runner stop` only when asked.

While running, the runner watches for file changes to run incremental code generation and hot reload both the server and the Flutter app. `serverpod runner status` prints its state and the server addresses, which are not always the configured ports when another Serverpod runner on the machine holds them.

Calling `serverpod generate` directly is not needed, but might be useful to troubleshoot when an incremental generation fails.

ALWAYS use the MCP server instead of the command line for the tasks below. The `serverpod runner` commands are the exception: they manage the stack itself. The runner exposes these tools over the JSON-RPC bridge socket at `gwarere_server/.dart_tool/serverpod/mcp.sock` (line-delimited JSON-RPC: `initialize`, then `tools/call` with `name` and `arguments`). Use the MCP server to:

- `create_migration` and `apply_migrations` for database (after you change data models).
- `create_repair_migration` if the database has drifted out of sync with the migrations.
- `tail_server_logs` to read logs from the server.
- `tail_runner_logs` to read the output of the runner itself (code generation, compilation, Docker, raw server output). The only tool that also works while the server is starting or after it stopped.
- `tail_flutter_logs` to read the raw stdout/stderr of the Flutter app.
- `hot_reload` / `hot_restart` to reload or restart the server and the Flutter app. ALWAYS call `hot_restart` after doing changes in the Flutter app that may not work with normal hot reload (which is automatically applied).
- `spawn_flutter_app` to start a Flutter app declared under `serverpod: flutter_apps:` in the server `pubspec.yaml`.
- `get_flutter_app_dtd` (Dart tooling daemon) for connecting to the app through the `dart` MCP.

NEVER edit generated code. The server's `lib/src/generated/` directory and the whole `gwarere_client` package are rewritten by the code generator. Change the `.spy.yaml` models, the endpoints, or `lib/server.dart` instead.

Migrations are a narrow exception: the `migration.sql` of a generated migration MAY be edited by hand when the generated SQL would lose data — to add a data transformation, or to reach a destructive change through non-destructive steps. Never touch the other files in the migration directory, and keep the schema the SQL ends up with identical to `definition.sql` — new databases are created from that file and never run `migration.sql`.

Only when the MCP is not available or `serverpod runner start` cannot bring the server up, fall back to the CLI in the server package:

- `serverpod generate` to regenerate the client and the generated server code.
- `serverpod create-migration` after changing a model with a `table` (add `--force` for destructive changes). It only writes the migration; the runner applies pending migrations when it boots the server.

Tests need no Docker. `config/test.yaml` sets `database.dataPath`, so Serverpod starts and manages the test database (an embedded PostgreSQL) itself, and the project's `docker-compose.yaml` is not used for it. Just run `dart test` in the server package.

Checklist after doing changes, in this order:

- `dart analyze` (CLI)
- `dart format` (CLI)
- `create_migration` and `apply_migrations` (MCP - only if necessary)
- Do `serverpod` MCP `hot_restart` if required (hot reload is done automatically). Will also hot restart Flutter app
- Run tests, if applicable (`dart test` in the server package)
- Check `serverpod` MCP `tail_server_logs` and `tail_flutter_logs` for any issues.

If the user asks you to test the app:

1. Use `get_flutter_app_dtd` (`serverpod` MCP) to get the Flutter app's DTD
2. Pass the DTD to `connect_dart_tooling_daemon` (`dart` MCP) to connect to the app
3. Use `flutter_driver` (`dart` MCP) to navigate through the app

The app is launched from `gwarere_flutter/lib/driver.dart`, which starts the Flutter driver extension with text entry emulation turned off so the app stays usable by hand. To let the driver type, set `enableTextEntryEmulation: true` there and `hot_restart` the app.

IMPORTANT: After building the first version of the app, update this AGENTS.md file with information about the app we're building. KEEP the info about the MCP server and the checklist. Remove this paragraph.
