import 'package:path/path.dart' as p;

import '../config/blueprint_config.dart';
import '../templates/core/template_interface.dart';

/// Applies declarative `go_router` routing and multi-flavor (`dev`, `staging`,
/// `prod`) IDE/entry-point scaffolding over the base rendered file list.
class RoutingAndFlavorScaffolder {
  const RoutingAndFlavorScaffolder._();

  /// Version constraint injected into `pubspec.yaml` when
  /// [RoutingStrategy.goRouter] is active.
  static const String goRouterConstraint = '^14.6.2';

  /// Applies routing and flavor overlays in-place on [files] and records
  /// any additional package dependencies in [extraDependencies].
  static void apply({
    required BlueprintConfig config,
    required List<GeneratedFile> files,
    required Set<String> existingPaths,
    required Map<String, String> extraDependencies,
  }) {
    if (config.routingStrategy == RoutingStrategy.goRouter) {
      extraDependencies['go_router'] = goRouterConstraint;
      _applyGoRouter(config, files, existingPaths);
    }

    if (config.includeFlavors) {
      _applyFlavors(config, files, existingPaths);
    }
  }

  static void _applyGoRouter(
    BlueprintConfig config,
    List<GeneratedFile> files,
    Set<String> existingPaths,
  ) {
    final hasHome = existingPaths.contains(
      'lib/features/home/presentation/pages/home_page.dart',
    );
    final hasSettings = existingPaths.contains(
      'lib/features/settings/presentation/pages/settings_page.dart',
    );
    final hasAuthPages = config.includeApi &&
        existingPaths.contains(
          'lib/features/auth/presentation/pages/login_page.dart',
        );
    final hasRegisterPage = config.includeApi &&
        existingPaths.contains(
          'lib/features/auth/presentation/pages/register_page.dart',
        );
    final hasProfilePages = config.includeApi &&
        existingPaths.contains(
          'lib/features/profile/presentation/pages/profile_page.dart',
        );
    final hasEditProfilePage = config.includeApi &&
        existingPaths.contains(
          'lib/features/profile/presentation/pages/edit_profile_page.dart',
        );

    _upsertFile(
      files,
      existingPaths,
      'lib/core/routing/route_names.dart',
      _buildRouteNames(
        includeAuth: hasAuthPages,
        includeSettings: hasSettings,
        includeProfile: hasProfilePages,
      ),
    );

    _upsertFile(
      files,
      existingPaths,
      'lib/core/routing/route_guard.dart',
      _buildRouteGuard(includeAuth: hasAuthPages),
    );

    _upsertFile(
      files,
      existingPaths,
      'lib/core/routing/app_router.dart',
      _buildAppRouter(
        hasHome: hasHome,
        hasSettings: hasSettings,
        hasAuthPages: hasAuthPages,
        hasRegisterPage: hasRegisterPage,
        hasProfilePages: hasProfilePages,
        hasEditProfilePage: hasEditProfilePage,
      ),
    );

    // Transform lib/app/app.dart if it was emitted by the active template.
    final appIndex = files.indexWhere(
      (f) => _normalize(f.path) == 'lib/app/app.dart',
    );
    if (appIndex != -1) {
      final transformed = _transformAppDartForGoRouter(
        files[appIndex].content,
        config,
      );
      files[appIndex] = GeneratedFile(
        path: files[appIndex].path,
        content: transformed,
      );
    }
  }

  static void _applyFlavors(
    BlueprintConfig config,
    List<GeneratedFile> files,
    Set<String> existingPaths,
  ) {
    final title = _titleCase(config.appName);

    _upsertFile(
      files,
      existingPaths,
      'lib/core/config/app_flavor.dart',
      _buildAppFlavorDart(title),
    );

    for (final env in const ['dev', 'staging', 'prod']) {
      _upsertFile(
        files,
        existingPaths,
        'lib/main_$env.dart',
        _buildFlavorMainDart(env),
      );
      _upsertFile(
        files,
        existingPaths,
        'config/$env.json',
        _buildFlavorJsonConfig(env, config.appName),
      );
    }

    // Add VS Code launch.json only if not already present.
    const launchPath = '.vscode/launch.json';
    if (!existingPaths.contains(launchPath)) {
      _upsertFile(
        files,
        existingPaths,
        launchPath,
        _buildVsCodeLaunchJson(title),
      );
    }
  }

