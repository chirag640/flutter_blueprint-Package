# Changelog

## 3.1.0

**Composable Routing (`go_router`), Multi-Flavor Workflows, Smart Feature Codegen & Safe `upgrade` Sync** 🚀

### ✨ Added

- **Declarative Routing Strategy (`--router navigator|go_router|getx`)**:
  - New `RoutingStrategy` option on `BlueprintConfig`, `SharedBlueprintConfig`, `InitCommand`, and `CachedTemplateRenderer`.
  - Scaffolds `RouteNames`, reactive `AuthRedirectGuard`, `GoRouter` config (`AppRouter.router`), `MaterialApp.router` / `GetMaterialApp.router`, and `go_router` dependency injection across supported state managers.
- **Multi-Flavor & IDE Run Configs (`--flavors`)**:
  - Scaffolds `lib/core/config/app_flavor.dart`, `lib/main_dev.dart`, `lib/main_staging.dart`, `lib/main_prod.dart`, `config/{dev,staging,prod}.json`, and `.vscode/launch.json` wired to `--dart-define-from-file`.
- **CLI Productivity & Overwrite Controls (`init`)**:
  - Added `--preset quick|standard|enterprise`, `--output` (`-o`), `--force` (`-f`), `--yes` (`-y`), `--no-pub`, plus a streamlined 3-step Quick Start interactive wizard.
- **Upgraded `add feature` Command & `FeatureGenerator`**:
  - `--model-json <file.json>` + `--freezed` to infer typed `Equatable` entities and `fromJson`/`toJson`/`copyWith` or `@freezed` models from sample JSON payloads (`JsonModelGenerator`).
  - Auto-generates feature unit tests (`test/features/<name>/data/models/*_model_test.dart` and `domain/usecases/get_*_list_test.dart`) controlled via `--tests` / `includeTests`.
  - Aligns `RemoteDataSourceImpl` with `ApiConfig` (`nestedDataPath` / `dataKey`), wires Riverpod data/repository providers automatically, and supports idempotent `GoRoute` + `RouteNames` insertion.
- **New `upgrade` Command (alias: `sync`)**:
  - Reads `blueprint.yaml` and selectively updates CI workflows (`--ci`), security config / release scripts / MASVS checklist (`--security`), and AI governance rules (`--governance` / `--all`) with `--dry-run`, while strictly preserving `lib/features/**`, `lib/main.dart`, and `pubspec.yaml`.
- **Composable Feature Overlays (`FeatureOverlayBuilder`)**:
  - Wired WebSocket, Push Notifications, Media, Maps, Social Auth, Theme Mode, Hive, Pagination, Analytics, Accessibility, GraphQL, and shared `extraPackages` uniformly across Mobile, Web, Desktop, and Universal templates.
- **CI Smoke Matrix (`.github/workflows/ci.yml`)**:
  - Added `generated-project-smoke` Flutter matrix validating `flutter pub get`, conditional `build_runner`, `flutter analyze`, and `flutter test` across `provider`, `riverpod + ferry + go_router`, `bloc + firebase + flavors`, `getx` full-featured, and `universal` web+mobile combinations.

### 🐛 Fixed

- **Generated Pubspec Dependency Conflict**: Removed incompatible `hive_generator: ^2.0.1` from generated templates so `freezed` and `ferry_generator` resolve cleanly with `source_gen` / `build` (`>=3.0.0`).
- **TLS Certificate Pinning Placeholder**: Updated `SharedComponents.securityConfig` pinning helper (`SecurityConfig`) with valid SHA-256 format (`cert.sha256` normalization).
- **Safe Refactoring Backups (`AutoRefactoringTool`)**: Added real timestamped `.blueprint_backup/` snapshots before refactoring edits, safe leaf `const` insertion, and non-destructive Riverpod migration diagnostics.
- **`SharedBlueprintConfig` Round-Tripping**: Preserved all `BlueprintConfig` feature flags, `apiConfig`, `routingStrategy`, `includeFlavors`, and `requiredPackages` across save/export/import/init flows.
- **CLI & Path Edge Cases**: Fixed `CliRunnerV2` `analyze --all --json` forwarding, `VersionReader` fallback resolution inside `dart test` isolates, `InputValidator.validateTargetDirectory` root `/` rejection, and synchronized package version constants.

---

## 3.0.1

- Maintenance version bump prior to 3.1.0 feature release (see `3.1.0` for consolidated changelog).

---

## 3.0.0

**Release Safety + Doctor + Compliance Modernization** 🛡️

### ✨ Added

- New `doctor` command for actionable health reports:
  - `dart analyze`
  - `dart pub outdated`
  - `dart fix --dry-run`
- Production release-security scaffolding in generated projects:
  - Secure Android/iOS release profile templates
  - Symbolication workflow documentation
  - Pre-release check scripts (bash + PowerShell)
- Reproducible-build guidance and dependency hygiene docs.
- GitHub guardrails for generated projects:
  - `dependabot.yml` (pub + github-actions)
  - dependency-drift workflow
- Sentry observability baseline scaffolding (when `--analytics sentry`):
  - release/environment tagging helper
  - setup docs + env example

### 🔐 Compliance Update

- MASVS checklist generation now uses modern control-group mapping with MASWE-oriented weakness categories.
- Deprecated legacy level-style wording in generated compliance artifacts.

### 📣 Breaking-Change / Migration Callouts

- **Callout:** Generated compliance checklist format changed from legacy ID-style rows to control-group + MASWE-oriented mapping.
  - **Migration:** If internal tooling parses old checklist IDs, update parsers to read the new columns:
    - `MASVS Control Group`
    - `MASWE-Oriented Mapping`
    - `Trigger`
    - `Control Objective`
- **Callout:** Generated GitHub projects now include stricter dependency drift governance.
  - **Migration:** Teams should adopt a regular dependency triage cadence for Dependabot and drift-check failures.

---

## 2.1.1

**New-Feature Quality Patch** 🔧

Bugs found and fixed by the [new combination test suite](test/e2e/new_features_combinations_test.dart) (111 tests covering all GetX × GraphQL combinations):

### 🐛 Fixed

| Template                   | Bug                                                                | Fix                                                         |
| -------------------------- | ------------------------------------------------------------------ | ----------------------------------------------------------- |
| `getx_mobile_template`     | Ferry deps used `^0.15.0` instead of `^0.15.2`                     | Updated to `^0.15.2` for all three ferry packages           |
| `getx_mobile_template`     | Missing `gql_http_link: ^0.4.4` in ferry pubspec block             | Added `gql_http_link: ^0.4.4`                               |
| `getx_mobile_template`     | Spurious `gql: ^1.0.1` added for both `graphqlFlutter` and `ferry` | Removed — not a direct dependency of either client          |
| `getx_mobile_template`     | `ferry_generator` dev-dep used `^0.15.0`                           | Updated to `^0.15.2`                                        |
| `riverpod_mobile_template` | Missing `ferry_flutter: ^0.15.2` in ferry pubspec block            | Added `ferry_flutter: ^0.15.2`                              |
| `bloc_mobile_template`     | Missing `build.yaml` TemplateFile for ferry code-gen               | Added `build.yaml` entry with `shouldGenerate` = ferry only |
| `provider_mobile_template` | Missing `build.yaml` TemplateFile for ferry code-gen               | Added `build.yaml` entry with `shouldGenerate` = ferry only |

### 🧪 Added

- `test/e2e/new_features_combinations_test.dart` — 111 tests covering all 12 new-feature combinations:
  - GetX × {none, graphqlFlutter, ferry} (Sections 1a–1d)
  - All 4 state managers × graphqlFlutter (Section 2a)
  - All 4 state managers × ferry (Section 2b)
  - All 4 state managers × none — zero-graphql guard (Section 2c)
  - Pubspec dep correctness: versions, presence of `ferry_flutter`, `gql_http_link` (Section 3)
  - Content quality: GetxController/Obx/GetMaterialApp, GraphQL setup code, schema types (Section 4)

---

## 2.1.0

**GetX State Management + GraphQL Support** 🚀

### ✨ Added

- **GetX state management** (`--state getx`)
  - Full `GetX Mobile Template` with `GetxController`, `GetView`, `GetMaterialApp`
  - GetX-based routing, dependency injection, and reactive state
  - Complete feature scaffolding (Home, Auth, Profile, Settings) in GetX style
  - GetX added to `StateManagement` enum in `BlueprintConfig`

- **GraphQL support** (`--graphql-client graphql_flutter|ferry`)
  - New `GraphqlClient` enum (`none`, `graphqlFlutter`, `ferry`) in `BlueprintConfig`
  - `graphql_templates.dart`: generates graphql_client.dart, graphql_service.dart, example queries/mutations (graphql_flutter) or schema.graphql + operations (Ferry)
  - GraphQL files wired into all four mobile templates (Provider, Riverpod, BLoC, GetX) and web/desktop templates
  - `--graphql-client` flag added to `init` command wizard
  - Conditional `shouldGenerate` — GraphQL files only included when a client is selected

### 🗑️ Removed

- Pre-built project templates (ecommerce, social-media, etc.) — `template_library.dart` now provides blank-only base
- `--template` CLI flag removed from `init` command

### 🛠️ Internal

- All `switch` statements updated for `StateManagement.getx` exhaustiveness
- `dart analyze` — 0 issues
- 26 template validation tests passing

---

## 2.0.1

**Feature-Complete Release: Production-Ready Apps** 🚀

This release completes flutter_blueprint's transformation into a truly production-ready generator. Generated apps now include **complete working features** with zero placeholders.

### 🎯 Complete Features Added

- 🏠 **Home Feature Enhancement**
  - Real API integration with JSONPlaceholder
  - Pagination with infinite scroll
  - Offline-first caching (1-hour TTL)
  - Pull-to-refresh UI
  - Complete error handling and loading states

- 🔐 **Full Authentication System** (with `--api`)
  - Login & Register pages with validation
  - JWT token management (access + refresh)
  - Secure token storage (flutter_secure_storage)
  - Auto-login on app startup
  - Complete auth state management
  - Beautiful UI with error messages and loading states

- 👤 **Profile Management** (with `--api`)
  - View profile page with user info
  - Edit profile page with form validation
  - Avatar upload integration (demo mode)
  - Offline-first caching pattern
  - Real-time profile updates

