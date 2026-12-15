import 'dart:collection';

import 'api_config.dart';

/// Supported state-management approaches.
enum StateManagement {
  provider,
  riverpod,
  bloc,
  getx;

  String get label => name;

  static StateManagement parse(String value) {
    final normalized = value.trim().toLowerCase();
    for (final candidate in StateManagement.values) {
      if (candidate.name == normalized) {
        return candidate;
      }
    }
    throw ArgumentError('Unsupported state management option: $value');
  }
}

/// Supported routing strategies.
enum RoutingStrategy {
  /// Standard Flutter Navigator 1.0 (`onGenerateRoute` + `AppRouter`).
  navigator,

  /// Declarative `go_router` with typed route paths and auth redirect guards.
  goRouter,

  /// GetX `GetMaterialApp` + `GetPage` routing (`AppPages`).
  getx;

  String get label => switch (this) {
        RoutingStrategy.navigator => 'navigator',
        RoutingStrategy.goRouter => 'go_router',
        RoutingStrategy.getx => 'getx',
      };

  /// Parses CLI or YAML routing identifiers (`navigator`, `go_router`, `getx`).
  static RoutingStrategy parse(String value) {
    final normalized =
        value.trim().toLowerCase().replaceAll('_', '').replaceAll('-', '');
    for (final candidate in RoutingStrategy.values) {
      if (candidate.name.toLowerCase() == normalized ||
          candidate.label.replaceAll('_', '').toLowerCase() == normalized) {
        return candidate;
      }
    }
    throw ArgumentError(
      'Unsupported router: $value. Use: navigator, go_router, getx',
    );
  }
}

/// Supported GraphQL client libraries.
enum GraphqlClient {
  /// No GraphQL support — use REST/Dio only.
  none,

  /// graphql_flutter — simple Query/Mutation/Subscription widgets + hooks.
  /// Best for: straightforward GraphQL integration without codegen.
  graphqlFlutter,

  /// ferry — type-safe, schema-driven code generation.
  /// Best for: large projects that want fully-typed GraphQL operations.
  /// Requires running: dart run build_runner build
  ferry;

  String get label => switch (this) {
        GraphqlClient.none => 'none',
        GraphqlClient.graphqlFlutter => 'graphql_flutter',
        GraphqlClient.ferry => 'ferry',
      };

  static GraphqlClient parse(String value) {
    final normalized =
        value.trim().toLowerCase().replaceAll('_', '').replaceAll('-', '');
    for (final candidate in GraphqlClient.values) {
      if (candidate.name.toLowerCase() == normalized ||
          candidate.label.replaceAll('_', '').toLowerCase() == normalized) {
        return candidate;
      }
    }
    throw ArgumentError(
        'Unsupported GraphQL client: $value. Use: none, graphql_flutter, ferry');
  }
}

/// Supported platform targets.
enum TargetPlatform {
  mobile,
  web,
  desktop;

  String get label => name;

  static TargetPlatform parse(String value) {
    final normalized = value.trim().toLowerCase();

    // Direct match
    for (final candidate in TargetPlatform.values) {
      if (candidate.name == normalized) {
        return candidate;
      }
    }

    // Handle android/ios as mobile
    if (normalized == 'android' || normalized == 'ios') {
      return TargetPlatform.mobile;
    }

    // Handle windows/macos/linux as desktop
    if (normalized == 'windows' ||
        normalized == 'macos' ||
        normalized == 'linux') {
      return TargetPlatform.desktop;
    }

    throw ArgumentError(
        'Unsupported platform: $value. Use: mobile, web, desktop (or android, ios, windows, macos, linux)');
  }

  /// Parse comma-separated list of platforms (e.g., "mobile,web,desktop")
  /// Also supports "all" to include all platforms
  /// Accepts specific platforms like "android,ios,web" which map to "mobile,web"
  static List<TargetPlatform> parseMultiple(String value) {
    final normalized = value.trim().toLowerCase();

    // Handle "all" shorthand
    if (normalized == 'all') {
      return TargetPlatform.values;
    }

    // Handle comma-separated values
    final parts =
        normalized.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty);
    final platforms = <TargetPlatform>{}; // Use Set to avoid duplicates

