import 'dart:io';

import 'package:flutter_blueprint/src/cli/commands/init_command.dart';
import 'package:flutter_blueprint/src/cli/command_interface.dart';
import 'package:flutter_blueprint/src/config/blueprint_config.dart';
import 'package:flutter_blueprint/src/core/errors.dart';
import 'package:flutter_blueprint/src/core/result.dart';
import 'package:flutter_blueprint/src/generator/project_generator.dart';
import 'package:flutter_blueprint/src/utils/logger.dart';
import 'package:test/test.dart';
import 'package:args/args.dart';

import '../../test_helpers/mock_generator.dart';
import '../../test_helpers/mock_prompter.dart';

class _SequencedPrompter extends MockInteractivePrompter {
  _SequencedPrompter({
    required this.promptQueue,
    required this.chooseQueue,
    required this.confirmQueue,
  }) {
    isInteractiveValue = true;
  }

  final List<String> promptQueue;
  final List<String> chooseQueue;
  final List<bool> confirmQueue;

  @override
  Future<String> prompt(String question, {String? defaultValue}) async {
    promptCallCount++;
    return promptQueue.isNotEmpty
        ? promptQueue.removeAt(0)
        : (defaultValue ?? '');
  }

  @override
  Future<String> choose(
    String question,
    List<String> options, {
    String? defaultValue,
  }) async {
    chooseCallCount++;
    return chooseQueue.isNotEmpty
        ? chooseQueue.removeAt(0)
        : (defaultValue ?? options.first);
  }

  @override
  Future<bool> confirm(String question, {bool defaultValue = true}) async {
    confirmCallCount++;
    return confirmQueue.isNotEmpty ? confirmQueue.removeAt(0) : defaultValue;
  }
}