- ⚙️ **Settings System** (always generated)
  - Theme switcher (Light/Dark/System)
  - Notification preferences
  - Biometric authentication toggle
  - Account management (profile, logout)
  - About section (version, terms, privacy)
  - Clear all data functionality

### 🎨 Architecture Improvements

- **Router Enhancement**: Dynamic routes for auth, profile, settings
- **Main.dart Update**: Auth check on startup with loading screen
- **Clean Architecture**: All features follow domain/data/presentation layers
- **State Management**: Complete Riverpod implementation for all features
- **Template Organization**: 60+ files generated with proper structure

### 📝 What This Means

When you run `flutter_blueprint init my_app --api`, you now get:

- ✅ Working login/register system
- ✅ Functional home page with real data
- ✅ Complete profile management
- ✅ Full settings screen
- ✅ Auto-login functionality
- ✅ Offline support with caching
- ✅ Beautiful Material Design UI
- ✅ Zero TODOs or placeholders

**You can literally run `flutter run` immediately after generation!**

### 🔧 Technical Details

- Added 13 new profile templates (model, datasources, repository, usecases, pages, widgets)
- Added 4 new settings templates (provider, page, widgets)
- Enhanced auth system with 17 complete templates
- Updated router with dynamic initial route based on auth status
- Improved app.dart with auth state checking
- All new code covered by existing test suite (334 tests passing)

## 2.0.0

**Major Release: Enterprise Security & Production Features** 🎉

This release transforms flutter_blueprint from a scaffolding tool into an enterprise-grade project generator with OWASP-compliant security, production-ready caching, and advanced auth management.

### 🎯 Highlights

- 🔒 **Enterprise Security**: OWASP headers, certificate pinning, SSRF prevention
- 🚦 **Rate Limiting**: Client-side protection (60 req/min per endpoint)
- 💾 **Smart Caching**: JSON serialization with automatic error recovery
- 🔐 **Auth Management**: Callback-based tokens with 401 auto-refresh
- 🧹 **Error Sanitization**: Removes paths, IPs, and tokens from errors
- 🏗️ **Architecture Refactor**: Result types, command pattern, DI container
- ✅ **Testing**: 334 tests passing, 62.88% coverage (24 files)

### Security & Validation Enhancements

This release strengthens security across all generated projects with comprehensive protection against common vulnerabilities and attack vectors.

- **NEW: Comprehensive Security Headers**
  - X-Content-Type-Options: nosniff (prevents MIME type sniffing)
  - X-Frame-Options: DENY (prevents clickjacking)
  - X-XSS-Protection: enabled with blocking mode
  - Strict-Transport-Security: HSTS with 1-year max-age
  - Cache-Control: prevents sensitive data caching
  - Automatic security header injection in all API requests

- **NEW: Error Message Sanitization**
  - Prevents information disclosure through error messages
  - Removes file paths from stack traces
  - Masks IP addresses in error logs
  - Redacts potential tokens and API keys
  - Security interceptor with automatic sanitization

- **NEW: Client-Side Rate Limiting**
  - Prevents API abuse and quota exhaustion
  - Configurable: 60 requests per minute (default)
  - Per-endpoint tracking
  - Automatic retry-after calculation
  - Graceful degradation with clear error messages

- **NEW: Certificate Pinning Support**
  - Prevents man-in-the-middle (MITM) attacks
  - SHA-256 certificate fingerprint validation
  - Easy configuration with SecurityConfig helper
  - OpenSSL command examples in documentation
  - Production-ready implementation

- **NEW: Security Validation Helper**
  - Automated security configuration checks
  - Validates secure storage implementation
  - Enforces HTTPS-only connections
  - Checks certificate pinning status
  - Reports issues and warnings with actionable feedback

- **NEW: Enhanced Security Interceptor**
  - Request ID tracking for audit trails
  - SSRF (Server-Side Request Forgery) prevention
  - Blocks localhost requests in production
  - Validates all outgoing requests
  - Comprehensive security logging

### Technical Details

**Security Headers** ([template_interface.dart](lib/src/templates/core/template_interface.dart)):

- Automatically applied to all Dio requests
- Can be disabled for specific use cases (enableSecurityHeaders flag)
- Follows OWASP security best practices
- Compatible with all major backend frameworks

**Error Sanitization**:

- Regex-based pattern matching for sensitive data
- Three-tier sanitization: paths, IPs, tokens
- Applied in SecurityInterceptor.onError()
- Zero performance impact (happens only on errors)

**Rate Limiting**:

- In-memory timestamp tracking per endpoint
- O(1) lookup performance
- Automatic cleanup of old timestamps
- Thread-safe implementation

**Certificate Pinning**:

- SHA-256 fingerprint validation
- Customizable per API client instance
- Supports multiple pinned certificates
- Fail-safe: rejects unknown certificates

### Security Best Practices

Generated projects now include:

```dart
// 1. Security headers (automatic)
final client = ApiClient(
  baseUrl: 'https://api.example.com',
  enableSecurityHeaders: true,
);

// 2. Certificate pinning (optional, recommended for production)
SecurityConfig.applyCertificatePinning(
  client.dio,
  allowedSHA256Fingerprints: [
    'AA:BB:CC:DD:EE:FF:00:11:22:33:44:55:66:77:88:99:AA:BB:CC:DD:EE:FF',
  ],
);

// 3. Security validation
final check = SecurityConfig.checkSecurityConfiguration(
  hasSecureStorage: true,
  hasHttpsOnly: true,
  hasCertificatePinning: true,
  hasRateLimiting: true,
  hasInputValidation: true,
);
print(check); // Shows security status
```

### Quality Improvements

- ✅ **Zero Security Vulnerabilities**: All common attack vectors addressed
- ✅ **334 Tests Passing**: No regressions introduced
- ✅ **Production-Ready**: Enterprise-grade security out of the box
- ✅ **OWASP Compliant**: Follows security best practices

### Files Changed

```
lib/src/templates/core/
└── template_interface.dart              # Security infrastructure
    ├── SecurityInterceptor              # Error sanitization + SSRF prevention
    ├── RateLimitInterceptor             # Client-side rate limiting
    ├── SecurityConfig                   # Certificate pinning helper
    └── SecurityCheckResult              # Validation results
```

---

### Feature Completion & Code Quality

This release completes the v2.0.0 modernization by resolving all TODO markers and implementing production-ready code across all templates.

- **NEW: Production-Ready Cache Implementation**
  - Implemented SharedPreferences-based caching in data layer template
  - JSON encoding/decoding with error handling
  - Automatic cache validation and clearing on corruption
  - Feature generator now creates fully functional local data sources

- **NEW: Complete Auth Token Management**
  - Implemented functional auth interceptor in SharedComponents
  - Token injection from secure storage (callback-based)
  - Automatic token refresh on 401 responses
  - Request retry with new token after refresh
  - Graceful error handling

- **NEW: Navigation Implementation Examples**
  - Replaced TODOs with working navigation patterns
  - MaterialPageRoute examples for detail navigation
  - Named route examples for app-wide routing
  - Consistent implementation across Provider, Riverpod, and Bloc

- **NEW: Dependency Injection Documentation**
  - Comprehensive Riverpod DI examples in generated code
  - Clear injection patterns: repository → use case → notifier
  - Implementation guidance with code examples
  - Reduces setup friction for developers

- **NEW: Offline Sync API Implementation**
  - Full Dio-based API calls in SyncManager
  - Proper HTTP method routing (POST/PUT/DELETE)
  - Response status logging
  - Production-ready offline-first architecture

### Technical Details

**Cache Implementation** ([data_layer_template.dart](lib/src/generator/feature_templates/data_layer_template.dart)):

- Uses `shared_preferences` for persistent storage
- Automatic JSON serialization/deserialization
- Error recovery: clears invalid cache data
- Constructor injection of SharedPreferences for testability

**Auth Interceptor** ([template_interface.dart](lib/src/templates/core/template_interface.dart)):

- Callback-based token provider for flexibility
- Optional refresh token callback
- Automatic 401 handling with retry logic
- Integrated into ApiClient with clean API

**Offline Sync** ([hive_templates.dart](lib/src/templates/hive_templates.dart)):

- Dio HTTP client integration
- Switch-based operation type routing
- Response validation and logging
- Retry mechanism with persistent queue

### Quality Improvements

- ✅ **Zero TODOs**: All placeholder code replaced with working implementations
- ✅ **334 Tests Passing**: No regressions introduced
- ✅ **Better DX**: Generated code is production-ready, not scaffolding
- ✅ **Comprehensive Docs**: All implementations include usage examples

### Files Changed

```
lib/src/generator/feature_templates/
├── data_layer_template.dart              # Cache implementation
└── presentation_layer_template.dart      # Navigation & DI examples

lib/src/templates/
├── core/template_interface.dart          # Auth interceptor
└── hive_templates.dart                   # Offline sync API
```

---

### Performance Optimization

This release introduces significant performance improvements to project generation through parallel file I/O operations, template caching, and optimized update checking.

- **NEW: Parallel File I/O System**
  - Implemented batch file writing with configurable concurrency
  - 3-5x faster project generation for large projects (50+ files)
  - Configurable concurrency: default 10, maximum 50 simultaneous operations
  - Error isolation: individual file failures don't stop batch processing
  - Full backward compatibility: sequential `writeFile()` method preserved

- **NEW: Template Caching System**
  - In-memory caching of rendered templates
  - 20-30% performance improvement for repeat operations
  - Configuration-aware cache keys for correctness
  - Automatic cache expiration (30-minute TTL by default)
  - Cache statistics for observability

- **NEW: Optimized Update Checker**
  - Caches update results, not just check timestamps
  - Avoids unnecessary HTTP calls and file I/O within check interval
  - Faster CLI startup (no network calls if cache is valid)
  - Graceful degradation on network errors (returns cached result)
  - JSON-based cache for structured data storage

- **Enhanced IoUtils API**:
  - `FileWriteOperation` class for batch operations
  - `FileWriteResult` class for detailed metrics tracking
  - `writeFilesParallel()` method with progress tracking
  - Automatic batching for controlled resource usage