    for (final part in parts) {
      platforms.add(parse(part));
    }

    if (platforms.isEmpty) {
      throw ArgumentError('At least one platform must be specified');
    }

    return platforms.toList();
  }
}

/// Supported CI/CD providers.
enum CIProvider {
  none,
  github,
  gitlab,
  azure;

  String get label => name;

  static CIProvider parse(String value) {
    final normalized = value.trim().toLowerCase();
    for (final candidate in CIProvider.values) {
      if (candidate.name == normalized) {
        return candidate;
      }
    }
    throw ArgumentError('Unsupported CI provider: $value');
  }
}

/// Supported analytics providers.
enum AnalyticsProvider {
  none,
  firebase,
  sentry;

  String get label => name;

  static AnalyticsProvider parse(String value) {
    final normalized = value.trim().toLowerCase();
    for (final candidate in AnalyticsProvider.values) {
      if (candidate.name == normalized) {
        return candidate;
      }
    }
    throw ArgumentError('Unsupported analytics provider: $value');
  }
}

/// AI governance scaffold level for generated repositories.
enum AIGovernanceLevel {
  minimal,
  standard,
  full;

  String get label => name;

  static AIGovernanceLevel parse(String value) {
    final normalized = value.trim().toLowerCase();
    for (final candidate in AIGovernanceLevel.values) {
      if (candidate.name == normalized) {
        return candidate;
      }
    }
    throw ArgumentError('Unsupported AI governance level: $value');
  }
}

/// CI enforcement mode for generated AI governance policy.
enum AICiMode {
  advisory,
  mixed,
  blocking;

  String get label => switch (this) {
        AICiMode.advisory => 'advisory-only',
        AICiMode.mixed => 'mixed',
        AICiMode.blocking => 'blocking',
      };

  static AICiMode parse(String value) {
    final normalized = value.trim().toLowerCase();
    if (normalized == 'advisory-only') {
      return AICiMode.advisory;
    }
    for (final candidate in AICiMode.values) {
      if (candidate.name == normalized) {
        return candidate;
      }
    }
    throw ArgumentError('Unsupported AI CI mode: $value');
  }
}

/// Configuration produced by the CLI and persisted to `blueprint.yaml`.
///
/// This class holds all project generation settings including app name,
/// target platforms, state management choice, and optional features.
class BlueprintConfig {
  /// Creates a new blueprint configuration.
  ///
  /// All parameters except [ciProvider] are required. The [platforms] list
  /// must contain at least one platform.
  const BlueprintConfig({
    required this.appName,
    required this.platforms,
    required this.stateManagement,
    required this.includeTheme,
    required this.includeLocalization,
    required this.includeEnv,
    required this.includeApi,
    required this.includeTests,
    this.ciProvider = CIProvider.none,
    this.includeHive = false,
    this.includePagination = false,
    this.includeAnalytics = false,
    this.analyticsProvider = AnalyticsProvider.none,
    this.apiConfig = ApiConfig.modern,
    this.includeWebSocket = false,
    this.includePushNotifications = false,
    this.includeMedia = false,
    this.includeMaps = false,
    this.includeSocialAuth = false,
    this.includeThemeMode = false,
    this.includeAccessibility = false,
    this.graphqlClient = GraphqlClient.none,
    this.routingStrategy = RoutingStrategy.navigator,
    this.includeFlavors = false,
    this.includeAiGovernance = false,
    this.aiGovernanceLevel = AIGovernanceLevel.full,
    this.aiCiMode = AICiMode.advisory,
    this.aiOwner = '@your-github-handle',
    this.extraPackages = const [],
  });

  /// The name of the Flutter application (must be valid Dart package name).
  final String appName;

  /// List of target platforms (mobile, web, desktop).
  final List<TargetPlatform> platforms;

  /// The state management solution to use.
  final StateManagement stateManagement;

  /// Whether to include theme scaffolding (light/dark mode).
  final bool includeTheme;

  /// Whether to include localization (i18n) setup.
  final bool includeLocalization;

  /// Whether to include environment configuration (.env support).
  final bool includeEnv;

  /// Whether to include API client with Dio and interceptors.
  final bool includeApi;

  /// Whether to include test scaffolding.
  final bool includeTests;

