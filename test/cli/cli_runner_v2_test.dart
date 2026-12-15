import 'dart:io';

import 'package:flutter_blueprint/src/cli/cli_runner_v2.dart';
import 'package:flutter_blueprint/src/cli/command_interface.dart';
import 'package:flutter_blueprint/src/cli/command_registry.dart';
import 'package:flutter_blueprint/src/core/errors.dart';
import 'package:flutter_blueprint/src/core/result.dart';
import 'package:args/args.dart';
import 'package:test/test.dart';

class _RecordingCommand extends BaseCommand {
  ArgResults? lastArgs;

  @override
  String get name => 'init';

  @override
  String get description => 'Recording test command';

  @override
  String get usage => 'flutter_blueprint init [app_name]';

  @override
  void configureArgs(ArgParser parser) {
    parser.addOption('state', defaultsTo: 'provider');
  }

  @override
  Future<Result<CommandResult, CommandError>> execute(
    ArgResults args,
    CommandContext context,
  ) async {
    lastArgs = args;
    return const Result.success(CommandResult.ok('recorded'));
  }
}

void main() {
  group('CliRunnerV2', () {
    late int previousExitCode;

    setUp(() {
      previousExitCode = exitCode;
      exitCode = 0;
    });

    tearDown(() {
      exitCode = previousExitCode;
    });

    test('preserves positional argument equal to command name', () async {
      final cmd = _RecordingCommand();
      final registry = CommandRegistry()..register(cmd);
      final runner = CliRunnerV2(registry: registry);

      await runner.run(['init', 'init', '--state', 'provider']);

      expect(cmd.lastArgs, isNotNull);
      expect(cmd.lastArgs!.rest, equals(['init']));
      expect(cmd.lastArgs!['state'], equals('provider'));
      expect(exitCode, equals(0));
    });

    test(
      'handles subcommand --help without throwing FormatException',
      () async {
      final cmd = _RecordingCommand();
      final registry = CommandRegistry()..register(cmd);
      final runner = CliRunnerV2(registry: registry);

      await runner.run(['init', '--help']);

      expect(cmd.lastArgs, isNull);
      expect(exitCode, equals(0));
    });
  });
}