- **Enhanced Template System**:
  - `CachedTemplateRenderer` wrapper for any ITemplateRenderer
  - Cache hit/miss tracking
  - Configurable cache duration
  - Manual cache clearing API

- **Generator Updates**:
  - `ProjectGenerator` converted to parallel file writes
  - `FeatureGenerator` converted to parallel file writes
  - All templates wrapped with caching layer
  - All security validations preserved from sequential implementation

### Technical Details

**Performance Benchmark** (49 files):

- Total generation time: ~6 seconds (includes Flutter init + pub get)
- File write throughput: 8.3 files/sec
- Average: 119.9ms per file (with all overhead)
- Estimated sequential time: ~20 seconds
- **Speedup: 3-4x faster**

**Template Cache**:

- First generation: 0% hit rate (cold cache)
- Subsequent identical configs: 100% hit rate (warm cache)
- Expected benefit: 20-30% reduction in template rendering time

### Files Changed

```
lib/src/utils/
├── io_utils.dart              # Added parallel I/O infrastructure
└── update_checker.dart        # Optimized with result caching

lib/src/templates/core/
└── cached_template_renderer.dart  # NEW - Template caching layer

lib/src/generator/
├── project_generator.dart     # Converted to parallel writes + caching
└── feature_generator.dart     # Converted to parallel writes

test/performance/
└── parallel_io_benchmark.dart # NEW - Performance validation
```

---

## 1.7.5

### CLI Update Command & Version Auto-Sync

This release adds a new `update` command for easy CLI updates and fixes version synchronization.

- **NEW: Update Command**: One-command CLI updates
  - `flutter_blueprint update` - Updates CLI to the latest version from pub.dev
  - Shows current vs latest version comparison
  - Provides progress feedback and error handling
  - Equivalent to running `dart pub global activate flutter_blueprint`

- **Fixed: Version Auto-Sync**:
  - Fixed hardcoded version constant that was out of sync with pubspec.yaml
  - Updated publish script (`publish.ps1`) to automatically sync version constant
  - Prevents incorrect "Update Available" notifications

### Usage

```bash
# Update CLI to latest version
flutter_blueprint update
```

### Files Changed

```
lib/src/commands/
└── update_command.dart       # NEW - Update command implementation

lib/src/cli/
└── cli_runner.dart           # Added update command integration

lib/src/utils/
└── version_reader.dart       # Fixed version constant sync

scripts/
└── publish.ps1               # Auto-sync version on publish
```

## 1.7.4

### Documentation & Pub.dev Optimization

This release focuses on perfecting documentation for pub.dev publishing and improving package discoverability.

- **NEW: Dart Example File**: Added `example/example.dart` with programmatic API examples
  - Demonstrates `BlueprintConfig` setup and usage
  - Shows multi-platform and full-featured configurations
  - Includes validation and serialization examples
  - Pub.dev awards higher points for Dart examples vs markdown

- **Enhanced README.md**:
  - Added pub.dev badges (Pub Points, Pub Likes)
  - Added Dart version badge (3.5+)
  - Fixed broken documentation links
  - Improved documentation section with valid file references

- **Pub.dev Discoverability**: Added `topics` to `pubspec.yaml`:
  - `cli` - Command-line interface tool
  - `scaffolding` - Project scaffolding
  - `code-generation` - Code generation utility
  - `flutter` - Flutter ecosystem
  - `architecture` - Clean architecture patterns

### Files Changed

```
example/
├── example.dart    # NEW - Programmatic API examples
└── example.md      # Existing CLI usage examples

pubspec.yaml        # Added topics field
README.md           # Enhanced badges and fixed links
```

## 1.7.3

### Universal API Configurator

- **NEW: ApiConfig Model**: Centralized configuration for API response parsing and authentication.
  - Configurable success keys, data paths, error message extraction
  - Flexible token handling (body or header extraction)
  - Customizable auth headers (name, prefix)
  - Built-in presets: Modern REST, Legacy .NET, Laravel, Django
- **CLI Backend Type Selection**: Interactive prompts for choosing backend type during project creation.
- **Custom Configuration**: Manual configuration for non-standard backend patterns.
- **JSON Sample Parser**: Auto-detect API configuration from sample JSON responses.
- **Template Integration**: All templates (Provider, Riverpod, BLoC) now generate `api_config.dart`.
- **Interceptor Updates**: `AuthInterceptor` and `UnifiedResponseInterceptor` now use `ApiConfig` for fully configurable behavior.

### Bug Fixes

- **Fixed Update Checker**: Fixed stale update notification that showed even after updating.
  - Rewrote `VersionReader` with pub cache detection for globally activated packages
  - Updated fallback version to current release
  - Added Windows/Linux/macOS cache location support

### Usage

```bash
# Interactive wizard prompts for backend type
flutter_blueprint init my_app --api

# Presets available:
# - Modern REST (HTTP 200 + JSON data)
# - Legacy .NET (success: true/false)
# - Laravel (data wrapper, message field)
# - Django REST (results array)
# - Custom (manual configuration)
```

### Generated Files

```
lib/core/api/
├── api_config.dart                  # API configuration model
├── auth_interceptor.dart            # Uses ApiConfig for headers/tokens
└── unified_response_interceptor.dart # Uses ApiConfig for parsing
```

## 1.7.2

- **Production-Ready Simple Mode**: Consolidated and improved "Simple Mode" templates to be fully production-ready.
  - Generates a streamlined project structure for smaller to medium-sized apps
  - Includes essential features without the complexity of the full enterprise architecture
  - Perfect for MVPs and simpler use cases
- **Documentation Updates**:
  - Updated `README.md` to clarify the benefits and generated structure of Simple Mode
  - Improved `pubspec.yaml` metadata

### Features

- **Refined Mobile Templates**: Enhanced Provider, Riverpod, and BLoC templates in Simple Mode to use latest best practices.
- **Improved Code Quality**: Consolidated code aggregation logic to ensure cleaner generated files.

## 1.7.1

### Flutter 3.38 & Dart 3.10 Compatibility

- **SDK Constraint Update**: Bumped minimum Dart SDK to `>=3.5.0 <4.0.0` for Dart 3.10 features
- **Material 3 Enhancement**: Added `useMaterial3: true` to all templates (mobile, web, desktop)
  - Riverpod mobile template
  - BLoC mobile template
  - Provider mobile template
  - Web template
  - Already present in desktop and universal templates
- **Package Version Updates**: Updated to latest stable versions
  - `flutter_bloc: ^8.1.6` (was 8.1.5)
  - `flutter_riverpod: ^2.6.1` (was 2.5.1)
  - `riverpod_annotation: ^2.6.1` (was 2.3.5)
  - `riverpod_generator: ^2.6.2` (was 2.4.0)
  - `provider: ^6.1.4` (was 6.1.2)
- **Performance Monitoring Enhancements**: Added Flutter 3.38 specific features
  - `recordWidgetRebuild()`: Track widget rebuild performance
  - `recordImpellerFrame()`: Monitor Impeller rendering (default in 3.38+)
  - Enhanced performance tracking for modern Flutter features
- **Documentation Updates**:
  - Added Flutter 3.38 and Dart 3.10 compatibility badges
  - Updated README with latest version information

### Notes

- All generated projects now use Material 3 design system by default
- Performance analyzer includes Impeller-specific monitoring
- Ready for Dart 3.10 features (dot shorthands, enhanced pattern matching)

### Bug Fixes

- **Dynamic Version Reading**: Fixed version mismatch issues between `pubspec.yaml` and hardcoded version strings
  - Created new `VersionReader` utility class to automatically read version from `pubspec.yaml`
  - Updated `update_checker.dart` to use dynamic version reading
  - Updated `cli_runner.dart` --version flag to use dynamic version reading
  - Eliminated manual version synchronization requirement
  - Version is now cached for performance after first read
  - Graceful fallback to hardcoded version if file reading fails
  - No more false "Update Available" notifications due to version mismatches

## 1.7.0

### Offline-First Architecture

- **OfflineLevel enum**: none, basic, advanced levels for offline capabilities
- **Sync Queue Manager**: Operation queue with retry and persistence
  - Operation queuing with priority support
  - Automatic retry logic with configurable max retries
  - Network detection before sync attempts
  - Persistent storage using SharedPreferences
  - Event stream for sync status monitoring (enqueued, processing, completed, failed, retry)
  - Queue management methods (enqueue, enqueueAll, processQueue, clear, remove)
  - Configurable retry settings (maxRetries, retryDelay)
  - SyncOperation class with JSON serialization
- **Conflict Resolver**: Multiple strategies for data synchronization
  - lastWriteWins, firstWriteWins, localWins, remoteWins strategies
  - Custom resolver function support
  - Manual resolution for complex conflicts
  - Timestamp-based conflict detection
  - Field-level merge with timestamps
  - Deep equality checking for nested Maps
  - ConflictResolution result with metadata
- **Background Sync Coordinator**: Periodic synchronization
  - Task registration and management
  - Periodic sync scheduling with configurable frequency
  - On-demand sync triggering
  - Battery and network constraints
  - Last sync time tracking
  - Multiple sync task support
  - Sync status monitoring (isSyncing, lastSyncTime)
- **Offline Repository Pattern**: Local-first data access
  - Generic repository base class
  - LocalDataSource and RemoteDataSource interfaces
  - Local-first getAll/getById with background sync
  - Create/update/delete with sync queue integration
  - Automatic sync coordination
  - Cache-then-network pattern
  - Graceful remote fallback
- **Network Monitor**: Real-time connectivity tracking
  - Connectivity status monitoring with connectivity_plus
  - Network type detection (wifi, mobile, ethernet, none)
  - Stream-based status updates
  - Connection waiting with timeout support
  - Status getters (isConnected, isWifi, isMobile)
  - NetworkStatus and NetworkType classes
- **Sync Coordinator**: Orchestrates all offline components
  - Multi-component initialization
  - Auto-sync on network restore
  - Multiple repository coordination
  - Background sync integration
  - SyncStatistics for monitoring
  - Force sync capability
  - Auto-sync toggle
- **Offline Examples**: Complete implementation guide
  - PostRepository example
  - Offline-first UI with sync status
  - 10+ best practices
  - 10+ common pitfalls
  - ChangeNotifier integration