  /// Whether to include Hive offline caching support.
  final bool includeHive;

  /// Whether to include pagination utilities (controller, widgets, skeleton loaders).
  final bool includePagination;

  ///Whether to include analytics and crash reporting.
  final bool includeAnalytics;

  /// The analytics provider to use (Firebase, Sentry, or none).
  final AnalyticsProvider analyticsProvider;

  /// The CI/CD provider to generate configuration for.
  final CIProvider ciProvider;

  /// API configuration for customizable backend communication.
  final ApiConfig apiConfig;

  /// Whether to include WebSocket support for real-time communication.
  final bool includeWebSocket;

  /// Whether to include push notification support (FCM/APNs).
  final bool includePushNotifications;

  /// Whether to include image picker/camera support.
  final bool includeMedia;

  /// Whether to include Google Maps integration.
  final bool includeMaps;

  /// Whether to include social authentication (Google, Apple, Facebook).
  final bool includeSocialAuth;

  /// Whether to include dark/light mode detection and switching.
  final bool includeThemeMode;

  /// Whether to include accessibility (a11y) utilities and helpers.
  final bool includeAccessibility;

  /// The GraphQL client library to scaffold, or [GraphqlClient.none] for REST-only projects.
  final GraphqlClient graphqlClient;

  /// Routing library strategy for the generated application.
  final RoutingStrategy routingStrategy;

  /// Whether to scaffold multi-flavor entry points (`dev`, `staging`, `prod`),
  /// `dart-define-from-file` JSON configs, and `.vscode/launch.json`.
  final bool includeFlavors;

  /// Whether to scaffold AI governance files (.github, .cursor, docs, hooks).
  final bool includeAiGovernance;

  /// The depth of AI governance scaffolding to apply.
  final AIGovernanceLevel aiGovernanceLevel;

  /// CI enforcement mode for generated AI governance templates.
  final AICiMode aiCiMode;

  /// Owner handle used for generated CODEOWNERS entries.
  final String aiOwner;

  /// Additional pub packages (for example from a shared team config) to
  /// ensure are declared in the generated `pubspec.yaml`.
  final List<String> extraPackages;

  /// Whether the project includes any GraphQL support.
  bool get includeGraphql => graphqlClient != GraphqlClient.none;

  /// Check if multiple platforms are selected
  bool get isMultiPlatform => platforms.length > 1;

  /// Check if specific platform is included
  bool hasPlatform(TargetPlatform platform) => platforms.contains(platform);

  /// Check if all platforms are selected
  bool get isUniversal => platforms.length == TargetPlatform.values.length;

  /// Validates configuration for conflicts and dependencies.
  ///
  /// Returns a list of error messages. Empty list means valid configuration.
  List<String> validate() {
    final errors = <String>[];

    // Validate platforms
    if (platforms.isEmpty) {
      errors.add('❌ At least one platform must be selected');
    }

    return errors;
  }

