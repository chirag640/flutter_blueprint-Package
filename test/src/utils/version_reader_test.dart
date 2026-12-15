import 'dart:io';

import 'package:flutter_blueprint/src/utils/version_reader.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

void main() {
  group('VersionReader', () {
    setUp(() {
      VersionReader.resetCache();
    });

    tearDown(() {
      VersionReader.resetCache();
    });

    test('getVersion matches pubspec.yaml version', () async {
      final pubspecFile = File('pubspec.yaml');
      final pubspecYaml = loadYaml(await pubspecFile.readAsString()) as Map;
      final expectedVersion = pubspecYaml['version'] as String;

      final actualVersion = await VersionReader.getVersion();
      expect(actualVersion, equals(expectedVersion));
    });

    test('setVersionForTesting overrides cached version until reset', () async {
      VersionReader.setVersionForTesting('9.9.9');
      expect(await VersionReader.getVersion(), equals('9.9.9'));

      VersionReader.resetCache();
      expect(await VersionReader.getVersion(), isNot(equals('9.9.9')));
    });
  });
}