  static void _upsertFile(
    List<GeneratedFile> files,
    Set<String> existingPaths,
    String path,
    String content,
  ) {
    final normalized = _normalize(path);
    final idx = files.indexWhere((f) => _normalize(f.path) == normalized);
    final file = GeneratedFile(path: path, content: content);
    if (idx != -1) {
      files[idx] = file;
    } else {
      existingPaths.add(normalized);
      files.add(file);
    }
  }

  static String _normalize(String filePath) {
    return p.posix.normalize(filePath.replaceAll('\\', '/'));
  }

  static String _buildRouteNames({
    required bool includeAuth,
    required bool includeSettings,
    required bool includeProfile,
  }) {
    final buffer = StringBuffer()
      ..writeln('/// Centralized route path constants used by [AppRouter].')
      ..writeln('abstract final class RouteNames {')
      ..writeln("  static const String home = '/';");

    if (includeSettings) {
      buffer.writeln("  static const String settings = '/settings';");
    }
    if (includeAuth) {
      buffer
        ..writeln("  static const String login = '/login';")
        ..writeln("  static const String register = '/register';");
    }
    if (includeProfile) {
      buffer
        ..writeln("  static const String profile = '/profile';")
        ..writeln("  static const String editProfile = '/edit-profile';");
    }

    buffer.writeln('}');
    return buffer.toString();
  }

  static String _buildRouteGuard({required bool includeAuth}) {
    return '''import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'route_names.dart';

/// Reactive authentication guard for [GoRouter] redirects.
///
/// Update authentication state via [setAuthenticated] on login/logout or
/// [syncAuthenticated] during widget rebuilds without resetting the router stack.
class AuthRedirectGuard extends ChangeNotifier {
  AuthRedirectGuard._();

  static final AuthRedirectGuard instance = AuthRedirectGuard._();

  bool _isAuthenticated = ${includeAuth ? 'false' : 'true'};

  /// Protected route prefixes that require an active session when auth is enabled.
  static const List<String> protectedPrefixes = <String>[
    ${includeAuth ? 'RouteNames.profile,\n    RouteNames.editProfile,' : ''}
  ];

  bool get isAuthenticated => _isAuthenticated;

  /// Updates auth state silently without triggering [notifyListeners].
  ///
  /// Safe to invoke inside `Widget.build`.
  void syncAuthenticated(bool authenticated) {
    _isAuthenticated = authenticated;
  }

  /// Updates auth state and notifies [GoRouter] to re-evaluate redirects.
  void setAuthenticated(bool authenticated) {
    if (_isAuthenticated == authenticated) return;
    _isAuthenticated = authenticated;
    notifyListeners();
  }

  /// Top-level `GoRouter.redirect` callback.
  String? redirect(BuildContext context, GoRouterState state) {
    ${includeAuth ? '''final location = state.matchedLocation;
    final isAuthRoute =
        location == RouteNames.login || location == RouteNames.register;
    final requiresAuth =
        protectedPrefixes.any((prefix) => location.startsWith(prefix));

    if (!_isAuthenticated && requiresAuth) {
      return RouteNames.login;
    }
    if (_isAuthenticated && isAuthRoute) {
      return RouteNames.home;
    }''' : '// Public app mode without auth redirect rules.'}
    return null;
  }
}

/// Legacy route guard interface preserved for custom imperative checks.
abstract class RouteGuard {
  const RouteGuard();

  bool canActivate(RouteSettings settings);

  Widget fallback({required BuildContext context});
}
''';
  }