  /// Creates a copy of this configuration with optionally updated values.
  ///
  /// Any parameter set to null will retain its current value.
  BlueprintConfig copyWith({
    String? appName,
    List<TargetPlatform>? platforms,
    StateManagement? stateManagement,
    bool? includeTheme,
    bool? includeLocalization,
    bool? includeEnv,
    bool? includeApi,
    bool? includeTests,
    CIProvider? ciProvider,
    bool? includeHive,
    bool? includePagination,
    bool? includeAnalytics,
    AnalyticsProvider? analyticsProvider,
    ApiConfig? apiConfig,
    bool? includeWebSocket,
    bool? includePushNotifications,
    bool? includeMedia,
    bool? includeMaps,
    bool? includeSocialAuth,
    bool? includeThemeMode,
    bool? includeAccessibility,
    GraphqlClient? graphqlClient,
    RoutingStrategy? routingStrategy,
    bool? includeFlavors,
    bool? includeAiGovernance,
    AIGovernanceLevel? aiGovernanceLevel,
    AICiMode? aiCiMode,
    String? aiOwner,
    List<String>? extraPackages,
  }) {
    return BlueprintConfig(
      appName: appName ?? this.appName,
      platforms: platforms ?? this.platforms,
      stateManagement: stateManagement ?? this.stateManagement,
      includeTheme: includeTheme ?? this.includeTheme,
      includeLocalization: includeLocalization ?? this.includeLocalization,
      includeEnv: includeEnv ?? this.includeEnv,
      includeApi: includeApi ?? this.includeApi,
      includeTests: includeTests ?? this.includeTests,
      ciProvider: ciProvider ?? this.ciProvider,
      includeHive: includeHive ?? this.includeHive,
      includePagination: includePagination ?? this.includePagination,
      includeAnalytics: includeAnalytics ?? this.includeAnalytics,
      analyticsProvider: analyticsProvider ?? this.analyticsProvider,
      apiConfig: apiConfig ?? this.apiConfig,
      includeWebSocket: includeWebSocket ?? this.includeWebSocket,
      includePushNotifications:
          includePushNotifications ?? this.includePushNotifications,
      includeMedia: includeMedia ?? this.includeMedia,
      includeMaps: includeMaps ?? this.includeMaps,
      includeSocialAuth: includeSocialAuth ?? this.includeSocialAuth,
      includeThemeMode: includeThemeMode ?? this.includeThemeMode,
      includeAccessibility: includeAccessibility ?? this.includeAccessibility,
      graphqlClient: graphqlClient ?? this.graphqlClient,
      routingStrategy: routingStrategy ?? this.routingStrategy,
      includeFlavors: includeFlavors ?? this.includeFlavors,
      includeAiGovernance: includeAiGovernance ?? this.includeAiGovernance,
      aiGovernanceLevel: aiGovernanceLevel ?? this.aiGovernanceLevel,
      aiCiMode: aiCiMode ?? this.aiCiMode,
      aiOwner: aiOwner ?? this.aiOwner,
      extraPackages: extraPackages ?? this.extraPackages,
    );
  }

  /// Converts this configuration to a map for serialization to YAML.
  Map<String, dynamic> toMap() {
    return {
      'app_name': appName,
      'platforms': platforms.map((p) => p.label).toList(),
      'state_management': stateManagement.label,
      'ci_provider': ciProvider.label,
      'analytics_provider': analyticsProvider.label,
      'features': SplayTreeMap<String, dynamic>.from({
        'theme': includeTheme,
        'localization': includeLocalization,
        'env': includeEnv,
        'api': includeApi,
        'tests': includeTests,
        'hive': includeHive,
        'pagination': includePagination,
        'analytics': includeAnalytics,
        'websocket': includeWebSocket,
        'push_notifications': includePushNotifications,
        'media': includeMedia,
        'maps': includeMaps,
        'social_auth': includeSocialAuth,
        'theme_mode': includeThemeMode,
        'accessibility': includeAccessibility,
      }),
      'api_config': apiConfig.toMap(),
      'graphql_client': graphqlClient.label,
      'routing_strategy': routingStrategy.label,
      if (includeFlavors) 'flavors': includeFlavors,
      'ai_governance': {
        'enabled': includeAiGovernance,
        'level': aiGovernanceLevel.label,
        'ci_mode': aiCiMode.label,
        'owner': aiOwner,
      },
      if (extraPackages.isNotEmpty) 'extra_packages': extraPackages,
    };
  }

