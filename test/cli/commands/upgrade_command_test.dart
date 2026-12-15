import 'dart:io';

import 'package:args/args.dart';
import 'package:flutter_blueprint/src/cli/command_interface.dart';
import 'package:flutter_blueprint/src/cli/commands/upgrade_command.dart';
import 'package:flutter_blueprint/src/config/blueprint_config.dart';
import 'package:flutter_blueprint/src/config/blueprint_manifest.dart';
import 'package:flutter_blueprint/src/prompts/interactive_prompter.dart';
import 'package:flutter_blueprint/src/utils/logger.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  group('UpgradeCommand', () {
    late Directory tempDir;
    late UpgradeCommand command;
    late CommandContext context;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('upgrade_cmd_test_');
      command = UpgradeCommand();
      context = CommandContext(
        logger: Logger(),
        prompter: InteractivePrompter(),
        workingDirectory: tempDir.path,
      );
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('fails clearly when blueprint.yaml is missing', () async {
      final parser = ArgParser();
      command.configureArgs(parser);
      final args = parser.parse(['--path', tempDir.path]);

      final result = await command.execute(args, context);

      expect(result.isFailure, isTrue);
      expect(
        result.errorOrNull?.message,
        contains('blueprint.yaml not found'),
      );
    });

    test('--dry-run previews updates without modifying disk', () async {
      await _writeSampleManifest(tempDir.path);

      final parser = ArgParser();
      command.configureArgs(parser);
      final args = parser.parse([
        '--path',
        tempDir.path,
        '--ci',
        '--security',
        '--dry-run',
      ]);

      final result = await command.execute(args, context);

      expect(result.isSuccess, isTrue);
      expect(
        File(p.join(tempDir.path, '.github', 'workflows', 'ci.yml'))
            .existsSync(),
        isFalse,
      );
      expect(
        File(p.join(tempDir.path, 'docs', 'engineering', 'masvs-checklist.md'))
            .existsSync(),
        isFalse,
      );
    });

    test('syncs CI, security, and governance without touching user code',
        () async {
      await _writeSampleManifest(tempDir.path);

      final userFeatureFile = File(
        p.join(tempDir.path, 'lib', 'features', 'home', 'home_page.dart'),
      );
      await userFeatureFile.parent.create(recursive: true);
      await userFeatureFile.writeAsString('// custom user widget');

      final mainFile = File(p.join(tempDir.path, 'lib', 'main.dart'));
      await mainFile.writeAsString('void main() {}');

      final parser = ArgParser();
      command.configureArgs(parser);
      final args = parser.parse(['--path', tempDir.path, '--all']);

      final result = await command.execute(args, context);

      expect(result.isSuccess, isTrue);
      expect(
        File(p.join(tempDir.path, '.github', 'workflows', 'ci.yml'))
            .existsSync(),
        isTrue,
      );
      expect(
        File(p.join(tempDir.path, 'lib', 'core', 'api', 'security_config.dart'))
            .existsSync(),
        isTrue,
      );
      expect(
        File(p.join(tempDir.path, 'docs', 'engineering', 'masvs-checklist.md'))
            .existsSync(),
        isTrue,
      );
      expect(
        File(
          p.join(
            tempDir.path,
            '.github',
            'ai',
            'flutter-enterprise-policy.md',
          ),
        ).existsSync(),
        isTrue,
      );

      // Verify user files remained untouched.
      expect(await userFeatureFile.readAsString(), '// custom user widget');
      expect(await mainFile.readAsString(), 'void main() {}');
    });
  });
}

Future<void> _writeSampleManifest(String rootPath) async {
  const config = BlueprintConfig(
    appName: 'sync_test_app',
    platforms: [TargetPlatform.mobile],
    stateManagement: StateManagement.riverpod,
    includeTheme: true,
    includeLocalization: false,
    includeEnv: true,
    includeApi: true,
    includeTests: true,
    ciProvider: CIProvider.github,
    includeAiGovernance: true,
    aiGovernanceLevel: AIGovernanceLevel.standard,
  );
  await BlueprintManifestStore().save(
    File(p.join(rootPath, 'blueprint.yaml')),
    BlueprintManifest(config: config),
  );
}
