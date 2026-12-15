import 'package:path/path.dart' as p;

import '../config/blueprint_config.dart';
import '../templates/accessibility_templates.dart';
import '../templates/analytics_templates.dart';
import '../templates/core/template_interface.dart';
import '../templates/graphql_templates.dart';
import '../templates/hive_templates.dart';
import '../templates/maps_templates.dart';
import '../templates/media_templates.dart';
import '../templates/pagination_templates.dart';
import '../templates/push_notification_templates.dart';
import '../templates/social_auth_templates.dart';
import '../templates/theme_mode_templates.dart';
import '../templates/websocket_templates.dart';
import 'routing_and_flavor_scaffolder.dart';

/// Composes optional feature templates and injects required `pubspec.yaml`
/// dependencies uniformly across all platform and state-management bundles.
///
/// Using a single post-render overlay guarantees:
/// 1. Every feature flag on [BlueprintConfig] (including WebSocket, Push
///    Notifications, Media, Maps, Social Auth, Theme Mode, Hive, Pagination,
///    Analytics, Accessibility, and GraphQL) produces its files across Mobile,
///    Web, Desktop, and Universal targets without duplicating switch logic.
/// 2. `pubspec.yaml` always declares all packages required by enabled features
///    and [BlueprintConfig.extraPackages] (from shared team configs) without
///    duplicating existing entries.
class FeatureOverlayBuilder {
  const FeatureOverlayBuilder._();

