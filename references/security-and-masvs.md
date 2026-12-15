# Security & OWASP / MASVS Controls (Verified)

> Documents the concrete security controls implemented in `flutter_blueprint` and generated into target Flutter applications.

---

## 1. CLI & Host Filesystem Security (`lib/src/utils/`)

| Control | Implementation | Details |
| --- | --- | --- |
| Package & feature name validation | `InputValidator.validatePackageName()` | Enforces `^[a-z][a-z0-9_]*$`, max length 64, rejects Dart reserved words (`dartReservedWords`) & built-in types (`dartBuiltInTypes`), rejects trailing/consecutive underscores. |
| Path traversal prevention | `InputValidator.validateFilePath()` | Rejects empty paths, paths > 4096 chars, null bytes (`\x00`), `..` traversal after `p.normalize`, control chars (`\x00-\x1F\x7F`), Windows reserved names, and absolute paths unless `allowAbsolute: true`. |
| Target directory safety | `InputValidator.validateTargetDirectory()` | Blocks filesystem root and OS system prefixes (`/etc`, `/bin`, `/sbin`, `/usr`, `/sys`, `/proc`, Windows `windows`, `program files`, `system32`). |
| Canonical containment & size cap | `IoUtils.writeFile()` | Verifies `p.isWithin(canonicalRoot, canonicalFull)` before writing; caps file content at `IoUtils.maxFileSize` (10 MB) and batch concurrency at `IoUtils.maxConcurrency` (50). |
| Command & YAML key sanitization | `InputValidator.validateCommand()`, `validateYamlKey()` | Rejects shell metacharacters (`; | & $ \` > < ! * ? [ ] { } ( ) ~ #`), command separators, and unsafe YAML keys. |

---

## 2. Generated Flutter Networking & Client Security (`lib/src/templates/core/template_interface.dart`)

Generated via `SharedComponents.apiService(config)` and `SharedComponents.securityConfig(config)`:

1. **OWASP HTTP Headers (`ApiClient._securityHeaders`):**
   - `X-Content-Type-Options: nosniff`
   - `X-Frame-Options: DENY`
   - `X-XSS-Protection: 1; mode=block`
   - `Strict-Transport-Security: max-age=31536000; includeSubDomains`
   - `Cache-Control: no-store, no-cache, must-revalidate`
   - `Pragma: no-cache`
2. **SSRF Prevention (`_SecurityInterceptor.onRequest`):**
   - Inspects `options.uri.host`; rejects `localhost` and `127.0.0.1` when `PRODUCTION` compile-time define is `true`.
3. **Error Message Sanitization (`_SecurityInterceptor._sanitizeErrorMessage`):**
   - Redacts Windows paths (`[PATH]`), Unix paths (`[PATH]`), IPv4 addresses (`[IP]`), and 32+ character alphanumeric tokens (`[REDACTED]`).
   - Attaches `X-Request-ID` per request for audit correlation.
4. **Client-Side Rate Limiting (`_RateLimitInterceptor`):**
   - Rolling 1-minute window, max 60 requests/minute per endpoint path.
5. **Certificate Pinning (`SecurityConfig.applyCertificatePinning`):**
   - Configures Dio 5 `IOHttpClientAdapter(createHttpClient: ...)` and validates `cert.sha256` bytes formatted as uppercase hex against caller-supplied `allowedSHA256Fingerprints`.
6. **Auth Token Refresh (`_AuthInterceptor`):**
   - Callback-driven `getToken()` and `refreshToken()` with 401 retry.

---

## 3. Generated Governance & Release Hardening

- **MASVS/MASWE Traceability (`AIGovernanceScaffolder`):** Generates `docs/engineering/masvs-checklist.md` dynamically tailored to enabled features (`NETWORK`, `STORAGE`, `AUTH`, `CRYPTO`, `PLATFORM`, `PRIVACY`, `CODE`).
- **Secure Release Builds (`ProductionReadinessScaffolder`):** Generates `scripts/release/build_secure_android.{sh,ps1}` and `build_secure_ios.sh` using `--release --obfuscate --split-debug-info=...`, plus `docs/release/symbolication-workflow.md`.
- **Dependency Drift & Supply Chain:** Generates `.github/dependabot.yml` and `.github/workflows/dependency-drift.yml` when GitHub CI is selected.