  static String _buildAppRouter({
    required bool hasHome,
    required bool hasSettings,
    required bool hasAuthPages,
    required bool hasRegisterPage,
    required bool hasProfilePages,
    required bool hasEditProfilePage,
  }) {
    final buffer = StringBuffer()
      ..writeln("import 'package:flutter/material.dart';")
      ..writeln("import 'package:go_router/go_router.dart';")
      ..writeln()
      ..writeln("import 'route_guard.dart';")
      ..writeln("import 'route_names.dart';");

    if (hasHome) {
      buffer.writeln(
        "import '../../features/home/presentation/pages/home_page.dart';",
      );
    }
    if (hasSettings) {
      buffer.writeln(
        "import '../../features/settings/presentation/pages/settings_page.dart';",
      );
    }
    if (hasAuthPages) {
      buffer.writeln(
        "import '../../features/auth/presentation/pages/login_page.dart';",
      );
    }
    if (hasRegisterPage) {
      buffer.writeln(
        "import '../../features/auth/presentation/pages/register_page.dart';",
      );
    }
    if (hasProfilePages) {
      buffer.writeln(
        "import '../../features/profile/presentation/pages/profile_page.dart';",
      );
    }
    if (hasEditProfilePage) {
      buffer.writeln(
        "import '../../features/profile/presentation/pages/edit_profile_page.dart';",
      );
    }

    buffer
      ..writeln()
      ..writeln('/// Declarative [GoRouter] configuration for the application.')
      ..writeln('class AppRouter {')
      ..writeln('  const AppRouter();')
      ..writeln()
      ..writeln('  static const String home = RouteNames.home;');

    if (hasSettings) {
      buffer.writeln('  static const String settings = RouteNames.settings;');
    }
    if (hasAuthPages) {
      buffer
        ..writeln('  static const String login = RouteNames.login;')
        ..writeln('  static const String register = RouteNames.register;');
    }
    if (hasProfilePages) {
      buffer
        ..writeln('  static const String profile = RouteNames.profile;')
        ..writeln(
          '  static const String editProfile = RouteNames.editProfile;',
        );
    }

    buffer
      ..writeln()
      ..writeln('  /// Global navigator key for imperative dialogs/snackbars.')
      ..writeln(
        '  static final GlobalKey<NavigatorState> rootNavigatorKey =',
      )
      ..writeln("      GlobalKey<NavigatorState>(debugLabel: 'root');")
      ..writeln()
      ..writeln(
          '  /// Singleton [GoRouter] instance wired to [AuthRedirectGuard].')
      ..writeln('  static final GoRouter router = GoRouter(')
      ..writeln('    navigatorKey: rootNavigatorKey,')
      ..writeln('    initialLocation: RouteNames.home,')
      ..writeln('    refreshListenable: AuthRedirectGuard.instance,')
      ..writeln('    redirect: AuthRedirectGuard.instance.redirect,')
      ..writeln('    routes: <RouteBase>[');

    if (hasHome) {
      buffer
        ..writeln('      GoRoute(')
        ..writeln('        path: RouteNames.home,')
        ..writeln("        name: 'home',")
        ..writeln('        builder: (context, state) => const HomePage(),')
        ..writeln('      ),');
    } else {
      buffer
        ..writeln('      GoRoute(')
        ..writeln('        path: RouteNames.home,')
        ..writeln("        name: 'home',")
        ..writeln(
          "        builder: (context, state) => const Scaffold(body: Center(child: Text('Home'))),",
        )
        ..writeln('      ),');
    }

    if (hasSettings) {
      buffer
        ..writeln('      GoRoute(')
        ..writeln('        path: RouteNames.settings,')
        ..writeln("        name: 'settings',")
        ..writeln('        builder: (context, state) => const SettingsPage(),')
        ..writeln('      ),');
    }
    if (hasAuthPages) {
      buffer
        ..writeln('      GoRoute(')
        ..writeln('        path: RouteNames.login,')
        ..writeln("        name: 'login',")
        ..writeln('        builder: (context, state) => const LoginPage(),')
        ..writeln('      ),');
    }
    if (hasRegisterPage) {
      buffer
        ..writeln('      GoRoute(')
        ..writeln('        path: RouteNames.register,')
        ..writeln("        name: 'register',")
        ..writeln('        builder: (context, state) => const RegisterPage(),')
        ..writeln('      ),');
    }
    if (hasProfilePages) {
      buffer
        ..writeln('      GoRoute(')
        ..writeln('        path: RouteNames.profile,')
        ..writeln("        name: 'profile',")
        ..writeln('        builder: (context, state) => const ProfilePage(),')
        ..writeln('      ),');
    }
    if (hasEditProfilePage) {
      buffer
        ..writeln('      GoRoute(')
        ..writeln('        path: RouteNames.editProfile,')
        ..writeln("        name: 'editProfile',")
        ..writeln(
          '        builder: (context, state) => const EditProfilePage(),',
        )
        ..writeln('      ),');
    }

    buffer
      ..writeln('    ],')
      ..writeln(
        '    errorBuilder: (context, state) => Scaffold(',
      )
      ..writeln(
        "      body: Center(child: Text('Route not found: \${state.uri}')),",
      )
      ..writeln('    ),')
      ..writeln('  );')
      ..writeln('}');

    return buffer.toString();
  }