  /// Applies enabled feature overlays and updates `pubspec.yaml` on
  /// [baseFiles].
  ///
  /// Existing files emitted by the primary platform renderer take precedence so
  /// mobile bundles keep their custom-wired files while Web, Desktop, and
  /// Universal targets receive full feature parity.
  static List<GeneratedFile> apply(
    BlueprintConfig config,
    List<GeneratedFile> baseFiles,
  ) {
    final result = List<GeneratedFile>.from(baseFiles);
    final existingPaths = result.map((f) => _normalizePath(f.path)).toSet();

    final overlayFiles = <String, String>{};
    final extraDependencies = <String, String>{};
    final extraDevDependencies = <String, String>{};

    void addOverlay(
      Map<String, String> files, [
      Map<String, String> deps = const {},
      Map<String, String> devDeps = const {},
    ]) {
      overlayFiles.addAll(files);
      extraDependencies.addAll(deps);
      extraDevDependencies.addAll(devDeps);
    }

    // 1. Optional core features that were previously orphaned in standalone
    // template classes.
    if (config.includeWebSocket) {
      addOverlay(
        WebSocketTemplates.generate(config),
        WebSocketTemplates.getDependencies(),
      );
    }

    if (config.includePushNotifications) {
      addOverlay(
        PushNotificationTemplates.generate(config),
        PushNotificationTemplates.getDependencies(),
      );
    }

    if (config.includeMedia) {
      addOverlay(
        MediaTemplates.generate(config),
        MediaTemplates.getDependencies(),
      );
    }

    if (config.includeMaps) {
      addOverlay(
        MapsTemplates.generate(config),
        MapsTemplates.getDependencies(),
      );
    }

    if (config.includeSocialAuth) {
      addOverlay(
        SocialAuthTemplates.generate(config),
        SocialAuthTemplates.getDependencies(),
      );
    }

    if (config.includeThemeMode) {
      addOverlay(
        ThemeModeTemplates.generate(config),
        ThemeModeTemplates.getDependencies(),
      );
    }

    // 2. Platform parity overlays (fills gaps in Web, Desktop, and Universal).
    if (config.includeHive) {
      addOverlay(
        {
          'lib/core/database/hive_database.dart': generateHiveDatabase(config),
          'lib/core/database/cache_manager.dart': generateCacheManager(config),
          'lib/core/database/sync_manager.dart': generateSyncManager(config),
        },
        const {
          'hive': '^2.2.3',
          'hive_flutter': '^1.1.0',
          'path_provider': '^2.1.5',
        },
      );
    }

    if (config.includePagination) {
      addOverlay({
        'lib/core/pagination/pagination_controller.dart':
            generatePaginationController(config),
        'lib/core/pagination/paginated_list_view.dart':
            generatePaginatedListView(config),
        'lib/core/pagination/skeleton_loader.dart':
            generateSkeletonLoader(config),
      });
    }

    if (config.includeAnalytics &&
        config.analyticsProvider != AnalyticsProvider.none) {
      final analyticsFiles = <String, String>{
        'lib/core/analytics/analytics_service.dart': generateAnalyticsService(),
        'lib/core/analytics/analytics_events.dart': generateAnalyticsEvents(),
        'lib/core/widgets/error_boundary.dart': generateErrorBoundary(),
      };
      final analyticsDeps = <String, String>{
        'package_info_plus': '^8.0.0',
      };

      if (config.analyticsProvider == AnalyticsProvider.firebase) {
        analyticsFiles['lib/core/analytics/firebase_analytics_service.dart'] =
            generateFirebaseAnalyticsService();
        analyticsDeps.addAll(const {
          'firebase_core': '^3.6.0',
          'firebase_analytics': '^11.3.3',
          'firebase_crashlytics': '^4.1.3',
          'firebase_performance': '^0.10.0+8',
        });
      } else if (config.analyticsProvider == AnalyticsProvider.sentry) {
        analyticsFiles['lib/core/analytics/sentry_service.dart'] =
            generateSentryService();
        analyticsDeps['sentry_flutter'] = '^8.9.0';
      }

      addOverlay(analyticsFiles, analyticsDeps);
    }

    if (config.includeAccessibility) {
      final a11yFiles = <String, String>{
        'lib/core/accessibility/semantics_helper.dart':
            generateSemanticsHelper(),
        'lib/core/accessibility/contrast_checker.dart':
            generateContrastChecker(),
        'lib/core/accessibility/focus_manager.dart': generateFocusManager(),
        'lib/core/accessibility/accessibility_config.dart':
            generateAccessibilityConfig(),
      };
      if (config.includeTests) {
        a11yFiles['test/accessibility/a11y_test_utils.dart'] =
            generateAccessibilityTestUtils();
      }
      addOverlay(a11yFiles);
    }

    if (config.includeGraphql) {
      final gqlFiles = GraphqlTemplates.files(config);
      final gqlDeps = <String, String>{};
      final gqlDevDeps = <String, String>{};
      if (config.graphqlClient == GraphqlClient.graphqlFlutter) {
        gqlDeps['graphql_flutter'] = '^5.1.2';
      } else if (config.graphqlClient == GraphqlClient.ferry) {
        gqlDeps.addAll(const {
          'ferry': '^0.16.1+2',
          'ferry_flutter': '^0.9.1+1',
          'gql_http_link': '^1.2.0',
          'built_value': '^8.9.2',
          'built_collection': '^5.1.1',
        });
        gqlDevDeps.addAll(const {
          'build_runner': '^2.4.8',
          'ferry_generator': '0.12.0+3',
        });
      }
      addOverlay(gqlFiles, gqlDeps, gqlDevDeps);
    }

    // 3. Extra packages declared in shared team configurations.
    for (final rawPkg in config.extraPackages) {
      final parsed = _parsePackageSpec(rawPkg);
      if (parsed != null) {
        extraDependencies.putIfAbsent(parsed.key, () => parsed.value);
      }
    }

    // Append only non-empty, non-duplicate overlay files.
    for (final entry in overlayFiles.entries) {
      if (entry.value.trim().isEmpty) continue;
      final normalized = _normalizePath(entry.key);
      if (!existingPaths.contains(normalized)) {
        existingPaths.add(normalized);
        result.add(GeneratedFile(path: entry.key, content: entry.value));
      }
    }

    // 4. Declarative go_router routing & multi-flavor scaffolding.
    RoutingAndFlavorScaffolder.apply(
      config: config,
      files: result,
      existingPaths: existingPaths,
      extraDependencies: extraDependencies,
    );

    // Inject missing dependencies into pubspec.yaml if present.
    if (extraDependencies.isNotEmpty || extraDevDependencies.isNotEmpty) {
      final pubspecIndex = result.indexWhere(
        (f) => _normalizePath(f.path) == 'pubspec.yaml',
      );
      if (pubspecIndex != -1) {
        final original = result[pubspecIndex];
        final updatedContent = PubspecDependencyInjector.inject(
          original.content,
          dependencies: extraDependencies,
          devDependencies: extraDevDependencies,
        );
        result[pubspecIndex] = GeneratedFile(
          path: original.path,
          content: updatedContent,
          overwrite: original.overwrite,
        );
      }
    }

    return result;
  }

