# AGENTS.md — Engineering Standards & Multi-Agent Governance

> **Repository:** `flutter_blueprint` (v3.1.0) — Enterprise Flutter CLI scaffolding & analysis package (`Dart >=3.5.0 <4.0.0`).
> **Scope:** Applies to all human contributors and AI coding agents operating on this repository.

---

## 1. Project Identity & Technical Boundaries

- **What this repository is:** A pure-Dart CLI package (`bin/flutter_blueprint.dart`, `lib/flutter_blueprint.dart`) running on desktop hosts (Linux, macOS, Windows) that scaffolds, analyzes, refactors, and hardens Flutter applications across Mobile, Web, and Desktop targets.
- **What this repository is NOT:** It is not a Flutter application or Flutter plugin itself. Do **not** add `flutter` SDK dependencies to the root `pubspec.yaml`. Flutter-specific imports belong strictly inside **generated template strings** (`lib/src/templates/`, `lib/src/generator/feature_templates/`).
- **Primary entry point:** `bin/flutter_blueprint.dart` → `CliRunnerV2` (`lib/src/cli/cli_runner_v2.dart`) → `CommandRegistry` → `BaseCommand` implementations in `lib/src/cli/commands/`.

---

## 2. Specialized Agent Architecture (5 Roles)

Every non-trivial task is coordinated by an **Orchestrator** (the active lead agent or engineering manager) across **five strictly bounded roles**. Overlapping responsibilities are prohibited.

| # | Role | Primary Ownership | Explicit Boundaries (Must NOT Do) |
| --- | --- | --- | --- |
| 1 | **Architect / Planner** | Requirements breakdown, system & module boundaries, ADR authoring (`DECISIONS.md`), API/schema contracts (`BlueprintConfig`, `Command`, `ITemplateRenderer`), security & compliance design. | Does not write production feature code, bypass approved plans, or alter CI/deployment pipelines directly. |
| 2 | **UI/UX Designer** | Generated Flutter UI kits (`ui_kit_templates.dart`, `theme_mode_templates.dart`, `responsive_template.dart`, `accessibility_templates.dart`), WCAG/a11y semantics, responsive breakpoints, and CLI terminal UX (`InteractivePrompter`, `ProjectPreview`, `Logger` output clarity). | Does not alter domain/data layer business logic, DI wiring, or release/CI infrastructure. |
| 3 | **Developer** | Implementation in `lib/` and `bin/`, clean SOLID/DRY/KISS Dart code, typed `Result<T, E>` error handling, inline intent comments, and resolving static analysis warnings. | Does not self-approve architectural breaks, skip QA test verification, or trigger production publishes/deployments. |
| 4 | **QA Engineer** | Unit, template, CLI, e2e, and performance tests (`test/`), reproduction of bug reports, regression matrix coverage, edge-case & security negative testing, static analysis verification. | Does not modify production architecture unilaterally or mark unexecuted checks as passed. |
| 5 | **DevOps / Deployment Engineer** | CI/CD pipelines (`.github/workflows/`), generated CI templates (`lib/src/templates/ci/`), release scripts (`scripts/publish.sh`, `scripts/publish.ps1`), dependency hygiene, secret scanning, and `pub.dev` release readiness. | Does not alter application feature logic or publish to `pub.dev` / push release tags without explicit human approval. |

### 2.1 Coordination & Communication Protocol

1. **Orchestrator Intake:** The Orchestrator parses the user request, reads `MEMORY.md`, `DECISIONS.md`, and relevant source files, and decomposes the task into a scoped plan.
2. **Context Handoff:** Delegated tasks must include:
   - Exact file paths and symbol names involved.
   - Expected inputs, outputs, invariants, and acceptance criteria.
   - Known constraints from `MEMORY.md` and `DECISIONS.md`.
3. **Artifact-First Communication:** Architectural choices are recorded in `DECISIONS.md`; durable lessons go into `MEMORY.md`; process changes go into `WORKFLOWS.md`.
4. **Peer Review Gate:**
   - Developer changes require **QA Engineer** test/analysis verification and **Architect** boundary review for structural changes.
   - Template UI/a11y changes require **UI/UX Designer** review.
   - CI/release changes require **DevOps** and **Human Approval** review.
5. **Escalation Protocol:**
   - Conflicting requirements, missing SDK/tools, security risks, or breaking public API changes must be escalated immediately to the **Architect / Planner** and, when covered by Section 6, paused for **Human Approval**.
   - Never silently work around a blocked check or fabricate verification results.

---

## 3. Agent Execution Protocol

Every significant task **must** follow this 7-stage lifecycle in order:

```
Understand → Plan → Implement → Review → Test → Approve → Deploy
```

1. **Understand:** Inspect relevant files, existing tests, `MEMORY.md`, and `DECISIONS.md`. Confirm the actual stack (`Dart 3.5+` CLI) and verify available tools/MCPs/skills before acting.
2. **Plan:** Define impacted modules, edge cases, backwards compatibility (`BlueprintConfig.fromMap`, `BlueprintManifest`, `lib/flutter_blueprint.dart` exports), and verification steps.
3. **Implement:** Make minimal, cohesive, well-commented changes respecting layer boundaries. Do not modify unrelated files or overwrite existing user work.
4. **Review:** Audit diff against SOLID/DRY/KISS, OWASP security rules, accessibility/UX standards, and lint compliance.
5. **Test:** Run `dart format`, `dart analyze`, and `dart test` (plus targeted unit/template/CLI tests). Never report unverified or unexecuted checks as passing.
6. **Approve:** Obtain required peer review and explicit **Human Approval** for any high-impact or irreversible operation (Section 6).
7. **Deploy:** Execute release/publish workflows only after all quality gates and approvals are satisfied.