  /// Transforms Navigator/GetX `lib/app/app.dart` content cleanly to use
  /// `GoRouter` without leaving unused variables or imports.
  static String _transformAppDartForGoRouter(
    String content,
    BlueprintConfig config,
  ) {
    var updated = content;

    if (config.stateManagement == StateManagement.getx) {
      updated = updated
          .replaceAll("import '../core/routing/app_pages.dart';\n", '')
          .replaceAll("import '../core/routing/routes.dart';\n", '');
      if (!updated.contains("core/routing/app_router.dart")) {
        updated = updated.replaceFirst(
          "import 'package:get/get.dart';",
          "import 'package:get/get.dart';\n"
              "import '../core/routing/app_router.dart';",
        );
      }
      updated = updated
          .replaceFirst(
              'return GetMaterialApp(', 'return GetMaterialApp.router(')
          .replaceAll(RegExp(r'\s*initialRoute:\s*[^\n]+,\n'), '\n')
          .replaceAll(RegExp(r'\s*getPages:\s*[^\n]+,\n'), '\n');

      if (!updated.contains('routerDelegate:')) {
        updated = updated.replaceFirst(
          'return GetMaterialApp.router(',
          'return GetMaterialApp.router(\n'
              '      routerDelegate: AppRouter.router.routerDelegate,\n'
              '      routeInformationParser:\n'
              '          AppRouter.router.routeInformationParser,\n'
              '      routeInformationProvider:\n'
              '          AppRouter.router.routeInformationProvider,',
        );
      }
      return updated;
    }

    // Riverpod API auth flow computes `initialRoute` dynamically; replace that
    // variable logic with AuthRedirectGuard synchronization.
    if (config.stateManagement == StateManagement.riverpod &&
        config.includeApi) {
      updated = updated
          .replaceFirst(
            "import '../core/routing/app_router.dart';",
            "import '../core/routing/app_router.dart';\n"
                "import '../core/routing/route_guard.dart';",
          )
          .replaceAll('    final router = AppRouter();\n', '')
          .replaceAll("    String initialRoute;\n", '')
          .replaceAll(
            RegExp(
              r'\s*\}\s*else if \(authState\.isAuthenticated\)\s*\{\s*\n\s*initialRoute = AppRouter\.home;\s*\n\s*\}\s*else\s*\{\s*\n\s*initialRoute = AppRouter\.login;\s*\n\s*\}',
            ),
            '\n    }\n'
            '    AuthRedirectGuard.instance.syncAuthenticated(\n'
            '      authState.isAuthenticated,\n'
            '    );\n'
            '    ref.listen(authProvider, (_, next) {\n'
            '      AuthRedirectGuard.instance.setAuthenticated(\n'
            '        next.isAuthenticated,\n'
            '      );\n'
            '    });',
          );
    }

    // Replace the MaterialApp that mounts `onGenerateRoute` with MaterialApp.router
    // (preserving any earlier loading MaterialApp(home: ...)).
    updated = updated.replaceAll('    final router = AppRouter();\n', '');
    final onGenerateIdx = updated.indexOf('onGenerateRoute:');
    if (onGenerateIdx != -1) {
      final beforeIdx = updated.lastIndexOf('MaterialApp(', onGenerateIdx);
      if (beforeIdx != -1) {
        updated = updated.replaceRange(
          beforeIdx,
          beforeIdx + 'MaterialApp('.length,
          'MaterialApp.router(',
        );
      }
    }

    updated = updated
        .replaceAll(RegExp(r'\s*initialRoute:\s*[^\n]+,\n'), '\n')
        .replaceFirst(
          RegExp(r'onGenerateRoute:\s*router\.onGenerateRoute,'),
          'routerConfig: AppRouter.router,',
        );

    return updated;
  }

