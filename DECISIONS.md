# DECISIONS.md — Architectural Decision Records (ADR)

> Historical record of significant architectural decisions, alternatives considered, trade-offs, and rationale for `flutter_blueprint`.

---

## ADR-001: Pure-Dart Desktop CLI Package Separating Generator from Generated Flutter Apps

- **Status:** Accepted
- **Context:** `flutter_blueprint` runs as a global CLI (`dart pub global activate flutter_blueprint`) on developer workstations (Windows, macOS, Linux) while generating full Flutter apps targeting Mobile, Web, and Desktop.
- **Decision:** Keep the root `pubspec.yaml` pure Dart (`sdk: >=3.5.0 <4.0.0`, no `flutter` SDK dependency) and exclude CLI-only terminal dependencies (`interact`) from `lib/flutter_blueprint.dart` public exports.
- **Alternatives Considered:**
  1. Making `flutter_blueprint` a Flutter package/plugin—rejected because pure-Dart `pub global` activation is faster, avoids Flutter engine overhead for CLI usage, and previously caused pub.dev platform scoring issues.
  2. Exporting `CliRunner` in the library barrel—rejected because `dart_console` causes platform compatibility conflicts for non-desktop programmatic consumers.
- **Trade-offs:** Generated Flutter templates live as Dart string builders (`lib/src/templates/`) and must be validated via template tests and generated-project `flutter analyze` E2E checks rather than direct compile-time analysis inside `lib/`.

---

## ADR-002: Strangler Fig Refactoring to `CliRunnerV2` & `CommandRegistry`

- **Status:** Accepted
- **Context:** The original CLI runner grew into a ~1,800-line god class with 5 incompatible command signatures and hard-coded dispatch branches.
- **Decision:** Introduce `Command` / `BaseCommand` (`lib/src/cli/command_interface.dart`), `CommandRegistry` (`lib/src/cli/command_registry.dart`), and a slim `CliRunnerV2` dispatcher (`lib/src/cli/cli_runner_v2.dart`), wired into `bin/flutter_blueprint.dart`.
- **Alternatives Considered:**
  1. Rewriting everything in one big-bang PR—rejected due to regression risk across 7+ commands.
  2. Using `package:args` `CommandRunner` directly—rejected because unified `Result<CommandResult, CommandError>` return values and injected `CommandContext` were cleaner to enforce on a custom `BaseCommand` contract.
- **Trade-offs:** Special two-token routing (`add feature <name>`) is handled explicitly in `CliRunnerV2._handleAdd` rather than `CommandRegistry` top-level single-word lookup.

---

## ADR-003: Typed `Result<T, E>` & `BlueprintException` Hierarchy Over Ad-Hoc Exceptions

- **Status:** Accepted
- **Context:** Scattered `try/catch` blocks and direct `exit()` calls made commands and generators hard to compose and test.
- **Decision:** Adopt Dart 3 `sealed class Result<T, E>` (`Success` / `Failure`) paired with `BlueprintException` subclasses (`CommandError`, `ConfigurationError`, `ProjectGenerationError`, `TemplateRenderError`, `RefactoringError`, `FileOperationError`, `ValidationError`).
- **Alternatives Considered:**
  1. Unchecked exceptions with top-level catch—rejected because error cases become invisible in method signatures.
  2. Adding an external functional programming dependency (`fpdart` / `dartz`)—rejected to keep CLI dependencies minimal and zero-overhead.
- **Trade-offs:** Callers must unwrap or pattern-match via `.when()`, `.isFailure`, or `.valueOrThrow`, slightly increasing verbosity at call sites in exchange for explicit failure handling.

---

## ADR-004: `ITemplateRenderer`, `TemplateRegistry`, and `CachedTemplateRenderer`

- **Status:** Accepted
- **Context:** 20+ template files mixed static and top-level builders, selected via a brittle `switch/case` in the legacy generator, and repeated generations re-rendered identical template graphs.
- **Decision:** Standardize on `ITemplateRenderer` + `TemplateRegistry.selectFor(config)`, bridge existing `TemplateBundle` builders via `TemplateBundleAdapter` / `SimpleTemplateBundleAdapter`, and wrap renderers in `CachedTemplateRenderer` keyed by canonical JSON of all render-affecting `BlueprintConfig` fields.
- **Alternatives Considered:**
  1. Immediate rewrite of all 23 template files to Mustache files—rejected as high-effort and unnecessary when adapters preserve existing tested template logic.
  2. Keying cache with `String.hashCode`—superseded after audit identified 32-bit hash collision risks and missing `graphqlClient` / `apiConfig` fields.
- **Trade-offs:** Cache lives in process memory (30-minute TTL); long-running programmatic hosts must call `CachedTemplateRenderer.clearCache()` if testing memory limits.

---

## ADR-005: Security-First File I/O, Input Validation & Generated App Guardrails

