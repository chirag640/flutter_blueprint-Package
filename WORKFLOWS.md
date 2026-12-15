# WORKFLOWS.md — Development, Testing, Review & Deployment Workflows

> Operational runbooks for the `flutter_blueprint` Dart CLI package.

---

## 1. Local Development Workflow

### Prerequisites
- Dart SDK `>=3.5.0 <4.0.0` (verify via `dart --version`).
- Git.
- Optional (for full E2E generated-app analysis): Flutter SDK (`flutter --version`).

### Setup & Iterative Loop
1. **Sync dependencies:**
   ```bash
   dart pub get
   ```
2. **Understand before editing:**
   - Read `MEMORY.md`, `DECISIONS.md`, and the target module + its mirrored test file in `test/`.
3. **Implement small, focused changes:**
   - Follow Effective Dart style and `analysis_options.yaml` (`package:lints/recommended.yaml`).
   - Add `///` docstrings to public symbols and concise inline comments for non-obvious logic.
4. **Run local quality gates:**
   ```bash
   bash scripts/verify_quality_gates.sh
   ```
   Or individually:
   ```bash
   dart format --output=none --set-exit-if-changed .
   dart analyze
   dart test
   ```

---

## 2. Testing Workflow

The `test/` directory mirrors `lib/src/` and is grouped by verification scope:

| Test Suite | Location | Purpose | Network / Flutter SDK Required? |
| --- | --- | --- | --- |
| Core abstractions | `test/core/` | `Result`, `BlueprintException`, `ServiceLocator` | No |
| CLI & commands | `test/cli/` | `CliRunnerV2`, `CommandRegistry`, `InitCommand`, `UpgradeCommand`, `DoctorCommand` | No (uses mocks / fake runner) |
| Config & manifests | `test/flutter_blueprint_test.dart`, `test/src/config/` | `BlueprintConfig`, `SharedBlueprintConfig`, `ConfigRepository`, `PerformanceConfig` | No |
| Generators & templates | `test/generator/`, `test/templates/`, `test/src/generator/` | `ProjectGenerator` (`runFlutterBootstrap: false`), `FeatureGenerator`, `TemplateRegistry`, `SharedComponents` | No |
| Analyzers & refactoring | `test/src/analyzer/`, `test/src/refactoring/` | `BundleSizeAnalyzer`, `PerformanceAnalyzer`, `QualityIssue`, `RefactoringTypes` | No |
| Utilities | `test/src/utils/` | `InputValidator`, `Logger`, `ProjectPreview`, `VersionReader`, `UpdateChecker` | `UpdateChecker` has network-tolerant integration checks |
| Performance benchmark | `test/performance/parallel_io_benchmark.dart` | Parallel vs sequential file I/O throughput | No |
| E2E generated-app checks | `test/e2e/` | Full project generation + `flutter analyze` across feature/state permutations | `generate_and_analyze.dart` requires Flutter SDK |

### Running Targeted Tests
```bash
# Run a specific suite
dart test test/cli/
dart test test/templates/
dart test test/generator/project_generator_test.dart

# Run all non-E2E unit/integration tests
dart test --exclude-tags e2e
```

> **Note:** Always report exact test scope executed. Never claim full-suite pass if `dart` is unavailable or E2E suites were skipped.

---

## 3. Debugging Workflow

1. **CLI Argument & Dispatch Bugs:**
   - Inspect `bin/flutter_blueprint.dart` → `CliRunnerV2.run()` (`lib/src/cli/cli_runner_v2.dart`).
   - Check `_extractCommandName`, `_stripFirstCommandToken`, and the target command's `configureArgs`.
   - Test locally via:
     ```bash
     dart run bin/flutter_blueprint.dart <command> [args]
     ```
2. **Project / Feature Generation Bugs:**
   - Inspect `ProjectGenerator.generate()` (`lib/src/generator/project_generator.dart`) or `FeatureGenerator.generate()`.
   - Run with `ProjectGenerator(runFlutterBootstrap: false)` in a unit test writing to `Directory.systemTemp.createTemp(...)`.
   - If repeated runs yield stale output, inspect `CachedTemplateRenderer._computeCacheKey()` (`lib/src/templates/core/cached_template_renderer.dart`).
3. **Generated Code Compilation / Security Bugs:**
   - Check `SharedComponents` (`lib/src/templates/core/template_interface.dart`) and state-specific bundles in `lib/src/templates/`.
   - Generate a sample project into `/tmp/` and run `flutter analyze` + `flutter test` inside the generated project directory (when Flutter SDK is installed).
4. **CLI Self-Check:**
   - Run `dart run bin/flutter_blueprint.dart doctor --strict --verbose` on a target project to inspect `dart analyze`, `dart pub outdated`, and `dart fix --dry-run`.

---

## 4. Code Review Workflow

1. **Pre-Review Checklist (Author):**
   - Diff contains only task-scoped changes (no stray debug scripts or unrelated edits).
   - `dart format`, `dart analyze`, and `dart test` pass after final edit.
   - Public APIs documented; complex logic commented.
2. **Review Priority Order (Reviewer):**
   1. **Security & Data Safety:** Path validation, injection risks, secret/PII leakage, OWASP template regressions.
   2. **Correctness & Edge Cases:** `Result` failure handling, cross-platform paths (`package:path`), null/empty inputs, cache invalidation.
   3. **Architecture & Maintainability:** Layer boundaries, SOLID/DRY/KISS, backwards compatibility of `blueprint.yaml` & `lib/flutter_blueprint.dart`.
   4. **Tests & Documentation:** Adequate regression tests and updated `MEMORY.md` / `DECISIONS.md` / `CHANGELOG.md` if needed.
3. **Approval Gate:** Any breaking API change, CI/CD security change, or release action requires explicit human approval per `AGENTS.md` Section 6.

---

## 5. Release & Deployment Workflow (`pub.dev`)

> **Human Approval Required:** Never execute `git tag`, `git push --tags`, or `dart pub publish` without explicit human authorization.

1. **Pre-Release Checklist:**
   - Confirm clean git working tree on `main`.
   - Update version consistently in:
     - `pubspec.yaml` (`version: X.Y.Z`)
     - `lib/src/utils/version_reader.dart` (`_currentVersion = 'X.Y.Z'`)
     - `lib/src/utils/dependency_manager.dart` (`User-Agent: flutter_blueprint/X.Y.Z`)
     - `CHANGELOG.md`
   - Run full verification:
     ```bash
     bash scripts/verify_quality_gates.sh
     dart pub publish --dry-run
     ```
2. **Dry-Run & Publish (Human-Approved):**
   - Use `scripts/publish.sh <version>` (Linux/macOS) or `scripts/publish.ps1` (Windows), which enforces:
     1. Clean git working tree check
     2. `dart test`
     3. Version bump + commit + tag (`v<version>`)
     4. `dart pub publish --dry-run`
     5. Interactive confirmation before `dart pub publish`
3. **Post-Release Verification:**
   - Verify package listing and score on `pub.dev/packages/flutter_blueprint`.
   - Verify `dart pub global activate flutter_blueprint` resolves the new version.
