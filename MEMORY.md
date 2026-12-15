# MEMORY.md — Durable Project Knowledge & Lessons Learned

> **Purpose:** Long-term architectural memory, verified invariants, constraints, and hard-won lessons for `flutter_blueprint`.
> **Rule:** Never use this file as a temporary scratchpad, sprint log, or conversation dump. Only record durable, high-signal facts.

---

## 1. Project Core Facts

- **Package:** `flutter_blueprint` (current version `3.0.0`, Dart SDK `>=3.5.0 <4.0.0`).
- **Nature of Package:** Pure-Dart CLI tool (`platforms: windows, linux, macos` in `pubspec.yaml`) that **generates** multi-platform Flutter projects (Mobile, Web, Desktop, Universal).
- **Public Library Boundary:** `lib/flutter_blueprint.dart` intentionally does **not** export `CliRunnerV2` or `InteractivePrompter` because `interact` (`dart_console`) relies on desktop terminal APIs; programmatic callers use `ProjectGenerator`, analyzers, config models, and `TemplateRegistry`.
- **CLI Entry Point:** `bin/flutter_blueprint.dart` instantiates `CliRunnerV2` (`lib/src/cli/cli_runner_v2.dart`), which dispatches registered commands (`init`, `analyze`, `doctor`, `optimize`, `refactor`, `share`, `update`) and handles the two-word `add feature <name>` command.

---

## 2. Key Architectural Patterns & Invariants

- **Strangler Fig v2 Architecture:**
  - `lib/src/core/result.dart` (`sealed class Result<T, E>`) + `lib/src/core/errors.dart` (`BlueprintException` hierarchy) enforce explicit error returns instead of scattered `try/catch` or `exit()` calls.
  - `lib/src/core/service_locator.dart` provides lightweight DI (`register`, `registerFactory`, `registerInstance`, `get`, `tryGet`) with `ServiceLocator.forTesting()` for isolated tests.
  - `lib/src/templates/core/template_interface.dart` (`ITemplateRenderer`, `TemplateRegistry`, `SharedComponents`) and `template_engine.dart` (`TemplateBundleAdapter`, `SimpleTemplateBundleAdapter`) adapt legacy `TemplateBundle` builders without rewriting all 20+ template files at once.
- **Caching Contract (`CachedTemplateRenderer`):**
  - Cache keys must include **every** `BlueprintConfig` property that affects rendered output (including `renderer` name, `graphqlClient`, and all `ApiConfig` fields) and use the canonical JSON string directly rather than `.hashCode` to prevent collisions.
- **Persistence & Manifests:**
  - Generated projects store `blueprint.yaml` via `BlueprintManifestStore` (`lib/src/config/blueprint_manifest.dart`), which `add feature` and `share config` rely on.
  - Team shared configs live in `~/.flutter_blueprint/configs/*.yaml` via `ConfigRepository` (`lib/src/config/config_repository.dart`).
- **Security & I/O Guardrails:**
  - `InputValidator` validates Dart package names (blocking reserved words, built-in types, leading/trailing/consecutive underscores), relative paths, target directories, commands, and YAML keys.
  - `IoUtils` enforces `maxFileSize` (10 MB), `p.isWithin` canonical containment, and bounded parallel writes (`defaultConcurrency = 10`, `maxConcurrency = 50`).
  - `AIGovernanceScaffolder` and `ProductionReadinessScaffolder` generate OWASP MASVS/MASWE checklists, secure release build scripts (`--obfuscate`, `--split-debug-info`), Sentry context helpers, and GitHub Dependabot/dependency-drift workflows inside generated apps.

---

## 3. Environment & Tooling Constraints

- **SDK Availability Check:** Always verify whether `dart` / `flutter` binaries exist in the current shell environment before claiming test or analyzer execution. Some headless agent sandboxes do not include the Dart/Flutter SDK.
- **Test Isolation:**
  - `ProjectGenerator(runFlutterBootstrap: false)` skips `flutter create .` and `flutter pub get` so generator tests run fast without spawning Flutter processes or requiring network access.
  - `DoctorCommand` accepts an injected `_ProcessRunner` for deterministic unit testing.
  - `UpdateChecker` suppresses banners in CI environments (`CI`, `GITHUB_ACTIONS`, `GITLAB_CI`, `CIRCLECI`, `TRAVIS`, `TF_BUILD`, etc.) and intentionally caches **only** `latestVersion` + `timestamp`—never `currentVersion`—to avoid stale upgrade banners after self-update.
- **Version Synchronization Points:** Whenever bumping the package version in `pubspec.yaml`, also update:
  1. `VersionReader._currentVersion` in `lib/src/utils/version_reader.dart`
  2. `User-Agent` header in `lib/src/utils/dependency_manager.dart`
  3. `CHANGELOG.md`

