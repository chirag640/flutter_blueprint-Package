# Quality Gates & Tooling Reference

> Exact automated quality checks configured for `flutter_blueprint`.

---

## 1. Static Analysis & Formatting

- **Analyzer Configuration:** `analysis_options.yaml` includes `package:lints/recommended.yaml` (`lints: ^3.0.0` in `pubspec.yaml`).
- **Commands:**
  - Format check: `dart format --output=none --set-exit-if-changed .`
  - Static analysis: `dart analyze`
  - Autofix preview: `dart fix --dry-run`

---

## 2. Automated Test Suites (`test/`)

- **Unit & Integration Tests:** `dart test`
  - `test/core/` — `result_and_errors_test.dart`, `service_locator_test.dart`
  - `test/cli/` — `cli_runner_v2_test.dart`, `command_registry_test.dart`, `commands/doctor_command_test.dart`, `commands/init_command_test.dart`
  - `test/generator/` — `project_generator_test.dart`
  - `test/templates/` — `template_system_test.dart`, `template_validation_test.dart`
  - `test/src/` — analyzer, config, feature generator, refactoring, and utils (`input_validator_test.dart`, `logger_test.dart`, `project_preview_test.dart`, `update_checker_test.dart`, `version_reader_test.dart`)
- **E2E & Performance:**
  - `test/e2e/` — `new_features_combinations_test.dart`, `project_permutation_matrix_test.dart`, `generate_and_analyze.dart`
  - `test/performance/parallel_io_benchmark.dart`

---

## 3. Package Health & Release Validation

- **Local Quality Gate Script:** `scripts/verify_quality_gates.sh`
  - Runs `dart pub get`, `dart format --output=none --set-exit-if-changed .`, `dart analyze`, `dart test`, and `dart pub publish --dry-run`.
- **CI/CD Workflow:** `.github/workflows/ci.yml`
  - Triggers on `push` / `pull_request` to `main` and `develop`.
  - Runs `dart pub get`, format check, `dart analyze`, `dart test` (excluding Flutter-dependent E2E scripts if separate), and `dart pub publish --dry-run`.
- **Built-in CLI Doctor:** `flutter_blueprint doctor [path] [--strict] [--verbose]`
  - Executes `dart analyze`, `dart pub outdated`, and `dart fix --dry-run` against a target project and prints an actionable remediation plan.