- **Status:** Accepted
- **Context:** A scaffolding CLI writes dozens of files to user-supplied paths and generates networking/auth code for enterprise Flutter apps.
- **Decision:** Centralize validation in `InputValidator` and `IoUtils` (canonical path containment via `p.isWithin`, size caps, bounded parallel batch writes), and ship OWASP-aligned headers, SSRF checks, rate limiting, error sanitization, and SHA-256 certificate pinning in `SharedComponents`.
- **Alternatives Considered:**
  1. Delegating path safety solely to OS permissions—rejected because path traversal (`../`) and accidental system directory writes are preventable at the CLI boundary.
- **Trade-offs:** `validateTargetDirectory` checks OS system root prefixes (`/etc/`, `/bin/`, `/usr/`, `/sys/`, `/proc/`) rather than matching directory names anywhere in the path, avoiding false positives on paths like `/home/dev/bin/my_app`.

---

## ADR-006: AI Governance & Production-Readiness Scaffolding

- **Status:** Accepted
- **Context:** Generated Flutter apps often lack CI guardrails, MASVS compliance traceability, crash symbolication workflows, and consistent AI coding rules across Copilot/Cursor/GitHub.
- **Decision:** Add `AIGovernanceScaffolder` (levels: `minimal`, `standard`, `full`; CI modes: `advisory`, `mixed`, `blocking`) and `ProductionReadinessScaffolder` (secure obfuscated release build scripts, symbolication docs, Sentry release context, Dependabot + dependency drift workflow).
- **Alternatives Considered:**
  1. Shipping governance docs only in `flutter_blueprint` README—rejected because teams need per-project, stack-aware policies generated alongside their app.
- **Trade-offs:** Generated repositories receive extra governance/release files by default (`with-ai-governance` defaults to true in `init`); users can opt out with `--no-with-ai-governance` or choose `minimal`.

---

## ADR-007: Repository Engineering Environment & Automated CI Quality Gates

- **Status:** Accepted
- **Context:** While `flutter_blueprint` generated CI and governance assets for *target* apps, the package repository itself lacked root agent governance (`AGENTS.md`, `MEMORY.md`, `DECISIONS.md`, `WORKFLOWS.md`), verified `references/`, and a GitHub Actions CI workflow for `flutter_blueprint` itself.
- **Decision:** Establish the 5-agent governance framework, verified `references/` documentation, local verification script (`scripts/verify_quality_gates.sh`), and `.github/workflows/ci.yml` running format, `dart analyze`, `dart test`, and `dart pub publish --dry-run`.
- **Alternatives Considered:**
  1. Relying only on manual pre-publish checks in `scripts/publish.sh`—rejected because regressions slip into `main` without PR-level automated gates.
- **Trade-offs:** Standard `dart test` runs unit/template/CLI tests in CI, while heavy network/Flutter-SDK E2E tests (`test/e2e/generate_and_analyze.dart`) remain gated behind explicit E2E/Flutter-installed jobs.

---

## ADR-008: Composable Overlays for Declarative Routing, Multi-Flavor Runs, Feature Upgrade Sync & CI Smoke Matrix

- **Status:** Accepted
- **Context:** State-specific templates (`provider`, `riverpod`, `bloc`, `getx`, `web`, `desktop`, `universal`) previously duplicated `MaterialApp`/`AppRouter` wiring, lacked `go_router` auth redirect support, lacked multi-flavor IDE run configs, did not generate feature unit tests or JSON-inferred models during `add feature`, and offered no safe way to re-sync CI/security/governance templates without overwriting feature code.
- **Decision:**
  1. Introduce `RoutingStrategy` (`navigator`, `go_router`, `getx`) and `includeFlavors` on `BlueprintConfig`, implemented post-render via `RoutingAndFlavorScaffolder` inside `FeatureOverlayBuilder` (`AuthRedirectGuard`, `MaterialApp.router`, `main_{dev,staging,prod}.dart`, `config/*.json`, `.vscode/launch.json`).
  2. Extend `FeatureGenerator` & `AddFeatureCommandV2` with `JsonModelGenerator` (`--model-json`, `--freezed`), `ApiConfig` remote payload unwrapping, Riverpod repository DI wiring, `GoRouter` route injection, and matching feature unit tests (`--tests`).
  3. Add `UpgradeCommand` (`upgrade` / `sync`) to selectively re-sync CI, security config/release scripts, and AI governance files from `blueprint.yaml` while explicitly excluding `lib/features/**`, `lib/main.dart`, and `pubspec.yaml`.
  4. Add a `generated-project-smoke` matrix job in `.github/workflows/ci.yml` that scaffolds 5 representative permutations and runs `flutter pub get`, conditional `build_runner`, `flutter analyze`, and `flutter test`.
- **Alternatives Considered:**
  1. Duplicating `go_router` and flavor templates inside every single platform/state template file—rejected due to extreme maintenance drift across 7 template bundles.
  2. Pulling `package:analyzer` into CLI runtime dependencies—rejected in favor of deterministic AST-free overlay markers and typed JSON schema inference via `dart:convert`.
- **Trade-offs:** Overlay transformations assume generated `app.dart` / `app_router.dart` follow `flutter_blueprint` conventions; custom user edits to `app_router.dart` should continue working as long as `GoRouter` / `RouteNames` structures are preserved.