  static String _buildAppFlavorDart(String appTitle) {
    return '''/// Supported build flavors for multi-environment execution.
enum AppFlavor {
  dev,
  staging,
  prod;

  /// Resolves the active flavor from `--dart-define=APP_ENV=<flavor>`.
  static AppFlavor fromEnvironment() {
    const raw = String.fromEnvironment('APP_ENV', defaultValue: 'dev');
    return AppFlavor.values.firstWhere(
      (f) => f.name == raw.toLowerCase(),
      orElse: () => AppFlavor.dev,
    );
  }
}

/// Runtime flavor metadata populated by `lib/main_<flavor>.dart` or
/// `--dart-define-from-file=config/<flavor>.json`.
class AppFlavorConfig {
  const AppFlavorConfig({
    required this.flavor,
    required this.appTitle,
    required this.apiBaseUrl,
  });

  final AppFlavor flavor;
  final String appTitle;
  final String apiBaseUrl;

  static AppFlavor _currentFlavor = AppFlavor.fromEnvironment();

  /// Active application flavor.
  static AppFlavor get currentFlavor => _currentFlavor;

  /// Updates the active flavor before calling the root `main()`.
  static void setFlavor(AppFlavor flavor) {
    _currentFlavor = flavor;
  }

  /// Active configuration combining `--dart-define` values with flavor defaults.
  static AppFlavorConfig get current {
    const envTitle = String.fromEnvironment('APP_TITLE');
    const envBaseUrl = String.fromEnvironment('API_BASE_URL');

    return switch (_currentFlavor) {
      AppFlavor.dev => AppFlavorConfig(
          flavor: AppFlavor.dev,
          appTitle: envTitle.isNotEmpty ? envTitle : '$appTitle (Dev)',
          apiBaseUrl: envBaseUrl.isNotEmpty
              ? envBaseUrl
              : 'https://dev-api.example.com',
        ),
      AppFlavor.staging => AppFlavorConfig(
          flavor: AppFlavor.staging,
          appTitle: envTitle.isNotEmpty ? envTitle : '$appTitle (Staging)',
          apiBaseUrl: envBaseUrl.isNotEmpty
              ? envBaseUrl
              : 'https://staging-api.example.com',
        ),
      AppFlavor.prod => AppFlavorConfig(
          flavor: AppFlavor.prod,
          appTitle: envTitle.isNotEmpty ? envTitle : '$appTitle',
          apiBaseUrl:
              envBaseUrl.isNotEmpty ? envBaseUrl : 'https://api.example.com',
        ),
    };
  }
}
''';
  }

  static String _buildFlavorMainDart(String flavor) {
    return '''import 'core/config/app_flavor.dart';
import 'main.dart' as app;

/// Flavor entry point for `$flavor`.
///
/// Run with:
/// `flutter run -t lib/main_$flavor.dart --dart-define-from-file=config/$flavor.json`
void main() {
  AppFlavorConfig.setFlavor(AppFlavor.$flavor);
  app.main();
}
''';
  }

  static String _buildFlavorJsonConfig(String flavor, String appName) {
    final suffix = flavor == 'prod' ? '' : '-$flavor';
    return '''{
  "APP_ENV": "$flavor",
  "APP_TITLE": "${_titleCase(appName)}${flavor == 'prod' ? '' : ' (${_titleCase(flavor)})'}",
  "API_BASE_URL": "https://api$suffix.example.com"
}
''';
  }

  static String _buildVsCodeLaunchJson(String appTitle) {
    return '''{
  "version": "0.2.0",
  "configurations": [
    {
      "name": "$appTitle (Dev)",
      "request": "launch",
      "type": "dart",
      "program": "lib/main_dev.dart",
      "args": [
        "--dart-define-from-file=config/dev.json"
      ]
    },
    {
      "name": "$appTitle (Staging)",
      "request": "launch",
      "type": "dart",
      "program": "lib/main_staging.dart",
      "args": [
        "--dart-define-from-file=config/staging.json"
      ]
    },
    {
      "name": "$appTitle (Prod)",
      "request": "launch",
      "type": "dart",
      "program": "lib/main_prod.dart",
      "flutterMode": "release",
      "args": [
        "--dart-define-from-file=config/prod.json"
      ]
    }
  ]
}
''';
  }

  static String _titleCase(String value) {
    return value
        .split(RegExp(r'[_-]+'))
        .where((s) => s.isNotEmpty)
        .map((s) => '${s[0].toUpperCase()}${s.substring(1)}')
        .join(' ');
  }
}