  /// Creates a configuration from a map loaded from YAML.
  ///
  /// Supports both old single-platform and new multi-platform formats
  /// for backwards compatibility.
  static BlueprintConfig fromMap(Map<Object?, Object?> map) {
    final features = Map<Object?, Object?>.from(
      (map['features'] as Map?) ?? <Object?, Object?>{},
    );
    final aiGovernance = Map<Object?, Object?>.from(
      ((map['ai_governance'] ?? map['aiGovernance']) as Map?) ??
          <Object?, Object?>{},
    );

    // Handle both old single platform and new multiple platforms format
    List<TargetPlatform> platforms;
    if (map.containsKey('platforms')) {
      final platformsData = map['platforms'];
      if (platformsData is List) {
        platforms = platformsData
            .map((p) => TargetPlatform.parse(p.toString()))
            .toList();
      } else {
        platforms = [TargetPlatform.parse(platformsData.toString())];
      }
    } else if (map.containsKey('platform')) {
      // Backwards compatibility
      platforms = [
        TargetPlatform.parse((map['platform'] ?? 'mobile') as String)
      ];
    } else {
      platforms = [TargetPlatform.mobile];
    }

    return BlueprintConfig(
      appName: (map['app_name'] ?? '') as String,
      platforms: platforms,
      stateManagement: StateManagement.parse(
        (map['state_management'] ?? 'provider') as String,
      ),
      ciProvider: CIProvider.parse(
        (map['ci_provider'] ?? 'none') as String,
      ),
      analyticsProvider: AnalyticsProvider.parse(
        (map['analytics_provider'] ?? 'none') as String,
      ),
      includeTheme: _readBool(features['theme'], fallback: true),
      includeLocalization: _readBool(features['localization'], fallback: false),
      includeEnv: _readBool(features['env'], fallback: true),
      includeApi: _readBool(features['api'], fallback: true),
      includeTests: _readBool(features['tests'], fallback: true),
      includeHive: _readBool(features['hive'], fallback: false),
      includePagination: _readBool(features['pagination'], fallback: false),
      includeAnalytics: _readBool(features['analytics'], fallback: false),
      includeWebSocket: _readBool(features['websocket'], fallback: false),
      includePushNotifications:
          _readBool(features['push_notifications'], fallback: false),
      includeMedia: _readBool(features['media'], fallback: false),
      includeMaps: _readBool(features['maps'], fallback: false),
      includeSocialAuth: _readBool(features['social_auth'], fallback: false),
      includeThemeMode: _readBool(features['theme_mode'], fallback: false),
      includeAccessibility:
          _readBool(features['accessibility'], fallback: false),
      apiConfig: map.containsKey('api_config')
          ? ApiConfig.fromMap(
              Map<String, dynamic>.from(map['api_config'] as Map))
          : ApiConfig.modern,
      graphqlClient: map.containsKey('graphql_client')
          ? GraphqlClient.parse((map['graphql_client'] ?? 'none') as String)
          : GraphqlClient.none,
      routingStrategy: map.containsKey('routing_strategy')
          ? RoutingStrategy.parse(
              (map['routing_strategy'] ?? 'navigator') as String,
            )
          : (StateManagement.parse(
                      (map['state_management'] ?? 'provider') as String) ==
                  StateManagement.getx
              ? RoutingStrategy.getx
              : RoutingStrategy.navigator),
      includeFlavors: _readBool(
        map['flavors'] ?? features['flavors'],
        fallback: false,
      ),
      includeAiGovernance: _readBool(
        aiGovernance['enabled'] ?? features['ai_governance'],
        fallback: false,
      ),
      aiGovernanceLevel: (map.containsKey('ai_governance_level') ||
              map.containsKey('aiGovernanceLevel'))
          ? AIGovernanceLevel.parse((map['ai_governance_level'] ??
              map['aiGovernanceLevel'] ??
              'full') as String)
          : (aiGovernance.containsKey('level')
              ? AIGovernanceLevel.parse(
                  (aiGovernance['level'] ?? 'full').toString(),
                )
              : AIGovernanceLevel.full),
      aiCiMode: (map['ai_ci_mode'] ??
                  map['aiCiMode'] ??
                  aiGovernance['ci_mode'] ??
                  aiGovernance['ciMode'] ??
                  'advisory')
              .toString()
              .isNotEmpty
          ? AICiMode.parse((map['ai_ci_mode'] ??
                  map['aiCiMode'] ??
                  aiGovernance['ci_mode'] ??
                  aiGovernance['ciMode'] ??
                  'advisory')
              .toString())
          : AICiMode.advisory,
      aiOwner: (map['ai_owner'] ??
              map['aiOwner'] ??
              aiGovernance['owner'] ??
              '@your-github-handle')
          .toString(),
      extraPackages: (map['extra_packages'] as List<Object?>? ?? const [])
          .map((e) => e.toString())
          .where((e) => e.trim().isNotEmpty)
          .toList(),
    );
  }

  static bool _readBool(Object? value, {required bool fallback}) {
    if (value is bool) {
      return value;
    }
    if (value is String && value.isNotEmpty) {
      return value.toLowerCase() == 'true';
    }
    return fallback;
  }
}
