import 'dart:io';

import 'package:flutter_blueprint/src/config/blueprint_config.dart';
import 'package:flutter_blueprint/src/generator/feature_overlay_builder.dart';
import 'package:flutter_blueprint/src/generator/project_generator.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  group('FeatureOverlayBuilder & ProjectGenerator parity', () {
    late Directory tempDir;
    late ProjectGenerator generator;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('overlay_builder_test_');
      generator = ProjectGenerator(runFlutterBootstrap: false);
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('wires all 6 optional feature templates and pubspec deps', () async {
      const config = BlueprintConfig(
        appName: 'all_features_app',
        platforms: [TargetPlatform.mobile],
        stateManagement: StateManagement.riverpod,
        includeTheme: true,
        includeLocalization: false,
        includeEnv: true,
        includeApi: true,
        includeTests: true,
        includeWebSocket: true,
        includePushNotifications: true,
        includeMedia: true,
        includeMaps: true,
        includeSocialAuth: true,
        includeThemeMode: true,
      );

      final target = p.join(tempDir.path, config.appName);
      final result = await generator.generate(config, target);

      expect(result.isSuccess, isTrue);

      // Verify generated source files for all 6 features
      expect(
        File(p.join(target, 'lib/core/websocket/websocket_client.dart'))
            .existsSync(),
        isTrue,
      );
      expect(
        File(p.join(
          target,
          'lib/core/notifications/push_notification_service.dart',
        )).existsSync(),
        isTrue,
      );
      expect(
        File(p.join(target, 'lib/core/media/image_picker_service.dart'))
            .existsSync(),
        isTrue,
      );
      expect(
        File(p.join(target, 'lib/core/maps/map_service.dart')).existsSync(),
        isTrue,
      );
      expect(
        File(p.join(target, 'lib/core/auth/social/social_auth_service.dart'))
            .existsSync(),
        isTrue,
      );
      expect(
        File(p.join(target, 'lib/core/theme/theme_mode_service.dart'))
            .existsSync(),
        isTrue,
      );

      final pubspec = File(p.join(target, 'pubspec.yaml')).readAsStringSync();
      expect(pubspec, contains('web_socket_channel:'));
      expect(pubspec, contains('firebase_messaging:'));
      expect(pubspec, contains('flutter_local_notifications:'));
      expect(pubspec, contains('image_picker:'));
      expect(pubspec, contains('google_maps_flutter:'));
      expect(pubspec, contains('geolocator:'));
      expect(pubspec, contains('google_sign_in:'));
    });

    test('injects GraphQL, Sentry, and extraPackages on universal target',
        () async {
      const config = BlueprintConfig(
        appName: 'universal_parity_app',
        platforms: [TargetPlatform.mobile, TargetPlatform.web],
        stateManagement: StateManagement.riverpod,
        includeTheme: true,
        includeLocalization: false,
        includeEnv: false,
        includeApi: true,
        includeTests: false,
        includeHive: true,
        includeAnalytics: true,
        analyticsProvider: AnalyticsProvider.sentry,
        includeAccessibility: true,
        graphqlClient: GraphqlClient.ferry,
        extraPackages: ['cached_network_image: ^3.3.1', 'dio'],
      );

      final target = p.join(tempDir.path, config.appName);
      final result = await generator.generate(config, target);

      expect(result.isSuccess, isTrue);

      final pubspec = File(p.join(target, 'pubspec.yaml')).readAsStringSync();
      expect(pubspec, contains('ferry:'));
      expect(pubspec, contains('ferry_flutter:'));
      expect(pubspec, contains('gql_http_link:'));
      expect(pubspec, contains('ferry_generator:'));
      expect(pubspec, contains('sentry_flutter:'));
      expect(pubspec, contains('cached_network_image: ^3.3.1'));
      expect('build_runner:'.allMatches(pubspec).length, equals(1));
      expect('dio:'.allMatches(pubspec).length, equals(1));
    });

    test('adds GraphQL, Hive, and Pagination parity on Web targets', () async {
      const config = BlueprintConfig(
        appName: 'web_parity_app',
        platforms: [TargetPlatform.web],
        stateManagement: StateManagement.bloc,
        includeTheme: true,
        includeLocalization: false,
        includeEnv: false,
        includeApi: true,
        includeTests: false,
        includeHive: true,
        includePagination: true,
        graphqlClient: GraphqlClient.graphqlFlutter,
      );

      final target = p.join(tempDir.path, config.appName);
      final result = await generator.generate(config, target);

      expect(result.isSuccess, isTrue);
      expect(
        File(p.join(target, 'lib/core/graphql/graphql_client.dart'))
            .existsSync(),
        isTrue,
      );
      expect(
        File(p.join(target, 'lib/core/database/hive_database.dart'))
            .existsSync(),
        isTrue,
      );
      expect(
        File(p.join(target, 'lib/core/pagination/pagination_controller.dart'))
            .existsSync(),
        isTrue,
      );
      final pubspec = File(p.join(target, 'pubspec.yaml')).readAsStringSync();
      expect(pubspec, contains('graphql_flutter:'));
      expect(pubspec, contains('hive_flutter:'));
    });

    test('PubspecDependencyInjector avoids duplicating existing deps', () {
      const basePubspec = '''
name: sample
dependencies:
  flutter:
    sdk: flutter
  dio: ^5.5.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  build_runner: ^2.4.8

flutter:
  uses-material-design: true
''';

      final updated = PubspecDependencyInjector.inject(
        basePubspec,
        dependencies: const {
          'dio': '^5.0.0',
          'web_socket_channel': '^2.4.0',
        },
        devDependencies: const {
          'build_runner': '^2.4.8',
          'ferry_generator': '0.12.0+3',
        },
      );

      expect('dio:'.allMatches(updated).length, equals(1));
      expect(updated, contains('dio: ^5.5.0'));
      expect(updated, contains('web_socket_channel: ^2.4.0'));
      expect('build_runner:'.allMatches(updated).length, equals(1));
      expect(updated, contains('ferry_generator: 0.12.0+3'));
    });
  });
}
