import 'dart:io';

import 'package:args/args.dart';
import 'package:flutter_blueprint/src/cli/command_interface.dart';
import 'package:flutter_blueprint/src/cli/commands/optimize_command_v2.dart';
import 'package:flutter_blueprint/src/utils/logger.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../../test_helpers/mock_prompter.dart';

void main() {
  group('OptimizeCommandV2 safety', () {
    late Directory tempDir;
    late File unusedAsset;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('optimize_cmd_test_');
      await Directory(p.join(tempDir.path, 'build')).create();
      await Directory(p.join(tempDir.path, 'lib')).create();
      await File(p.join(tempDir.path, 'lib/main.dart'))
          .writeAsString('void main() {}');
      await Directory(p.join(tempDir.path, 'assets')).create();
      unusedAsset = File(p.join(tempDir.path, 'assets/unused.png'));
      await unusedAsset.writeAsBytes(List.filled(1024, 0));
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('does not delete unused assets when confirmation is declined',
        () async {
      final prompter = MockInteractivePrompter()..mockConfirmResponse = false;
      final command = OptimizeCommandV2();
      final parser = ArgParser();
      command.configureArgs(parser);

      final args = parser.parse(['--assets', '--path=${tempDir.path}']);
      final context = CommandContext(
        logger: Logger(minLevel: LogLevel.error),
        prompter: prompter,
        workingDirectory: tempDir.path,
      );

      final result = await command.execute(args, context);

      expect(result.isSuccess, isTrue);
      expect(unusedAsset.existsSync(), isTrue);
    });

    test('deletes unused assets when --yes is explicitly passed', () async {
      final prompter = MockInteractivePrompter()..mockConfirmResponse = false;
      final command = OptimizeCommandV2();
      final parser = ArgParser();
      command.configureArgs(parser);

      final args = parser.parse([
        '--assets',
        '--yes',
        '--path=${tempDir.path}',
      ]);
      final context = CommandContext(
        logger: Logger(minLevel: LogLevel.error),
        prompter: prompter,
        workingDirectory: tempDir.path,
      );

      final result = await command.execute(args, context);

      expect(result.isSuccess, isTrue);
      expect(unusedAsset.existsSync(), isFalse);
    });
  });
}
