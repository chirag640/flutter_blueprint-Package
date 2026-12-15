/// Upgrade command - selectively synchronizes CI workflows, security assets,
/// MASVS checklists, and AI governance rules in an existing project without
/// overwriting user feature code.
library;

import 'dart:io';

import 'package:args/args.dart';
import 'package:path/path.dart' as p;

import '../command_interface.dart';
import '../../config/blueprint_config.dart';
import '../../config/blueprint_manifest.dart';
import '../../core/errors.dart';
import '../../core/result.dart';
import '../../generator/ai_governance_scaffolder.dart';
import '../../generator/production_readiness_scaffolder.dart';
import '../../templates/ci/azure_pipelines_template.dart';
import '../../templates/ci/github_actions_template.dart';
import '../../templates/ci/gitlab_ci_template.dart';
import '../../templates/core/template_interface.dart';
import '../../utils/input_validator.dart';
import '../../utils/io_utils.dart';

/// Selectively upgrades infrastructure, CI, security, and governance assets
/// for an existing `flutter_blueprint` project while preserving all user
/// feature code (`lib/features/**`, `pubspec.yaml`, entry points).
class UpgradeCommand extends BaseCommand {
  UpgradeCommand({IoUtils? ioUtils}) : _ioUtils = ioUtils ?? const IoUtils();

  final IoUtils _ioUtils;

  @override
  String get name => 'upgrade';

  @override
  String get description =>
      'Sync CI workflows, security hardening, and AI governance templates (alias: sync)';

  @override
  String get usage => 'flutter_blueprint upgrade [options]';

  @override
  void configureArgs(ArgParser parser) {
    parser
      ..addOption(
        'path',
        abbr: 'p',
        help: 'Target project directory (defaults to current directory)',
      )
      ..addFlag(
        'ci',
        negatable: false,
        help: 'Sync CI/CD workflow templates',
      )
      ..addFlag(
        'security',
        negatable: false,
        help: 'Sync security config, MASVS checklist, and release scripts',
      )
      ..addFlag(
        'governance',
        negatable: false,
        help: 'Sync AI governance rules and instructions',
      )
      ..addFlag(
        'all',
        abbr: 'a',
        negatable: false,
        help: 'Sync all managed categories (default when no flag is specified)',
      )
      ..addFlag(
        'dry-run',
        negatable: false,
        help: 'Preview files to create or update without writing to disk',
      );
  }

  @override
  Future<Result<CommandResult, CommandError>> execute(
    ArgResults args,
    CommandContext context,
  ) async {
    try {
      final rawTarget =
          (args['path'] as String?)?.trim() ?? context.workingDirectory;
      final targetPath = InputValidator.validateTargetDirectory(rawTarget);

      final manifestFile = File(p.join(targetPath, 'blueprint.yaml'));
      if (!await manifestFile.exists()) {
        return Result.failure(
          CommandError(
            'blueprint.yaml not found in $targetPath. '
            'Run this command from the root of a flutter_blueprint project.',
            command: name,
          ),
        );
      }

      final manifest = await BlueprintManifestStore().read(manifestFile);
      final config = manifest.config;

      final explicitCi = args['ci'] as bool;
      final explicitSecurity = args['security'] as bool;
      final explicitGovernance = args['governance'] as bool;
      final explicitAll = args['all'] as bool;
      final dryRun = args['dry-run'] as bool;

      final syncAll = explicitAll ||
          (!explicitCi && !explicitSecurity && !explicitGovernance);
      final syncCi = syncAll || explicitCi;
      final syncSecurity = syncAll || explicitSecurity;
      final syncGovernance = syncAll || explicitGovernance;

      final planned = <String, String>{};
      if (syncCi) {
        planned.addAll(_buildCiFiles(config));
      }
      if (syncSecurity) {
        planned.addAll(_buildSecurityFiles(config));
      }
      if (syncGovernance) {
        planned.addAll(_buildGovernanceFiles(config));
      }

      // Guarantee user feature code and entry points are never touched.
      planned.removeWhere((relPath, _) {
        final normalized = p.posix.normalize(relPath.replaceAll('\\', '/'));
        return normalized.startsWith('lib/features/') ||
            normalized == 'pubspec.yaml' ||
            normalized == 'lib/main.dart';
      });

      var created = 0;
      var updated = 0;
      var unchanged = 0;

      for (final entry in planned.entries) {
        final relPath = entry.key;
        final content = entry.value;
        final destFile = File(p.join(targetPath, relPath));

        if (await destFile.exists()) {
          final existing = await destFile.readAsString();
          if (existing == content) {
            unchanged++;
            continue;
          }
          updated++;
          if (dryRun) {
            context.logger.info('  [UPDATE] $relPath');
          } else {
            await _ioUtils.writeFile(targetPath, relPath, content);
            context.logger.info('  ✏️  Updated $relPath');
          }
        } else {
          created++;
          if (dryRun) {
            context.logger.info('  [CREATE] $relPath');
          } else {
            await _ioUtils.writeFile(targetPath, relPath, content);
            context.logger.info('  ➕ Created $relPath');
          }
        }
      }

      final prefix = dryRun ? 'Dry run complete' : 'Upgrade sync complete';
      context.logger.success(
        '✅ $prefix ($created created, $updated updated, $unchanged up-to-date)',
      );

      return Result.success(
        CommandResult.ok(
          '$prefix: $created created, $updated updated, $unchanged unchanged',
        ),
      );
    } on ArgumentError catch (e) {
      return Result.failure(
        CommandError('Invalid target path: ${e.message}', command: name),
      );
    } catch (e) {
      return Result.failure(
        CommandError('Upgrade failed: $e', command: name, cause: e),
      );
    }
  }

