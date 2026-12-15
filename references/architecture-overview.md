# Architecture Overview (Verified Codebase Map)

> Verified against `pubspec.yaml` (`3.0.0`, Dart SDK `>=3.5.0 <4.0.0`), `lib/flutter_blueprint.dart`, and `bin/flutter_blueprint.dart`.

---

## 1. Repository Module Map

| Directory / File | Role | Key Symbols |
| --- | --- | --- |
| `bin/flutter_blueprint.dart` | CLI executable entry point | `main()` → `CliRunnerV2.run()` |
| `lib/flutter_blueprint.dart` | Public programmatic API barrel (excludes CLI terminal deps) | Exports core, CLI interface, template system, generator, analyzers, config, refactoring, utils |
| `lib/src/core/` | Core abstractions | `Result` (`Success`/`Failure`), `BlueprintException` hierarchy, `ServiceLocator` |
| `lib/src/cli/` | Command parser & registry | `CliRunnerV2`, `Command`, `BaseCommand`, `CommandContext`, `CommandResult`, `CommandRegistry` |
| `lib/src/cli/commands/` | Unified v2 CLI commands | `InitCommand`, `AnalyzeCommandV2`, `DoctorCommand`, `OptimizeCommandV2`, `RefactorCommand`, `ShareCommandV2`, `UpdateCommandV2`, `AddFeatureCommandV2` |
| `lib/src/config/` | Configuration & manifest models | `BlueprintConfig`, `BlueprintManifest`, `BlueprintManifestStore`, `ApiConfig`, `PerformanceConfig`, `SharedBlueprintConfig`, `ConfigRepository` |
| `lib/src/generator/` | Project & feature scaffolding | `ProjectGenerator`, `FeatureGenerator`, `AIGovernanceScaffolder`, `ProductionReadinessScaffolder` |
| `lib/src/generator/feature_templates/` | Per-layer feature generators | `DataLayerTemplate`, `DomainLayerTemplate`, `PresentationLayerTemplate` |
| `lib/src/templates/core/` | Template engine & shared code | `ITemplateRenderer`, `TemplateRegistry`, `TemplateContext`, `GeneratedFile`, `SharedComponents`, `TemplateBundleAdapter`, `CachedTemplateRenderer` |
| `lib/src/templates/` | Platform & feature templates | Mobile (`provider`, `riverpod`, `bloc`, `getx`), `web_template.dart`, `desktop_template.dart`, `universal_template.dart`, `accessibility_templates.dart`, `responsive_template.dart`, `graphql_templates.dart`, etc. |
| `lib/src/templates/ci/` | Generated app CI templates | `GitHubActionsTemplate`, `GitLabCITemplate`, `AzurePipelinesTemplate` |
| `lib/src/analyzer/` | Static & bundle analyzers | `CodeQualityAnalyzer`, `BundleSizeAnalyzer`, `PerformanceAnalyzer`, `QualityIssue` |
| `lib/src/refactoring/` | Automated project refactoring | `AutoRefactoringTool`, `RefactoringType`, `RefactoringConfig`, `RefactoringResult` |
| `lib/src/prompts/` | Terminal interactive wizard | `InteractivePrompter` (uses `interact` with stdin fallback) |
| `lib/src/utils/` | Security, I/O, logging, versioning | `InputValidator`, `IoUtils`, `Logger`, `DependencyManager`, `ProjectPreview`, `UpdateChecker`, `VersionReader` |

---

## 2. Project Generation Execution Flow (`init`)

1. `CliRunnerV2.run()` parses global flags (`--help`, `--version`) and starts a non-blocking background `UpdateChecker` check.
2. `CliRunnerV2` strips only the first command token (`init`) and parses command-specific flags (`--help` supported).
3. `CommandRegistry.dispatch('init', args, context)` invokes `InitCommand.execute()`.
4. `InitCommand` validates `appName` via `InputValidator.validatePackageName()`, runs `_runWizardMode()` if interactive without args, or `_gatherConfig()` from CLI flags / `--from-config`.
5. `ProjectGenerator.generate(config, targetPath)`:
   - Validates `config.appName` and `targetPath` (`InputValidator`).
   - Prepares directory (`IoUtils.prepareTargetDirectory`).
   - Selects renderer (`TemplateRegistry.selectFor(config)`, wrapped in `CachedTemplateRenderer`).
   - Renders `GeneratedFile` list and writes in bounded parallel batches (`IoUtils.writeFilesParallel`).
   - Generates CI config (`_generateCIConfig`), AI governance (`AIGovernanceScaffolder`), production readiness (`ProductionReadinessScaffolder`), and `blueprint.yaml` (`BlueprintManifestStore`).
   - Optionally runs `flutter create .` and `flutter pub get` (skipped when `runFlutterBootstrap: false`).

---

## 3. Generated Flutter App Layer Architecture

Generated Flutter projects follow Clean Architecture + Feature-First organization:

- `lib/core/` — `api/`, `config/`, `errors/`, `routing/` (`app_router.dart` or `app_pages.dart` for GetX), `storage/`, `theme/`, `utils/`, `widgets/`.
- `lib/features/<feature>/` —
  - `data/` (`models/`, `datasources/`, `repositories/`)
  - `domain/` (`entities/`, `repositories/`, `usecases/`)
  - `presentation/` (`pages/`, `widgets/`, and `provider/` or `bloc/` or `bindings/`)
- `blueprint.yaml` — persisted manifest read by `add feature` and `share config`.