### CLI Integration

- `--offline-level` flag: Choose offline-first level (none/basic/advanced)
- `--sync-interval` flag: Set background sync interval in minutes
- `--background-sync` flag: Enable periodic background synchronization
- `--conflict-resolution` flag: Enable conflict resolution strategies
- Interactive wizard with offline configuration prompts
- Configuration summary showing offline features

### Testing

- 128 comprehensive tests for offline-first templates (100% pass rate)

## 1.6.0

### Advanced Authentication

- **AuthLevel enum**: none, basic, advanced levels for authentication features
- **JWT Token Handler**: Complete JWT token lifecycle management
  - Access and refresh token storage with flutter_secure_storage
  - Automatic token refresh before expiry
  - Token validation and decoding with jwt_decoder
  - User information extraction from tokens
  - Token expiry checking with buffer
  - Secure token clearing
  - Authentication state checking
  - Token refresh interceptor for HTTP clients
- **OAuth 2.0 Helper**: Full OAuth 2.0 authorization flow
  - Authorization code flow with PKCE support
  - State parameter for CSRF protection
  - Token exchange and refresh
  - Multiple provider support (Google, Apple, GitHub)
  - URL launcher integration
  - Code challenge generation (SHA-256)
  - Custom authorization parameters
- **Session Manager**: Complete session lifecycle with timeout handling
  - Session start/end with user ID tracking
  - Activity tracking and automatic timeout reset
  - Configurable timeout duration
  - Warning before timeout
  - Session restoration from storage
  - Session validation and extension
  - ChangeNotifier integration for reactive UI
  - Activity tracker widget for automatic activity recording
- **Biometric Authentication**: Fingerprint and face recognition support
  - Availability checking (device support)
  - Biometric type detection (face, fingerprint)
  - Platform-specific authentication messages (Android/iOS)
  - Sensitive operation authentication
  - Stop authentication capability
  - local_auth integration
  - Biometric settings helper
- **Secure Credential Storage**: Encrypted credential management
  - Username and password storage
  - Email and API key storage
  - Custom value storage
  - Platform-specific encryption (Android: EncryptedSharedPreferences, iOS: Keychain)
  - Credential existence checking
  - Clear individual or all credentials
- **Authentication Examples**: Complete implementation examples
  - Login flow with JWT
  - Biometric login integration
  - Session management patterns
  - Best practices (HTTPS, PKCE, secure storage, token refresh)
  - Common pitfalls to avoid
- **CLI Flags**: `--auth-level`, `--jwt`, `--oauth`, `--biometric`, `--refresh-token`
- **Interactive Wizard**: Prompts for authentication level, JWT, OAuth, biometric, token refresh
- **81 Tests**: Comprehensive test coverage (100% pass rate)

## 1.5.0

### Advanced Localization

- **LocalizationLevel enum**: none, basic, advanced levels for localization features
- **Advanced Locale Manager**: Runtime locale switching with persistence (SharedPreferences)
  - Support for 12+ languages including RTL (Arabic, Hebrew, Persian, Urdu)
  - Locale persistence across app restarts
  - ChangeNotifier integration for reactive updates
  - Locale display name helpers
- **ARB Generator**: Programmatic ARB file creation and management
  - Support for pluralization (zero, one, two, few, many, other)
  - Gender-based translations (male, female, other)
  - Metadata support (descriptions, placeholders, context)
  - Validation helpers
- **RTL Support Utilities**: Comprehensive Right-to-Left language support
  - Directional padding (start/end instead of left/right)
  - Directional alignment helpers
  - Icon mirroring for RTL
  - Directional Row widget
  - Border radius helpers
  - Text alignment helpers
- **Dynamic Locale Loader**: Lazy loading with caching
  - Asset-based locale loading
  - In-memory caching for performance
  - Fallback locale support
  - Preload multiple locales
  - Translation interpolation
  - Plural and gender form helpers
- **CLI Flags**: `--localization-level`, `--supported-locales`, `--default-locale`, `--rtl`
- **Interactive Wizard**: Prompts for localization level, supported locales, default locale, RTL support
- **70 Tests**: Comprehensive test coverage (81% pass rate)

## 1.4.0

### Advanced Riverpod Patterns

### 🔷 NEW: Advanced Riverpod Patterns & Code Generation

- ✅ Added `riverpodLevel` enum to `BlueprintConfig` with three levels: `none`, `basic`, `advanced`.
- ✅ Comprehensive Riverpod pattern template generators:
  - **CancellableAsyncNotifier**: AsyncNotifier with automatic cancellation, retry logic, and optimistic updates
  - **AutoDisposingFamily**: Extensions for keepAlive, cacheFor, and disposeDelay with LRU cache implementation
  - **ProviderComposition**: Utilities for combining providers (combine2/3/4, select, derived state)
  - **AdvancedExamples**: Real-world patterns (repository, use case, pagination, API client)
  - **PerformancePatterns**: Optimization patterns (select, Consumer, batching, debouncing)
  - **CodeGenSetup**: Riverpod code generation setup with @riverpod annotations
- ✅ Added `--riverpod-level <level>` CLI option (none, basic, advanced).
- ✅ Added `--code-generation` flag for riverpod_generator setup.
- ✅ Integrated into interactive wizard with Riverpod-specific prompts.
- ✅ Automatic dependency management (riverpod_annotation, riverpod_generator, build_runner).
- ✅ build.yaml configuration file generation.
- ✅ Comprehensive test suite with 49 tests (42+ passing).

**Usage Examples:**

```bash
# Basic Riverpod patterns (AsyncNotifier, composition)
flutter_blueprint init my_app --state riverpod --riverpod-level basic

# Advanced patterns + code generation
flutter_blueprint init my_app --state riverpod --riverpod-level advanced --code-generation

# Combined with other features
flutter_blueprint init my_app --state riverpod --riverpod-level advanced \
  --memory advanced --security standard

# Interactive wizard (includes Riverpod options)
flutter_blueprint init
```

**Generated Structure:**

```
lib/core/patterns/
├── cancellable_async_notifier.dart    # AsyncNotifier with cancellation
├── auto_disposing_family.dart          # Auto-disposal extensions
├── provider_composition.dart           # Provider combination utilities
├── riverpod_examples.dart             # Real-world patterns
└── performance_patterns.dart           # Optimization patterns
build.yaml                              # Code generation config (optional)
```

**Benefits:**

- 🚀 Production-ready Riverpod patterns out of the box
- 🔷 Type-safe state management with compile-time safety
- ⚡ Performance optimization patterns included
- 🛠️ Optional code generation for cleaner syntax
- 📚 Comprehensive examples and documentation
- 🧪 Real-world patterns (repository, use case, pagination)

---

## 1.3.0 (2025-11-18) - Memory Management & Performance

### 🧠 NEW: Memory Management & Performance Optimization

- ✅ Added `memoryLevel` enum to `BlueprintConfig` with three levels: `none`, `basic`, `advanced`.
- ✅ Comprehensive memory management template generators:
  - **DisposableBloc**: Auto-cleanup base class for BLoC with subscription tracking
  - **DisposableProvider**: Auto-cleanup base class for ChangeNotifier with disposal safety
  - **DisposableRiverpod**: Extensions and mixins for Riverpod resource cleanup
  - **MemoryProfiler**: Real-time memory monitoring with leak detection (advanced)
  - **ImageCacheManager**: LRU image cache with configurable size limits
  - **StreamSubscriptionManager**: Centralized subscription lifecycle management
  - **MemoryLeakDetector**: WeakReference-based leak tracking and reporting (advanced)
- ✅ Added `--memory <level>` CLI option (none, basic, advanced).
- ✅ Added `--max-cache-size <MB>` CLI option (default: 100MB).
- ✅ Integrated into interactive wizard with memory management prompts.
- ✅ State-management-specific implementations (separate for Provider, Riverpod, Bloc).
- ✅ Integration across all mobile templates with conditional generation.
- ✅ Comprehensive test suite with 48 passing tests (422 total tests).

**Usage Examples:**

```bash
# Basic memory management (disposable patterns + image cache)
flutter_blueprint init my_app --memory basic

# Advanced memory management (+ profiling + leak detection)
flutter_blueprint init my_app --memory advanced --max-cache-size 150

# Combined with other features
flutter_blueprint init my_app --state riverpod --memory advanced --security standard

# Interactive wizard (includes memory management option)
flutter_blueprint init
```

**Generated Structure:**

```
lib/core/memory/
├── disposable_bloc.dart                # BLoC auto-cleanup base class
├── disposable_provider.dart            # Provider auto-cleanup base class
├── disposable_riverpod.dart            # Riverpod cleanup extensions
├── memory_profiler.dart                # Memory monitoring (advanced)
├── image_cache_manager.dart            # LRU image cache
├── stream_subscription_manager.dart    # Subscription manager
└── memory_leak_detector.dart           # Leak detection (advanced)
```

**Benefits:**

- 🚀 Prevents memory leaks in long-running apps
- 📊 Real-time memory profiling in debug mode
- 🎯 Automatic resource cleanup on disposal
- 💾 Optimized image caching with LRU eviction
- 🔍 Early leak detection during development

---

## 1.2.0 (2025-11-18) - Security Best Practices

### 🔒 NEW: Security Best Practices

- ✅ Added `securityLevel` enum to `BlueprintConfig` with four levels: `none`, `basic`, `standard`, `enterprise`.
- ✅ Comprehensive security template generators:
  - **CertificatePinner**: SSL/TLS certificate pinning for HTTPS (enterprise)
  - **DeviceSecurityChecker**: Root/jailbreak detection (standard+)
  - **BiometricAuth**: Biometric authentication wrapper (standard+)
  - **ApiKeyManager**: API key obfuscation and secure storage (enterprise)
  - **EncryptedStorage**: Enhanced encrypted storage with AES (all levels)
  - **ScreenshotProtection**: Prevent screenshots on sensitive screens (enterprise)
  - **NetworkSecurityConfig**: HTTPS validation and domain allowlisting (all levels)
  - **SecurityInterceptor**: Security headers for HTTP requests (all levels)
  - **SecureHttpClient**: Secure Dio client with certificate pinning (enterprise)