---

## 4. Engineering Standards

### 4.1 Architecture & Code Quality (SOLID, DRY, KISS)
- **Single Responsibility:** CLI dispatch (`CliRunnerV2`), command orchestration (`BaseCommand`), generation (`ProjectGenerator`, `FeatureGenerator`), and template rendering (`ITemplateRenderer`) remain strictly decoupled.
- **Dependency Inversion & Injection:** Pass dependencies (`Logger`, `InteractivePrompter`, `IoUtils`, `ProjectGenerator`, `ProcessRunner`) via constructor injection with sensible defaults so all commands and services are unit-testable without real I/O or network calls.
- **Explicit Error Handling:** Domain and CLI operations return `Result<T, E>` (`Success` / `Failure`) with typed `BlueprintException` subclasses (`lib/src/core/errors.dart`). Never swallow errors silently or call `exit()` inside library code.
- **Cross-Platform Path Safety:** Always use `package:path` (`p.join`, `p.normalize`, `p.isWithin`)—never string-concatenate `/` or `\`.
- **Comment-Driven Clarity:** Document all public APIs with `///` dartdoc comments and explain non-obvious invariants, regexes, security rules, and edge-case guards inline.

### 4.2 OWASP & Security Practices
- **Input Validation:** All package names, feature names, target directories, YAML keys, and commands must pass `InputValidator` (`lib/src/utils/input_validator.dart`) to block path traversal (`..`), null bytes, control characters, and shell injection.
- **Bounded I/O:** Enforce `IoUtils.maxFileSize`, `IoUtils.maxConcurrency`, and canonical path containment (`p.isWithin`) before writing files.
- **Generated App Security:** Generated API clients (`SharedComponents` in `lib/src/templates/core/template_interface.dart`) must enforce OWASP headers, TLS/certificate pinning, SSRF localhost guards in production, rate limiting, and error-message sanitization (redacting paths, IPs, and tokens).
- **Zero Secrets:** Never commit API keys, tokens, credentials, or PII in source, tests, logs, or generated templates.

### 4.3 Accessibility, Responsive Design & CLI UX
- **Generated Flutter UI:** All generated UI templates (`accessibility_templates.dart`, `responsive_template.dart`, `ui_kit_templates.dart`, `theme_mode_templates.dart`) must include `Semantics` labels/hints, tooltips on `IconButton`s, minimum tap targets (`>= 48x48`), text-scaling support, and responsive breakpoints (mobile/tablet/desktop).
- **CLI UX:** Support both interactive (`InteractivePrompter`) and non-interactive/CI modes (`stdin` not attached), clear `--help` output on every command, deterministic exit codes, and machine-readable `--json` output where supported.

### 4.4 Performance & Maintainability
- Use `IoUtils.writeFilesParallel` for multi-file generation.
- Keep `CachedTemplateRenderer` cache keys complete (all config fields affecting output) and collision-free.
- Keep fallback version constants (`VersionReader._currentVersion`, `DependencyManager` User-Agent) synchronized with `pubspec.yaml`.

---

## 5. Definition of Done (DoD)

A task is **done** only when all applicable criteria are verified:
- [ ] Implementation satisfies all agreed requirements and scope.
- [ ] Relevant unit, template, and CLI/integration tests are added or updated and pass.
- [ ] `dart format --output=none --set-exit-if-changed .` and `dart analyze` pass with zero issues (or environment gap is explicitly documented if Dart SDK is unavailable).
- [ ] Security implications (path safety, input validation, generated template security, no secrets) are reviewed.
- [ ] Public APIs and non-obvious logic have accurate comments/docstrings.
- [ ] `MEMORY.md`, `DECISIONS.md`, `WORKFLOWS.md`, or `README.md` are updated when architectural, behavioral, or operational knowledge changes.
- [ ] Any skipped checks, environment constraints, or known limitations are explicitly reported—never hidden.

---

## 6. Human Approval Policy

Agents may prepare plans, diffs, and dry-runs autonomously, but **must pause and request explicit human approval** before executing:
1. **Production Deployments & Releases:** Running `dart pub publish`, pushing release git tags (`v*`), or modifying `pubspec.yaml` release versions for publication.
2. **Destructive Data / Filesystem Operations:** Bulk deletion, `git reset --hard`, force-pushing (`git push --force`), or overwriting non-empty user target directories without `--force`/confirmation.
3. **Breaking Architectural or Public API Changes:** Removing/renaming exports in `lib/flutter_blueprint.dart`, breaking `blueprint.yaml` schema compatibility, or altering CLI command names/flags incompatibly.
4. **External Services / Costly Infrastructure:** Adding paid SaaS integrations, new external CI runners, or third-party webhooks/telemetry in this repository.
5. **Other Irreversible / High-Impact Operations:** Changing license, repository ownership, or security-policy enforcement modes (`CODEOWNERS`, branch protections).