---

## 4. Lessons Learned (Audited Cracks & Fixes)

- **CLI Arg Stripping:** `arguments.where((arg) => arg != commandName)` strips positional args that match the command name (e.g., `flutter_blueprint init init`). Only remove the first matching command token.
- **Subcommand `--help`:** `ArgParser` in `CliRunnerV2` must explicitly register `--help`/`-h` per subcommand (including `add feature`); otherwise `<command> --help` throws `FormatException`.
- **Raw String Regexes in Templates:** Inside Dart raw strings (`r'...'`), `\\s` and `\\b` match literal backslashes instead of whitespace/word boundaries. Use single backslashes (`r'\s'`, `r'\b'`).
- **Dart `X509Certificate.sha256` Type:** `cert.sha256` in `dart:io` is `Uint8List`, not `String`. Convert bytes to hex (`toRadixString(16).padLeft(2, '0')`) and use Dio 5's `IOHttpClientAdapter(createHttpClient: ...)` instead of the deprecated `onHttpClientCreate`.
- **`pubspec.lock` Parsing:** Package names sit at 2-space indentation under `packages:`. Parsing every line ending with `:` falsely treats nested keys (`version:`, `source:`, `description:`) as package names.
- **Target Directory System Guard:** Checking `parts.contains('bin')` rejects valid user folders like `/home/user/bin/my_app`. Check OS root system prefixes (`/etc/`, `/bin/`, `/usr/`, `/sys/`, `/proc/`) instead.
- **Wizard Mode Parity:** `InteractivePrompter.multiSelect` matches `defaultValues` by exact string equality; any label drift (e.g., `'API client...'` vs `'REST API client...'`) silently disables defaults. Also always inspect `Result` returned from `ProjectGenerator.generate()` in wizard mode.
- **Generated Pubspec Codegen Compatibility:** Generated Hive templates use `hive_flutter` with JSON serialization directly and do **not** use `@HiveType` codegen. Never emit `hive_generator` (`^2.0.1`) in generated `pubspec.yaml` files because it pins `source_gen ^1.0.0` and `build ^2.0.0`, which breaks `flutter pub get` against `freezed: ^3.2.2` and `ferry_generator: 0.12.0+3`.
- **Unified Feature Overlay (`FeatureOverlayBuilder`):** Optional feature templates (`websocket`, `push-notifications`, `media`, `maps`, `social-auth`, `theme-mode`) and platform-parity overlays (`hive`, `pagination`, `analytics`, `accessibility`, `graphql`, `extraPackages`) are composed in `FeatureOverlayBuilder.apply()` right after `ITemplateRenderer.render()` so Mobile, Web, Desktop, and Universal stay synchronized without duplicating logic across template files.
- **Streamlined CLI (`init`):** `InitCommand` supports `--preset quick|standard|enterprise`, `--output`/`-o`, `--force`/`-f`, `--yes`/`-y`, `--no-pub`, `--router navigator|go_router|getx`, `--flavors`, and a 3-step Quick Start interactive wizard path to keep developer setup fast.
- **Declarative Routing & Flavors (`RoutingAndFlavorScaffolder`):** `FeatureOverlayBuilder.apply()` invokes `RoutingAndFlavorScaffolder` after optional feature overlays to emit `go_router` + `AuthRedirectGuard` (`MaterialApp.router` / `GetMaterialApp.router`) and `main_{dev,staging,prod}.dart` + `config/*.json` + `.vscode/launch.json`. Note that `routes` generation inspects existing page files in `baseFiles` so templates without `settings` or `auth` pages never receive broken imports.
- **Feature Scaffolding (`FeatureGenerator` & `JsonModelGenerator`):** `add feature` infers typed entities/models from `--model-json` (optionally `--freezed`), unwraps `ApiConfig` remote payloads, wires Riverpod DI providers when data+domain are generated, injects `GoRoute` or `Navigator` or `GetPage` routes, and emits feature unit tests under `test/features/<name>/` when `includeTests` or `--tests` is enabled.
- **Safe Infrastructure Sync (`UpgradeCommand`):** `flutter_blueprint upgrade` (alias `sync`) reads `blueprint.yaml` and selectively updates CI, security hardening, and AI governance files with `--dry-run`, `--ci`, `--security`, `--governance`, and `--all`, never modifying `lib/features/**`, `lib/main.dart`, or `pubspec.yaml`.
- **CI Generated-App Smoke Matrix:** `.github/workflows/ci.yml` includes `generated-project-smoke` (requiring Flutter SDK) checking `provider_rest`, `riverpod_ferry_go_router`, `bloc_firebase_flavors`, `getx_full`, and `universal_web`.