  Map<String, String> _buildCiFiles(BlueprintConfig config) {
    final files = <String, String>{};
    final includeAndroid = config.hasPlatform(TargetPlatform.mobile);
    final includeIOS = config.hasPlatform(TargetPlatform.mobile);
    final includeWeb = config.hasPlatform(TargetPlatform.web);
    final includeDesktop = config.hasPlatform(TargetPlatform.desktop);

    switch (config.ciProvider) {
      case CIProvider.github:
        files['.github/workflows/ci.yml'] = GitHubActionsTemplate.generate(
          appName: config.appName,
          includeTests: config.includeTests,
          includeAndroid: includeAndroid,
          includeIOS: includeIOS,
          includeWeb: includeWeb,
          includeDesktop: includeDesktop,
        );
        break;
      case CIProvider.gitlab:
        files['.gitlab-ci.yml'] = GitLabCITemplate.generate(
          appName: config.appName,
          includeTests: config.includeTests,
          includeAndroid: includeAndroid,
          includeIOS: includeIOS,
          includeWeb: includeWeb,
          includeDesktop: includeDesktop,
        );
        break;
      case CIProvider.azure:
        files['azure-pipelines.yml'] = AzurePipelinesTemplate.generate(
          appName: config.appName,
          includeTests: config.includeTests,
          includeAndroid: includeAndroid,
          includeIOS: includeIOS,
          includeWeb: includeWeb,
          includeDesktop: includeDesktop,
        );
        break;
      case CIProvider.none:
        break;
    }

    // Include GitHub Dependabot & drift workflows when GitHub CI is configured.
    final readiness = ProductionReadinessScaffolder.buildFiles(config);
    for (final entry in readiness.entries) {
      if (entry.key.startsWith('.github/')) {
        files[entry.key] = entry.value;
      }
    }

    return files;
  }

  Map<String, String> _buildSecurityFiles(BlueprintConfig config) {
    final files = <String, String>{};

    // Sync hardened API security config when REST API layer is enabled.
    if (config.includeApi) {
      files['lib/core/api/security_config.dart'] =
          SharedComponents.securityConfig(config);
    }

    // Sync release hardening docs, scripts, and MASVS checklist.
    final readiness = ProductionReadinessScaffolder.buildFiles(config);
    for (final entry in readiness.entries) {
      if (!entry.key.startsWith('.github/')) {
        files[entry.key] = entry.value;
      }
    }

    final governance = AIGovernanceScaffolder.buildFiles(
      config.includeAiGovernance
          ? config
          : config.copyWith(includeAiGovernance: true),
    );
    const checklistPath = 'docs/engineering/masvs-checklist.md';
    if (governance.containsKey(checklistPath)) {
      files[checklistPath] = governance[checklistPath]!;
    }

    return files;
  }

  Map<String, String> _buildGovernanceFiles(BlueprintConfig config) {
    if (!config.includeAiGovernance) {
      return const {};
    }
    return AIGovernanceScaffolder.buildFiles(config);
  }
}
