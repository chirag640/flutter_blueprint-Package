import 'dart:io';

import 'package:flutter_blueprint/src/refactoring/auto_refactoring_tool.dart';
import 'package:flutter_blueprint/src/refactoring/refactoring_types.dart';
import 'package:flutter_blueprint/src/utils/logger.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  group('AutoRefactoringTool', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('refactor_tool_test_');
      await Directory(p.join(tempDir.path, 'lib')).create(recursive: true);
      await File(p.join(tempDir.path, 'pubspec.yaml')).writeAsString('''
name: sample_app
dependencies:
  flutter:
    sdk: flutter
  provider: ^6.1.2
''');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('creates timestamped backup when createBackup is true', () async {
      await File(p.join(tempDir.path, 'lib/main.dart'))
          .writeAsString('void main() {}');

      final tool = AutoRefactoringTool(
        logger: Logger(minLevel: LogLevel.error),
        config: const RefactoringConfig(
          dryRun: false,
          createBackup: true,
          runTests: false,
          formatCode: false,
        ),
      );

      final result = await tool.refactor(
        tempDir.path,
        RefactoringType.addLogging,
      );

      expect(result.success, isTrue);
      final backupRoot = Directory(p.join(tempDir.path, '.blueprint_backup'));
      expect(backupRoot.existsSync(), isTrue);
      expect(backupRoot.listSync().whereType<Directory>(), isNotEmpty);
    });

    test('migrateToRiverpod preserves provider dep and writes migration notes',
        () async {
      await File(p.join(tempDir.path, 'lib/counter.dart')).writeAsString(
        'class Counter extends ChangeNotifier {}',
      );

      final tool = AutoRefactoringTool(
        logger: Logger(minLevel: LogLevel.error),
        config: const RefactoringConfig(
          dryRun: false,
          createBackup: false,
          runTests: false,
          formatCode: false,
        ),
      );

      final result = await tool.refactor(
        tempDir.path,
        RefactoringType.migrateToRiverpod,
      );

      expect(result.success, isTrue);
      final pubspec =
          File(p.join(tempDir.path, 'pubspec.yaml')).readAsStringSync();
      expect(pubspec, contains('provider:'));
      expect(pubspec, contains('flutter_riverpod:'));
      expect(
        File(p.join(
          tempDir.path,
          'lib/core/providers/riverpod_migration_notes.dart',
        )).existsSync(),
        isTrue,
      );
    });

    test('optimizePerformance safely adds const to zero-arg leaf widgets',
        () async {
      final widgetFile = File(p.join(tempDir.path, 'lib/widget.dart'));
      await widgetFile.writeAsString('''
Widget buildWidget() {
  return Column(
    children: [
      SizedBox.shrink(),
      Divider(),
      const Spacer(),
    ],
  );
}
''');

      final tool = AutoRefactoringTool(
        logger: Logger(minLevel: LogLevel.error),
        config: const RefactoringConfig(
          dryRun: false,
          createBackup: false,
          runTests: false,
          formatCode: false,
        ),
      );

      final result = await tool.refactor(
        tempDir.path,
        RefactoringType.optimizePerformance,
      );

      expect(result.success, isTrue);
      final updated = widgetFile.readAsStringSync();
      expect(updated, contains('const SizedBox.shrink()'));
      expect(updated, contains('const Divider()'));
      expect(updated, isNot(contains('const const Spacer()')));
    });
  });
}