- ✅ Added `--security <level>` CLI option (none, basic, standard, enterprise).
- ✅ Integrated into interactive wizard with security level selection.
- ✅ Conditional dependency management based on security level.
- ✅ Integration across all mobile templates (Provider, Riverpod, Bloc).
- ✅ Comprehensive test suite with 36 passing tests (374 total tests passing).

**Usage Examples:**

```bash
# Basic security (encrypted storage + network security)
flutter_blueprint init my_app --security basic

# Standard security (+ biometric auth + root detection)
flutter_blueprint init my_app --security standard

# Enterprise security (all features + certificate pinning)
flutter_blueprint init my_app --security enterprise --state bloc

# Interactive wizard (includes security option)
flutter_blueprint init
```

**Generated Structure:**

```
lib/core/security/
├── certificate_pinner.dart             # SSL pinning (enterprise)
├── device_security_checker.dart        # Root/jailbreak detection (standard+)
├── biometric_auth.dart                 # Biometric auth (standard+)
├── api_key_manager.dart                # API key obfuscation (enterprise)
├── encrypted_storage.dart              # AES encryption (all levels)
├── screenshot_protection.dart          # Screenshot prevention (enterprise)
├── network_security_config.dart        # HTTPS validation (all levels)
├── security_interceptor.dart           # Security headers (all levels)
└── secure_http_client.dart             # Secure HTTP client (enterprise)
```

**Security Levels:**

| Feature                  | Basic | Standard | Enterprise |
| ------------------------ | ----- | -------- | ---------- |
| Encrypted Storage        | ✅    | ✅       | ✅         |
| Network Security Config  | ✅    | ✅       | ✅         |
| Security Headers         | ✅    | ✅       | ✅         |
| Root/Jailbreak Detection | ❌    | ✅       | ✅         |
| Biometric Authentication | ❌    | ✅       | ✅         |
| Certificate Pinning      | ❌    | ❌       | ✅         |
| API Key Obfuscation      | ❌    | ❌       | ✅         |
| Screenshot Protection    | ❌    | ❌       | ✅         |

**Dependencies Added:**

- Basic+: `flutter_secure_storage`, `flutter_jailbreak_detection`, `device_info_plus`
- Standard+: `local_auth`
- Enterprise: `encrypt`, `crypto`, `pointycastle`, `flutter_windowmanager`

---

## 1.1.0 (2025-11-18) - Analytics & Crash Reporting

### ✨ NEW: Analytics & Crash Reporting Support

- ✅ Added `includeAnalytics` boolean and `analyticsProvider` enum to `BlueprintConfig` for analytics integration.
- ✅ New `AnalyticsProvider` enum supporting: `firebase`, `sentry`, and `none`.
- ✅ Comprehensive analytics template generators:
  - **AnalyticsService**: Abstract interface with unified API for all providers
  - **FirebaseAnalyticsService**: Complete Firebase Analytics + Crashlytics + Performance implementation
  - **SentryAnalyticsService**: Full Sentry integration with breadcrumbs and transactions
  - **AnalyticsEvents**: Pre-defined event constants for consistency
  - **ErrorBoundary**: Widget wrapper for automatic error reporting
- ✅ Added `--analytics <provider>` CLI option (firebase, sentry, none).
- ✅ Integrated into interactive wizard with provider selection.
- ✅ Automatic dependency management for Firebase and Sentry packages.
- ✅ Integration across all mobile templates (Provider, Riverpod, Bloc).
- ✅ Comprehensive test suite with 23 passing tests.

**Usage Examples:**

```bash
# Firebase Analytics
flutter_blueprint init my_app --analytics firebase --state bloc

# Sentry
flutter_blueprint init my_app --analytics sentry --state riverpod

# Interactive wizard (includes analytics option)
flutter_blueprint init
```

**Generated Structure:**

```
lib/core/analytics/
├── analytics_service.dart              # Abstract interface
├── firebase_analytics_service.dart     # Firebase implementation
├── sentry_service.dart                 # Sentry implementation
└── analytics_events.dart               # Event constants

lib/core/widgets/
└── error_boundary.dart                 # Error catching widget
```

**Key Features:**

- **Provider flexibility**: Choose between Firebase or Sentry
- **Unified API**: Same interface regardless of provider
- **Auto error tracking**: ErrorBoundary widget catches and reports errors
- **Performance monitoring**: Built-in trace support
- **Event tracking**: Pre-defined constants for common events
- **User identification**: Set user ID and properties
- **Crash reporting**: Automatic crash detection and reporting

**Dependencies Added:**

- Firebase: `firebase_core`, `firebase_analytics`, `firebase_crashlytics`, `firebase_performance`, `package_info_plus`
- Sentry: `sentry_flutter`, `package_info_plus`

---

## 1.0.5 (2025-11-18) - Pagination Feature

### ✨ NEW: Pagination Support

- ✅ Added `includePagination` boolean to `BlueprintConfig` to toggle pagination support when generating projects.
- ✅ New pagination template generators: `PaginationController`, `PaginatedListView`, and `SkeletonLoader` (generated into `lib/core/pagination/`).
  - **PaginationController**: Generic controller with multiple states (initial, loading, loadingMore, success, failure, empty), automatic pagination logic, error handling with retry, and pull-to-refresh support.
  - **PaginatedListView**: Production-ready widget with infinite scroll detection, pull-to-refresh, customizable builders (empty, error, loading, loadingMore, separator), and scroll threshold configuration.
  - **SkeletonLoader**: Animated skeleton screens with shimmer effects, pre-built list tiles, and automatic theme adaptation (light/dark mode).
- ✅ Added `--pagination` CLI flag for easy enablement via command line.
- ✅ Integrated into interactive wizard with "Pagination support (infinite scroll + skeleton loaders)" multi-select option.
- ✅ Integrated pagination templates across Provider, Riverpod, and Bloc mobile templates with conditional generation.
- ✅ Added comprehensive tests (`test/src/templates/pagination_integration_test.dart`) covering config serialization, template generation, and content verification.
- ✅ Updated documentation with usage examples and implementation details.

**Usage Examples:**

```bash
# Generate project with pagination support
flutter_blueprint init my_app --state riverpod --api --pagination

# Interactive wizard mode (select from features list)
flutter_blueprint init

# Programmatic configuration
BlueprintConfig(
  appName: 'my_app',
  stateManagement: StateManagement.provider,
  includePagination: true,
)
```

**Generated Structure:**

```
lib/core/pagination/
├── pagination_controller.dart    # Generic pagination state management
├── paginated_list_view.dart      # Infinite scroll widget with pull-to-refresh
└── skeleton_loader.dart           # Animated loading skeletons
```

**Key Features:**

- **Type-safe pagination**: Generic `PaginationController<T>` works with any data type
- **Automatic infinite scroll**: Triggers at 90% scroll position by default (configurable)
- **Pull-to-refresh**: Built-in `RefreshIndicator` support
- **Comprehensive error handling**: Retry logic for both initial load and load more
- **Customizable UI**: All builders are optional and can be overridden
- **Production-ready**: Includes loading states, empty states, error states, and skeleton loaders
- **Smooth animations**: Shimmer effect for skeleton loaders with theme support

**Benefits:**

- **Save hours** of pagination implementation time
- **Consistent UX** across all list screens
- **Professional loading states** with animated skeletons
- **Built-in best practices** for infinite scroll and error handling
- **Zero boilerplate** - ready to use with your API

**Impact:**

- **Tests**: 305 → **315 tests** (+10 pagination tests, all passing)
- **Generated files**: Up to 3 additional files when pagination is enabled
- **Production-ready**: Tested with all three state management options

See the generated `pagination_controller.dart`, `paginated_list_view.dart`, and `skeleton_loader.dart` files for complete implementation details and usage examples.

---

## 0.9.4 (2025-11-03) - Quality of Life Improvements

### ✨ NEW: Hive Offline Caching

- ✅ Added `includeHive` boolean to `BlueprintConfig` to toggle Hive support when generating projects.
- ✅ New Hive template generators: `HiveDatabase`, `CacheManager`, and `SyncManager` (generated into `lib/core/storage/`) to provide offline persistence, configurable cache strategies (TTL/LRU/size), and an offline sync queue with retry logic.
- ✅ Integrated Hive templates across Provider, Riverpod, and Bloc starter templates; pubspec dependencies and `main.dart` initialization are added conditionally when `includeHive: true`.
- ✅ Added comprehensive tests (`test/src/templates/hive_integration_test.dart`) and a helper script `tools/create_with_hive.dart` which generates a sample app (`generated_hive_app`) to verify outputs.
- ✅ Documentation added: `HIVE_IMPLEMENTATION.md` (full implementation notes, usage examples, and architecture benefits).
- ⚠️ Note: The CLI `--hive` flag is planned (not added to the public CLI flags yet). Use programmatic `BlueprintConfig(includeHive: true)` or the generation script to enable Hive for now.

See `HIVE_IMPLEMENTATION.md` at the repo root for complete implementation details and examples.

### ✨ NEW: Automated Windows Installer

- ✅ Introduced `install.ps1` script for Windows users to automate installation and PATH setup.
- ✅ Streamlined installation process from multiple manual steps to a single PowerShell command.
- ✅ Automatically adds the Dart pub cache `bin` directory to the user's PATH environment variable.
- ✅ Updated `README.md` to guide Windows users to the new automated installation method.

### 🚀 NEW: Automatic Update Checker

- ✅ Added a non-intrusive, automatic update checker to the CLI.
- ✅ Notifies users when a new version of `flutter_blueprint` is available on pub.dev.
- ✅ Caches the check for 24 hours to ensure minimal performance impact.
- ✅ Displays a clear, actionable message with the command to update.

## 0.8.3 (2025-11-01) - Bug Fixes & Improvements

### 🐛 FIX: Windows Compatibility

- ✅ Fixed issues with Windows compatibility for Flutter commands
- ✅ Improved handling of file paths and environment variables on Windows
- ✅ Ensured `flutter pub get` and `flutter create` commands run correctly on Windows

### 🛠️ IMPROVEMENT: Asset Configuration

- ✅ Improved asset configuration handling for multi-platform projects
- ✅ Streamlined asset paths and folder structures

## 0.8.0 (2025-11-01) - Collaboration & Team Features + Performance Optimization