  static String _normalizePath(String filePath) {
    return p.posix.normalize(filePath.replaceAll('\\', '/'));
  }

  /// Parses `"dio"`, `"dio:^5.5.0"`, or `"dio ^5.5.0"` into name + constraint.
  static MapEntry<String, String>? _parsePackageSpec(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    if (trimmed.contains(':')) {
      final idx = trimmed.indexOf(':');
      final name = trimmed.substring(0, idx).trim();
      final constraint = trimmed.substring(idx + 1).trim();
      if (name.isEmpty) return null;
      return MapEntry(name, constraint.isEmpty ? 'any' : constraint);
    }

    final parts = trimmed.split(RegExp(r'\s+'));
    final name = parts.first.trim();
    if (name.isEmpty) return null;
    final constraint = parts.length > 1 ? parts.sublist(1).join(' ') : 'any';
    return MapEntry(name, constraint);
  }
}

/// Inserts missing `dependencies` and `dev_dependencies` into a generated
/// `pubspec.yaml` string without altering existing declarations or versions.
class PubspecDependencyInjector {
  const PubspecDependencyInjector._();

  /// Injects [dependencies] and [devDependencies] into [pubspecContent] if not
  /// already declared in their respective sections.
  static String inject(
    String pubspecContent, {
    Map<String, String> dependencies = const {},
    Map<String, String> devDependencies = const {},
  }) {
    var updated = pubspecContent;
    if (dependencies.isNotEmpty) {
      updated = _injectIntoSection(updated, 'dependencies:', dependencies);
    }
    if (devDependencies.isNotEmpty) {
      updated = _injectIntoSection(
        updated,
        'dev_dependencies:',
        devDependencies,
      );
    }
    return updated;
  }

  static String _injectIntoSection(
    String content,
    String sectionHeader,
    Map<String, String> packages,
  ) {
    final lines = content.split('\n');
    final sectionIndex = lines.indexWhere((l) => l.trim() == sectionHeader);
    if (sectionIndex == -1) return content;

    // Locate the end of this top-level YAML block so we insert cleanly before
    // the next top-level section (e.g., `dev_dependencies:` or `flutter:`).
    var insertAt = sectionIndex + 1;
    final existingNames = <String>{};

    while (insertAt < lines.length) {
      final line = lines[insertAt];
      final trimmed = line.trim();

      // A non-empty, non-comment line at column 0 marks a new top-level block.
      if (trimmed.isNotEmpty &&
          !trimmed.startsWith('#') &&
          !line.startsWith(' ') &&
          !line.startsWith('\t')) {
        break;
      }

      // Direct package keys sit at 2-space indent (`  package_name:`).
      if (line.startsWith('  ') &&
          !line.startsWith('    ') &&
          trimmed.contains(':')) {
        final pkgName = trimmed.split(':').first.trim();
        if (pkgName.isNotEmpty) {
          existingNames.add(pkgName);
        }
      }

      insertAt++;
    }

    // Backtrack over trailing blank lines so new entries stay inside the block.
    while (insertAt > sectionIndex + 1 && lines[insertAt - 1].trim().isEmpty) {
      insertAt--;
    }

    final toInsert = <String>[];
    for (final entry in packages.entries) {
      if (!existingNames.contains(entry.key)) {
        toInsert.add('  ${entry.key}: ${entry.value}');
      }
    }

    if (toInsert.isEmpty) return content;

    lines.insertAll(insertAt, toInsert);
    return lines.join('\n');
  }
}