void main() {
  group('InitCommand', () {
    late InitCommand command;
    late MockProjectGenerator mockGenerator;
    late MockInteractivePrompter mockPrompter;
    late Logger logger;
    late String workingDir;

    setUp(() {
      mockGenerator = MockProjectGenerator();
      mockPrompter = MockInteractivePrompter();
      logger = Logger();
      workingDir = Directory.current.path;
      command = InitCommand(generator: mockGenerator);
    });

    CommandContext createContext() {
      return CommandContext(
        logger: logger,
        prompter: mockPrompter,
        workingDirectory: workingDir,
      );
    }

    group('basic configuration', () {
      test('has correct name', () {
        expect(command.name, equals('init'));
      });

      test('has description', () {
        expect(command.description, isNotEmpty);
      });
    });

    group('argument parsing', () {
      test('configures all expected arguments', () {
        final parser = ArgParser();
        command.configureArgs(parser);

        expect(parser.options.containsKey('state'), isTrue);
        expect(parser.options.containsKey('platforms'), isTrue);
        expect(parser.options.containsKey('ci'), isTrue);
        expect(parser.options.containsKey('graphql-client'), isTrue);
        expect(parser.options.containsKey('with-ai-governance'), isTrue);
        expect(parser.options.containsKey('ai-governance-level'), isTrue);
        expect(parser.options.containsKey('ai-ci-mode'), isTrue);
        expect(parser.options.containsKey('ai-owner'), isTrue);
      });

      test('state option has valid values', () {
        final parser = ArgParser();
        command.configureArgs(parser);

        final stateOption = parser.options['state']!;
        expect(stateOption.allowed,
            containsAll(['provider', 'riverpod', 'bloc', 'getx']));
      });
    });

    group('validation', () {
      test('rejects invalid app names', () async {
        final parser = ArgParser();
        command.configureArgs(parser);
        final args = parser.parse(['123invalid']);

        final result = await command.execute(args, createContext());

        expect(result.isFailure, isTrue);
        expect(result.errorOrNull?.message, contains('Invalid'));
      });

      test('accepts valid app names', () async {
        final parser = ArgParser();
        command.configureArgs(parser);
        final args = parser.parse(['my_app', '--state=riverpod']);

        mockGenerator.mockGenerateResult = Result.success(
          GenerationResult(
            filesGenerated: 61,
            targetPath: 'my_app',
          ),
        );

        final result = await command.execute(args, createContext());

        expect(result.isSuccess, isTrue);
      });
    });

    group('project generation', () {
      test('generates project with minimal config', () async {
        final parser = ArgParser();
        command.configureArgs(parser);
        final args = parser.parse(['test_app', '--state=riverpod']);

        mockGenerator.mockGenerateResult = Result.success(
          GenerationResult(filesGenerated: 50, targetPath: 'test_app'),
        );

        final result = await command.execute(args, createContext());

        expect(result.isSuccess, isTrue);
        expect(mockGenerator.lastConfig?.appName, equals('test_app'));
      });

      test('handles generator failure gracefully', () async {
        final parser = ArgParser();
        command.configureArgs(parser);
        final args = parser.parse(['fail_app', '--state=riverpod']);

        mockGenerator.mockGenerateResult = Result.failure(
          ProjectGenerationError('Mock error'),
        );

        final result = await command.execute(args, createContext());

        expect(result.isFailure, isTrue);
      });

      test('supports --preset quick and --output flag', () async {
        final parser = ArgParser();
        command.configureArgs(parser);
        final args = parser.parse([
          'quick_app',
          '--preset=quick',
          '--output=/tmp/custom_workspace',
          '--yes',
        ]);

        mockGenerator.mockGenerateResult = Result.success(
          GenerationResult(
            filesGenerated: 45,
            targetPath: '/tmp/custom_workspace/quick_app',
          ),
        );

        final result = await command.execute(args, createContext());

        expect(result.isSuccess, isTrue);
        expect(
          mockGenerator.lastConfig?.stateManagement,
          StateManagement.riverpod,
        );
        expect(
          mockGenerator.lastConfig?.aiGovernanceLevel,
          AIGovernanceLevel.minimal,
        );
        expect(
          mockGenerator.lastTargetPath,
          equals('/tmp/custom_workspace/quick_app'),
        );
      });

      test('supports streamlined 3-step Quick Start interactive wizard',
          () async {
        final sequencedPrompter = _SequencedPrompter(
          promptQueue: ['wizard_quick_app'],
          chooseQueue: [
            'riverpod   — Providers & StateNotifier (safe & testable)',
            'Quick Start (Recommended) — Mobile, REST API, Theme, Tests',
          ],
          confirmQueue: [true],
        );

        mockGenerator.mockGenerateResult = Result.success(
          GenerationResult(
            filesGenerated: 42,
            targetPath: '$workingDir/wizard_quick_app',
          ),
        );

        final parser = ArgParser();
        command.configureArgs(parser);
        final args = parser.parse([]);

        final wizardContext = CommandContext(
          logger: logger,
          prompter: sequencedPrompter,
          workingDirectory: workingDir,
        );

        final result = await command.execute(args, wizardContext);

        expect(result.isSuccess, isTrue);
        expect(mockGenerator.lastConfig?.appName, equals('wizard_quick_app'));
        expect(
          mockGenerator.lastConfig?.stateManagement,
          StateManagement.riverpod,
        );
        expect(sequencedPrompter.promptCallCount, equals(1));
        expect(sequencedPrompter.chooseCallCount, equals(2));
        expect(sequencedPrompter.confirmCallCount, equals(1));
      });

      test('passes --force overwrite, --router go_router, and --flavors',
          () async {
        mockGenerator.mockGenerateResult = Result.success(
          GenerationResult(
            filesGenerated: 60,
            targetPath: '$workingDir/pro_app',
          ),
        );

        final parser = ArgParser();
        command.configureArgs(parser);
        final args = parser.parse([
          'pro_app',
          '--state',
          'riverpod',
          '--router',
          'go_router',
          '--flavors',
          '--force',
          '--no-pub',
          '--yes',
        ]);

        final result = await command.execute(args, createContext());

        expect(result.isSuccess, isTrue);
        expect(mockGenerator.lastOverwrite, isTrue);
        expect(
          mockGenerator.lastConfig?.routingStrategy,
          RoutingStrategy.goRouter,
        );
        expect(mockGenerator.lastConfig?.includeFlavors, isTrue);
      });
    });
  });
}