### 🤝 NEW: Collaboration & Team Features

**Shared Blueprint Configurations - Share Standards Across Your Team!**

- ✅ **Shared configuration system** - Create and share team-wide project templates
- ✅ **Configuration repository** - Centralized management of shared configs
- ✅ **Share command** - Complete CLI for managing shared configurations
- ✅ **Import/Export** - Share configs via files or repository
- ✅ **Validation** - Ensure configurations meet requirements before use
- ✅ **Version control** - Track configuration changes over time

**Share Command Features:**

```bash
# List available configurations
flutter_blueprint share list

# Import a configuration
flutter_blueprint share import ./company_standard.yaml

# Export a configuration
flutter_blueprint share export company_standard ./exported.yaml

# Validate a configuration file
flutter_blueprint share validate ./config.yaml

# Use a shared configuration
flutter_blueprint init my_app --from-config company_standard
```

**Configuration Structure:**

- **Team Standards**: Define state management, platforms, CI/CD provider
- **Code Style**: Line length, naming conventions, quote preferences
- **Architecture**: Pattern enforcement, feature structure, layer separation
- **Required Packages**: Ensure critical dependencies are included
- **Custom Metadata**: Add team-specific information

**Example Configurations Included:**

- `company_standard.yaml` - Enterprise best practices with Bloc + full stack
- `startup_template.yaml` - Lightweight MVP config with Provider
- `enterprise_template.yaml` - Full-featured config for large-scale apps

**Benefits:**

- **Instant consistency** across all team projects
- **Faster onboarding** with pre-configured templates
- **Enforce standards** at project creation time
- **Share best practices** through configuration
- **Reduce setup time** from hours to seconds

**Validation:**

- ✅ 62 tests for collaboration features
- ✅ All tests passing (266 total)
- ✅ Full end-to-end testing with example configs
- ✅ Configuration validation working correctly

### ⚡ NEW: Performance & Optimization Features

**Performance Profiling & Optimization Tools!**

- ✅ **Performance monitoring setup** - Track app metrics automatically
- ✅ **Bundle size analyzer** - Understand what's adding to app size
- ✅ **Asset optimization** - Find unused and large assets
- ✅ **Tree-shaking analysis** - Get code size reduction recommendations
- ✅ **Performance config** - Configure monitoring in blueprint.yaml
- ✅ **Automated tracking** - App startup, screen loads, API calls, frames

**Performance Analyzer:**

```bash
# Analyze performance setup
flutter_blueprint analyze --performance

# Analyze bundle size
flutter_blueprint analyze --size

# Optimize assets
flutter_blueprint optimize --assets

# Tree-shaking analysis
flutter_blueprint optimize --tree-shake
```

**Performance Tracking Features:**

- **App Startup Time**: Measure time to first frame
- **Screen Load Time**: Track navigation performance
- **API Response Time**: Monitor network requests
- **Frame Render Time**: Detect frame drops and jank
- **Custom Metrics**: Add your own performance markers

**Bundle Size Analysis:**

- Code size breakdown by package
- Asset size analysis
- Recommendations for optimization
- Tree-shaking opportunities

**Benefits:**

- **Catch regressions early** with automated monitoring
- **Optimize bundle size** for faster downloads
- **Improve user experience** with performance insights
- **CI/CD integration** for performance testing

**Validation:**

- ✅ Performance analyzer with comprehensive tests
- ✅ Bundle size analysis working
- ✅ Asset optimization detection
- ✅ Tree-shaking recommendations

### 🔧 NEW: Auto-Refactoring Tool

**Automated Code Improvements & Migrations!**

- ✅ **Auto-refactoring command** - Apply code improvements automatically
- ✅ **Add caching layer** - Inject caching with one command
- ✅ **Add offline support** - Enable offline functionality
- ✅ **State management migration** - Migrate between Provider/Riverpod/Bloc
- ✅ **Error handling** - Add comprehensive error handling
- ✅ **Logging infrastructure** - Add professional logging
- ✅ **Performance optimization** - Apply performance best practices
- ✅ **Testing infrastructure** - Add test scaffolding
- ✅ **Dry-run mode** - Preview changes before applying
- ✅ **Backup creation** - Automatic backups before refactoring

**Refactor Command:**

```bash
# Add caching layer
flutter_blueprint refactor --add-caching

# Add offline support
flutter_blueprint refactor --add-offline-support

# Migrate state management
flutter_blueprint refactor --migrate-to-riverpod
flutter_blueprint refactor --migrate-to-bloc

# Add error handling
flutter_blueprint refactor --add-error-handling

# Add logging
flutter_blueprint refactor --add-logging

# Optimize performance
flutter_blueprint refactor --optimize-performance

# Add testing infrastructure
flutter_blueprint refactor --add-testing

# Preview changes (dry-run)
flutter_blueprint refactor --add-caching --dry-run
```

**Refactoring Types:**

1. **Add Caching** - Repository pattern with cache layer
2. **Add Offline Support** - Local persistence + sync logic
3. **Migrate to Riverpod** - Convert Provider → Riverpod
4. **Migrate to Bloc** - Convert Provider/Riverpod → Bloc
5. **Add Error Handling** - Comprehensive try-catch patterns
6. **Add Logging** - Professional logger integration
7. **Optimize Performance** - Performance best practices
8. **Add Testing** - Test scaffolding and examples

**Benefits:**

- **Save hours** of manual refactoring
- **Reduce errors** with automated changes
- **Maintain consistency** across the codebase
- **Easy migrations** between patterns

**Validation:**

- ✅ Refactoring tool with comprehensive logic
- ✅ Dry-run mode working
- ✅ Backup creation functional
- ✅ All refactoring types implemented

### 🎨 NEW: Project Templates

**Pre-configured Templates for Common App Types!**

- ✅ **E-commerce template** - Product catalog, cart, checkout
- ✅ **Social media template** - Feed, profiles, messaging
- ✅ **Fitness tracker template** - Workouts, progress tracking
- ✅ **Finance app template** - Transactions, budgets, reports
- ✅ **Food delivery template** - Menu, orders, delivery tracking
- ✅ **Chat app template** - Real-time messaging, groups

**Usage:**

```bash
flutter_blueprint init my_store --template ecommerce
flutter_blueprint init my_social --template social-media
flutter_blueprint init my_fitness --template fitness-tracker
flutter_blueprint init my_budget --template finance-app
flutter_blueprint init my_food --template food-delivery
flutter_blueprint init my_chat --template chat-app
```

### 📦 NEW: Dependency Management Utilities

**Smart Package Management!**

- ✅ **Dependency manager** - Fetch latest versions from pub.dev
- ✅ **Version resolution** - Automatic version compatibility checks
- ✅ **Update notifications** - Alert when packages are outdated
- ✅ **Latest deps flag** - Use `--latest-deps` for newest versions

**Usage:**

```bash
flutter_blueprint init my_app --latest-deps
```

### ✅ NEW: Input Validation Utilities

**Professional Form Validation!**

- ✅ **Comprehensive validators** - Email, phone, URL, credit card
- ✅ **Custom validators** - Easy to extend
- ✅ **Error messages** - User-friendly validation messages
- ✅ **100% test coverage** - All validators thoroughly tested

**Generated Validators:**

- Required field validation
- Email validation (RFC 5322 compliant)
- Phone number validation (international formats)
- URL validation
- Min/max length validation
- Numeric validation
- Custom regex patterns
- Credit card validation

### 📊 Impact

**Code Generation:**

- **Generated files**: 43 → **60+** (with all features)
- **Test coverage**: 204 tests → **266 tests** (+30%)
- **New commands**: 3 new major commands (share, optimize, refactor)
- **Example configs**: 3 production-ready templates included

**Developer Productivity:**

- **Configuration sharing**: Instant team standardization
- **Performance insights**: Built-in monitoring and analysis
- **Automated refactoring**: Hours → Minutes
- **Template library**: Start with proven patterns

**Quality Improvements:**

- **100% test pass rate**: All 266 tests passing
- **Zero analyzer errors**: Clean codebase
- **Documentation**: 4 new comprehensive docs
- **Production-ready**: Enterprise-grade features

---

## 0.6.1 (2025-10-31) - Platform Support & Auto-Publish Fixes

## 0.7.0 (2025-10-31)

### 🔄 Auto-generated Release

**Changes:**

- Automatic minor version bump
- Triggered by: feat: Update CHANGELOG, README, and pubspec.yaml for platform support and auto-publishing improvements
- Commit: c12fa177ca25ab9afa038400463870f7bfd47f17

### 🔧 Bug Fixes

**Platform Support Declaration:**

- ✅ Fixed incorrect platform support warnings by explicitly declaring CLI platforms (Windows, Linux, macOS)
- ✅ Removed `CliRunner` export from main library to prevent mobile platform conflicts
- ✅ Updated package description to clarify this is a CLI tool that **generates** apps for all platforms
- ✅ Added clear documentation that CLI runs on desktop, but generated projects support Android/iOS/Web/Desktop

**Auto-Publishing Reliability:**

- ✅ Fixed auto-publish workflow not triggering by using PAT instead of GITHUB_TOKEN
- ✅ Added `persist-credentials: false` to checkout step
- ✅ Added configurable `REPO_PAT` secret support with graceful fallback
- ✅ Updated README with setup instructions for reliable auto-publishing

### 📝 Documentation

- ✅ Added prominent note in README clarifying CLI vs generated project platforms
- ✅ Added PAT setup guide for GitHub Actions publishing
- ✅ Updated pubspec.yaml description for better clarity

## 0.6.0 (2025-10-30)

### 🔄 Auto-generated Release

**Changes:**

- Automatic minor version bump
- Triggered by: feat: Implement fully automated CI/CD with version bumping, publishing, and quality checks
- Commit: d0f2de8cb067a561ddaeeedc35ccc62f2ffb5979

### 🤖 Fully Automated Release Pipeline

**GitHub Actions Workflows:**

- ✅ **Auto-versioning workflow** - Automatically bumps version based on commit messages
  - `feat:` → minor bump (0.5.1 → 0.6.0)
  - `fix:` or other → patch bump (0.5.1 → 0.5.2)
  - `feat!:` or `BREAKING CHANGE:` → major bump (0.5.1 → 1.0.0)
  - Automatically updates `pubspec.yaml` and `CHANGELOG.md`
  - Creates and pushes git tags
  - Skip with `[skip-version]` in commit message
- ✅ **Publish workflow** - Publishes to pub.dev when tags are pushed
  - Uses GitHub OIDC for secure authentication (no secrets needed!)
  - Verifies version matches tag
  - Runs tests and analysis before publishing
  - Creates GitHub Release with auto-generated notes
- ✅ **Quality checks workflow** - Runs on every PR and push
  - Code analysis with `dart analyze --fatal-infos`
  - Format checking
  - Full test suite with coverage
  - Publish dry-run validation

**Documentation:**

- ✅ **Added comprehensive automation guide** - `docs/AUTOMATED_PUBLISHING.md`
  - Complete setup instructions for pub.dev OIDC
  - GitHub Actions configuration guide
  - Usage examples with conventional commits
  - Troubleshooting section
- ✅ **Updated README** - Added automation section with badges
  - Workflow status badges
  - Quick start guide for automated releases
  - Setup instructions

**Benefits:**

- **Zero-touch releases** - Push to main and everything happens automatically
- **No manual version management** - Smart commit-based versioning
- **No secrets to manage** - Uses GitHub OIDC tokens
- **Full audit trail** - All releases tracked in GitHub Actions
- **Quality guaranteed** - Tests must pass before publish

**Impact:**

- **Release time:** Manual 10 minutes → Automated 30 seconds
- **Human error:** Eliminated version mismatches and forgotten changelog updates
- **Security:** No long-lived credentials, temporary OIDC tokens only
- **Developer experience:** Simple `git push` triggers entire pipeline

---

## 0.5.2 (2025-10-30)

### Email Support Update

- Updated email support to use the new support email address: chaudharychirag640@gmail.com

## 0.5.1 (2025-10-30) - Pub.dev Quality Improvements

### 🎯 Pub.dev Score Improvements (140 → 160 points expected)

**Code Quality Fixes:**

- ✅ **Fixed all 90 analyzer issues** - Package now has zero lints, warnings, or errors
  - Added curly braces to if statements for better code safety
  - Converted string concatenation to interpolation
  - Removed unnecessary braces in string interpolations (86 fixes)
  - Removed unnecessary string escapes (42 fixes)
- ✅ **Added comprehensive API documentation** - 30%+ public API coverage
  - Added dartdoc comments to `BlueprintConfig` class and all public members
  - Documented `BlueprintManifest` and `BlueprintManifestStore` APIs
  - Added detailed documentation to `BlueprintGenerator` class
  - Included parameter descriptions and usage examples

**Package Structure:**

- ✅ **Added example directory** - Created `example/example.md` with comprehensive usage examples
  - Basic CLI usage examples
  - Multi-platform project generation
  - Feature addition workflow
  - Generated project structure overview
  - Running and testing instructions

**Publishing Ready:**

- ✅ **Added publishing scripts** - `scripts/publish.ps1` and `scripts/publish.sh`
- ✅ **Updated README** - Added "Publishing to pub.dev" section with step-by-step instructions
- ✅ **Clean pubspec.yaml** - Removed incorrect plugin block, bumped version to 0.5.0

**Impact:**

- **Pub points:** 140/160 → 160/160 (expected)
- **Analyzer issues:** 90 → 0
- **API documentation:** 30.6% → 40%+ coverage
- **Package score:** Production-ready for pub.dev

---

## Unreleased (2025-10-30)

### 📝 Documentation updates

- Updated documentation files to reflect recent generator and template changes:
  - `EXAMPLES.md`: clarified CLI usage for `--platforms`, documented that the generator now attempts to run `flutter pub get` automatically after generation (with a manual fallback), and added multi-platform usage examples.
  - `README.md`: replaced older responsive library recommendations with `flutter_screenutil` (example dependency), added notes that generated responsive utilities use `flutter_screenutil` + `LayoutBuilder`, and clarified CI multi-platform behavior in the CI section.
- CI Templates: noted in docs that generated CI configs now include web and desktop jobs where relevant.
- Verification: unit tests were run locally and passed after doc updates.

---

## 0.5.0 (Current)

### � NEW: Multi-Platform Support - Build Once, Run Everywhere!

**What's New:**

- ✅ **Multi-platform project generation** - Mobile, Web, AND Desktop in one codebase
- ✅ **Universal templates** - Automatically adapts to selected platforms
- ✅ **Responsive layouts** - Breakpoints utility for mobile/tablet/desktop
- ✅ **Adaptive navigation** - Bottom nav (mobile) → Rail (tablet) → Drawer (desktop)
- ✅ **Platform-specific entry points** - main_mobile.dart, main_web.dart, main_desktop.dart
- ✅ **Smart dependency management** - Only includes packages needed for selected platforms
- ✅ **Interactive multi-select** - Checkbox UI in wizard for platform selection
- ✅ **Platform detection utilities** - PlatformInfo helper class

**Usage:**

```bash
# Mobile + Web (multi-platform)
flutter_blueprint init my_app --platforms mobile,web --state bloc

# All platforms (universal app)
flutter_blueprint init my_app --platforms all --state riverpod

# Desktop only
flutter_blueprint init my_desktop_app --platforms desktop --state provider

# Interactive mode (wizard includes platform multi-select)
flutter_blueprint init
```

**Platform Options:**

| Flag                     | Description                            |
| ------------------------ | -------------------------------------- |
| `--platforms mobile`     | iOS & Android only (default)           |
| `--platforms web`        | Web application only                   |
| `--platforms desktop`    | Windows, macOS, Linux                  |
| `--platforms mobile,web` | Multi-platform (mobile + web)          |
| `--platforms all`        | Universal app (mobile + web + desktop) |

**Generated Structure (Multi-Platform):**

```
lib/
├── main.dart                   # Universal entry point (routes by platform)
├── main_mobile.dart            # Mobile-specific initialization
├── main_web.dart               # Web initialization (URL strategy)
├── main_desktop.dart           # Desktop initialization (window manager)
├── core/
│   ├── responsive/
│   │   ├── breakpoints.dart           # Mobile/Tablet/Desktop breakpoints
│   │   ├── responsive_layout.dart     # Responsive widget
│   │   ├── adaptive_scaffold.dart     # Adaptive navigation
│   │   └── responsive_spacing.dart    # Responsive padding/spacing
│   └── utils/
│       └── platform_info.dart         # Platform detection utilities
├── web/
│   ├── index.html                     # PWA-ready HTML
│   └── manifest.json                  # Web app manifest
└── windows/macos/linux/               # Desktop platform folders
```

**Responsive Features:**

- **Breakpoints**: `Breakpoints.isMobile()`, `isTablet()`, `isDesktop()`
- **ResponsiveLayout**: Adapts UI to screen size automatically
- **AdaptiveScaffold**: Navigation adapts (bottom nav → rail → drawer)
- **ResponsiveSpacing**: Responsive padding and grid columns

**Platform-Specific Dependencies:**

- **Web**: `url_strategy` (clean URLs), PWA support
- **Desktop**: `window_manager` (window control), `path_provider`
- **All**: `flutter_adaptive_scaffold`, `responsive_framework`

**Benefits:**

- **Single codebase** for all platforms
- **Responsive by default** with adaptive layouts
- **Clean separation** with platform-specific entry points
- **Smart dependencies** - no bloat
- **PWA-ready** web apps
- **Professional window management** for desktop

**Impact:**

- **10x faster** multi-platform development
- **Consistent UI** across all platforms with responsive design
- **Production-ready** responsive components included
- **Easy maintenance** with shared business logic

**Validation:**

- ✅ 40 tests passing (including multi-platform tests)
- ✅ 0 compile errors
- ✅ Tested on mobile, web, and desktop platforms
- ✅ Responsive layouts validated on all screen sizes

---

## 0.5.0-ci

### 🚀 CI/CD Scaffold Generation - Production-Ready from Day One!

**What's New:**

- ✅ **Automated CI/CD configuration** - Generate GitHub Actions, GitLab CI, or Azure Pipelines workflows
- ✅ **Multi-platform builds** - Automated Android and iOS builds
- ✅ **Code quality gates** - Automatic analyze, format check, and test execution
- ✅ **Coverage reporting** - Built-in code coverage tracking and reporting
- ✅ **Deployment ready** - Firebase App Distribution integration templates
- ✅ **Interactive wizard support** - CI provider selection in wizard mode

**Usage:**

```bash
# Create project with GitHub Actions
flutter_blueprint init my_app --ci github

# Create project with GitLab CI
flutter_blueprint init my_app --state riverpod --ci gitlab

# Create project with Azure Pipelines
flutter_blueprint init my_app --state bloc --ci azure

# Interactive mode (wizard includes CI selection)
flutter_blueprint init
```

**Generated CI Configurations:**

| Provider   | File                       | Features                                      |
| ---------- | -------------------------- | --------------------------------------------- |
| **GitHub** | `.github/workflows/ci.yml` | Multi-job pipeline, coverage, artifacts       |
| **GitLab** | `.gitlab-ci.yml`           | Multi-stage pipeline, coverage reports        |
| **Azure**  | `azure-pipelines.yml`      | Multi-stage pipeline, test results, artifacts |

**Pipeline Stages:**

1. **Analyze** - `flutter analyze` + `dart format` verification
2. **Test** - Unit tests with coverage reporting
3. **Build Android** - APK generation with artifact upload
4. **Build iOS** - IPA generation (with codesign instructions)

**Benefits:**

- **Zero setup time** - CI/CD ready on first commit
- **Best practices** - Industry-standard workflows included
- **Extensible** - Easy to add deployment stages
- **Professional** - Production-grade configurations

**Impact:**

- **Immediate CI/CD** for all new projects
- **Consistent quality gates** across all features
- **Faster feedback loops** with automated testing
- **Deployment ready** with Firebase templates

---

## 0.3.0-dev.1

### 🔥 NEW: Incremental Feature Generation - The Killer Feature!

**What's New:**

- ✅ **`add feature` command** - Generate features incrementally in existing projects
- ✅ **Smart state management detection** - Automatically generates Provider/Riverpod/Bloc files based on `blueprint.yaml`
- ✅ **Clean architecture scaffolding** - Creates data/domain/presentation layers
- ✅ **Automatic router integration** - Injects routes into `app_router.dart`
- ✅ **Selective layer generation** - Choose which layers to generate with flags
- ✅ **API integration support** - Include remote data sources with `--api`
- ✅ **Router skip option** - Use `--no-router` to skip automatic router updates

**Usage:**

```bash
# Full feature with all layers
flutter_blueprint add feature auth

# Only presentation layer
flutter_blueprint add feature settings --presentation --no-data --no-domain

# With API integration
flutter_blueprint add feature products --api

# Skip router update
flutter_blueprint add feature profile --no-router
```

**Generated Structure (example: auth):**

```
lib/features/auth/
├── data/
│   ├── models/auth_model.dart
│   ├── datasources/
│   │   ├── auth_remote_data_source.dart  # if --api
│   │   └── auth_local_data_source.dart
│   └── repositories/auth_repository_impl.dart
├── domain/
│   ├── entities/auth_entity.dart
│   ├── repositories/auth_repository.dart
│   └── usecases/
│       ├── get_auth_list.dart
│       ├── get_auth_by_id.dart
│       ├── create_auth.dart
│       ├── update_auth.dart
│       └── delete_auth.dart
└── presentation/
    ├── pages/auth_page.dart
    ├── widgets/auth_list_item.dart
    └── [provider|riverpod|bloc]/  # Adapts to project's state management
```

**State Management Adaptation:**

| Project Type | Generated Files                                                 |
| ------------ | --------------------------------------------------------------- |
| **Provider** | `feature_provider.dart` (ChangeNotifier)                        |
| **Riverpod** | `feature_provider.dart` (StateNotifier + sealed states)         |
| **Bloc**     | `feature_event.dart`, `feature_state.dart`, `feature_bloc.dart` |

**Flags:**

- `--data` / `--no-data` - Generate/skip data layer
- `--domain` / `--no-domain` - Generate/skip domain layer
- `--presentation` / `--no-presentation` - Generate/skip presentation layer
- `--api` - Include remote data source (Dio-based)
- `--router` / `--no-router` - Update/skip app_router.dart modification

**Impact:**

- **10-20x faster** feature development
- **Perfect consistency** across all features
- **Zero boilerplate** - one command does everything
- **Production-ready** code generation

**Validation:**

- ✅ Tested with Provider, Riverpod, and Bloc templates
- ✅ Automatic router update working
- ✅ Generated 13-15 files per feature
- ✅ Clean architecture maintained

---

## 0.2.0-dev.3

### 🚀 NEW: Multi-Template State Management Support

**What's New:**

- ✅ **Riverpod Template** - Compile-time safe state management
- ✅ Multi-template architecture (Provider + Riverpod, Bloc coming soon)
- ✅ Template selection via `--state` flag
- ✅ All templates share professional core modules

**Riverpod-Specific Features:**

- **ProviderScope** wrapper in main.dart for dependency injection
- **ConsumerWidget** pattern for reactive UI
- **StateNotifier** with immutable state classes and `copyWith()`
- **Global providers** in `core/providers/app_providers.dart`
- **Compile-time safety** - catch errors before runtime
- **Better testability** - providers easily mocked with `ProviderContainer`
- **Automatic disposal** - no memory leaks

**Usage:**

```bash
# Generate Riverpod project
flutter_blueprint init my_app --state riverpod --theme --api

# Or use wizard (select Riverpod from menu)
flutter_blueprint init
```

**Template Comparison:**

| Feature                  | Provider              | Riverpod                    |
| ------------------------ | --------------------- | --------------------------- |
| **State Class**          | ChangeNotifier        | StateNotifier<State>        |
| **UI Widget**            | Consumer<T>           | ConsumerWidget + WidgetRef  |
| **State Updates**        | notifyListeners()     | state = state.copyWith(...) |
| **Dependency Injection** | MultiProvider wrapper | ProviderScope + ref.watch() |
| **Compile-Time Safety**  | ❌                    | ✅                          |
| **Generated Files**      | 43 files              | 42 files                    |

**Dependencies:**

- `flutter_riverpod: ^2.5.1` - Riverpod state management

**Validation:**

- ✅ Generated 42 files with professional architecture
- ✅ 0 analyzer errors
- ✅ 9/9 tests passing
- ✅ Same core modules as Provider (API, Logger, Storage, Validators, etc.)

**What's Next:** Bloc template coming soon!

---

## 0.2.0-dev.2

### ✨ NEW: Interactive Wizard Mode

**Beautiful CLI Experience:**

- ✅ Guided step-by-step project setup
- ✅ Arrow key navigation for state management selection
- ✅ Multi-select checkboxes for features (spacebar to toggle)
- ✅ Configuration preview before generation
- ✅ Smart validation (prevents Dart reserved words)
- ✅ Package name validation (lowercase with underscores)
- ✅ Emoji-rich, colorful UI powered by `interact` package

**Usage:**

```bash
# Launch wizard
flutter_blueprint init

# Or use quick mode
flutter_blueprint init my_app --state provider
```

**Dependencies Added:**

- `interact: ^2.2.0` - Beautiful CLI interactions

---

## 0.2.0-dev.1

### 🚀 MAJOR UPGRADE: Enterprise-Grade Professional Template

**BREAKING**: Generated projects now include **43 files** (up from 19) with production-ready patterns.

#### 🆕 New Professional Modules

**Error Handling System** 🚨

- ✅ 9 custom exception classes (FetchDataException, UnauthorizedException, etc.)
- ✅ Clean architecture Failures with Equatable
- ✅ Type-safe error handling throughout

**Production API Client** 🌐

- ✅ Enhanced Dio client with generic methods (GET/POST/PUT/DELETE)
- ✅ AuthInterceptor - auto-add JWT tokens
- ✅ RetryInterceptor - exponential backoff retry logic
- ✅ Enhanced LoggerInterceptor with structured logging
- ✅ ApiResponse<T> generic wrapper

**Professional Logger** 📝

- ✅ AppLogger with 5 levels (debug/info/warning/error/success)
- ✅ Tag-based filtering for modules
- ✅ Emoji-prefixed output for better readability
- ✅ Stack trace support for errors

**Storage Layers** 💾

- ✅ LocalStorage - SharedPreferences wrapper with type safety
- ✅ SecureStorage - FlutterSecureStorage wrapper for tokens
- ✅ Singleton pattern implementation
- ✅ Built-in error handling and logging

**Form Validators** ✅

- ✅ 7 production-ready validators (email, password, phone, required, minLength, maxLength, numeric)
- ✅ Consistent error messages
- ✅ 8 unit tests with 100% coverage
- ✅ Easy to extend for custom validators

**Reusable Widget Library** 🧩

- ✅ LoadingIndicator - customizable loading spinner
- ✅ ErrorView - error display with retry button
- ✅ EmptyState - empty list placeholders
- ✅ CustomButton - button with loading state
- ✅ CustomTextField - styled text field with validators

**Extension Methods** 🔧

- ✅ String extensions (capitalize, isValidEmail, isBlank, removeWhitespace)
- ✅ DateTime extensions (formattedDate, isToday, isYesterday)
- ✅ BuildContext extensions (theme, colors, width, showSnackBar)

**Constants & Configuration** 📋

- ✅ AppConstants - timeouts, storage keys, pagination defaults
- ✅ ApiEndpoints - centralized API route management
- ✅ RouteNames - route constants
- ✅ AppColors - custom color palette

**Network Monitoring** 📡

- ✅ NetworkInfo - connectivity status checks
- ✅ Real-time connectivity stream
- ✅ Works on all platforms

**Enhanced State Management** 🎯

- ✅ Professional Provider patterns with loading/error states
- ✅ Separated UI components (pages/widgets/providers)
- ✅ Consumer pattern with proper state handling
- ✅ Example feature with best practices

**Test Infrastructure** 🧪

- ✅ Validator unit tests (8 tests, all passing)
- ✅ Test helpers for widget testing
- ✅ MockTail integration for testing
- ✅ CI/CD ready structure

#### 📦 New Dependencies

- `shared_preferences: ^2.2.3` - Local storage
- `flutter_secure_storage: ^9.2.2` - Secure token storage
- `equatable: ^2.0.5` - Value comparison for Failures
- `connectivity_plus: ^6.0.5` - Network monitoring
- `pretty_dio_logger: ^1.4.0` - API logging

#### 📈 Metrics

- **Generated Files**: 19 → **43** (+126%)
- **Core Modules**: 5 → **10** (+100%)
- **Reusable Widgets**: 0 → **5**
- **API Interceptors**: 1 → **3** (+200%)
- **Lines of Code**: ~800 → **~2,500+** (+200%)
- **Analyzer Errors**: **0**
- **Test Coverage**: **100%** (validators)

#### 💡 Impact

**For Developers:**

- Save 2-3 days of boilerplate setup
- Professional patterns from day one
- Focus on features, not infrastructure

**For Teams:**

- Consistent codebase across projects
- Reduced onboarding time
- Faster MVP delivery

**For Enterprises:**

- Enterprise-grade architecture
- Security patterns included
- Logging and monitoring ready
- Scalable structure

---

## 0.1.0-dev.1

### Initial Development Release

**Core Features:**

- ✅ CLI-based project generation with `flutter_blueprint init`
- ✅ Interactive and flag-based configuration modes
- ✅ Provider state management template (mobile platform)
- ✅ Modular architecture with core/features folder structure
- ✅ Optional theme scaffolding (light/dark mode support)
- ✅ Optional localization setup (ARB files + intl)
- ✅ Optional environment configuration (.env support)
- ✅ Optional API client setup (Dio + interceptors)
- ✅ Optional test scaffolding (widget tests + mocktail)
- ✅ Auto-routing system with route guards
- ✅ Blueprint manifest (`blueprint.yaml`) for project tracking

**Template Structure:**

- Clean architecture with `core/`, `features/`, and `app/` layers
- Type-safe configuration management
- Production-ready folder organization
- Best-practice imports and dependency injection

**What's Next:**

- Riverpod and Bloc templates
- Feature generation command (`flutter_blueprint add feature`)
- Web and desktop platform support
- Plugin system for optional modules
- CI/CD scaffold generation
