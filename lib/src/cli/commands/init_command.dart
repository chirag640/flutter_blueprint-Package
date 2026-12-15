/// Init command - creates a new Flutter project with blueprint architecture.
///
/// Extracted from the monolithic CliRunner._runInit method.
library;

import 'package:args/args.dart';
import 'package:path/path.dart' as p;

import '../command_interface.dart';
import '../../core/errors.dart';
import '../../core/result.dart';
import '../../config/blueprint_config.dart';
import '../../config/api_config.dart';
import '../../config/config_repository.dart';
import '../../generator/project_generator.dart';
import '../../utils/input_validator.dart';
import '../../utils/project_preview.dart';
import '../../utils/logger.dart';
import '../../utils/dependency_manager.dart';

/// Creates a new Flutter project with blueprint architecture.
///
/// Supports both interactive wizard mode (no arguments) and
/// non-interactive mode (with CLI flags).
class InitCommand extends BaseCommand {
  InitCommand({
    ProjectGenerator? generator,
  }) : _injectedGenerator = generator;

  final ProjectGenerator? _injectedGenerator;

  @override
  String get name => 'init';

  @override
  String get description => 'Create a new Flutter project';

  @override
  String get usage => 'flutter_blueprint init [app_name] [options]';

  @override
  void configureArgs(ArgParser parser) {
    parser
      ..addOption('state',
          abbr: 's',
          help: 'State management (provider, riverpod, bloc, getx)',
          allowed: ['provider', 'riverpod', 'bloc', 'getx'])
      ..addOption('platforms',
          abbr: 'p',
          help: 'Target platforms (comma-separated: mobile,web,desktop)')
      ..addOption('ci',
          help: 'CI/CD provider', allowed: ['github', 'gitlab', 'azure'])
      ..addOption('router',
          help: 'Routing strategy (navigator, go_router, getx)',
          allowed: ['navigator', 'go_router', 'getx'])
      ..addFlag('flavors',
          help:
              'Scaffold dev/staging/prod entry points and VS Code launch configs',
          defaultsTo: null)
      ..addOption('graphql-client',
          help: 'GraphQL client library (none, graphql_flutter, ferry)',
          allowed: ['none', 'graphql_flutter', 'ferry'],
          defaultsTo: 'none')
      ..addFlag('with-ai-governance',
          help: 'Scaffold AI governance files for GitHub and Cursor',
          defaultsTo: null)
      ..addOption('ai-governance-level',
          help: 'AI governance scaffold level',
          allowed: ['minimal', 'standard', 'full'])
      ..addOption('ai-ci-mode',
          help: 'AI governance CI mode',
          allowed: ['advisory', 'mixed', 'blocking'])
      ..addOption('ai-owner',
          help: 'Owner handle for generated CODEOWNERS entries')
      ..addOption('from-config',
          help: 'Load project settings from a shared configuration')
      ..addOption('preset',
          help: 'Configuration preset (quick, standard, enterprise)',
          allowed: ['quick', 'standard', 'enterprise'])
      ..addOption('output',
          abbr: 'o',
          help: 'Target parent directory (defaults to current directory)')
      ..addFlag('force',
          abbr: 'f',
          negatable: false,
          help: 'Overwrite target directory if it already exists')
      ..addFlag('yes',
          abbr: 'y', negatable: false, help: 'Skip confirmation prompts')
      ..addFlag('no-pub',
          negatable: false,
          help: 'Skip running flutter create and flutter pub get')
      ..addFlag('preview',
          help: 'Show project structure preview', defaultsTo: null)
      ..addFlag('latest-deps',
          help: 'Fetch latest versions from pub.dev', defaultsTo: null)
      ..addFlag('theme', help: 'Include theme', defaultsTo: null)
      ..addFlag('localization', help: 'Include localization', defaultsTo: null)
      ..addFlag('env', help: 'Include environment config', defaultsTo: null)
      ..addFlag('api', help: 'Include REST API client (Dio)', defaultsTo: null)
      ..addFlag('tests', help: 'Include test scaffolding', defaultsTo: null)
      ..addFlag('hive', help: 'Include Hive caching', defaultsTo: null)
      ..addFlag('pagination', help: 'Include pagination', defaultsTo: null)
      ..addOption('analytics',
          help: 'Analytics provider', allowed: ['firebase', 'sentry', 'none'])
      ..addFlag('websocket', help: 'Include WebSocket', defaultsTo: null)
      ..addFlag('push-notifications',
          help: 'Include push notifications', defaultsTo: null)
      ..addFlag('media', help: 'Include image/camera', defaultsTo: null)
      ..addFlag('maps', help: 'Include Google Maps', defaultsTo: null)
      ..addFlag('social-auth', help: 'Include social auth', defaultsTo: null)
      ..addFlag('theme-mode', help: 'Include dark/light mode', defaultsTo: null)
      ..addFlag('a11y', help: 'Include accessibility', defaultsTo: null);
  }

  @override
  Future<Result<CommandResult, CommandError>> execute(
    ArgResults args,
    CommandContext context,
  ) async {
    try {
      String appName = args.rest.isNotEmpty ? args.rest.first : '';

      // Validate app name if provided
      if (appName.isNotEmpty) {
        try {
          appName = InputValidator.validatePackageName(
            appName,
            fieldName: 'app name',
          );
        } on ArgumentError catch (e) {
          return Result.failure(
            CommandError('Invalid app name: ${e.message}', command: name),
          );
        }
      }

      // If no app name and interactive, launch streamlined wizard
      if (appName.isEmpty && context.prompter.isInteractive) {
        return await _runWizardMode(args, context);
      }

      // Gather config from flags / preset / shared config
      final config = await _gatherConfig(args, appName, context);
      final skipPrompts = args['yes'] as bool;
      final skipFlutterBootstrap = args['no-pub'] as bool;

      // Show preview if requested
      final showPreview = args['preview'] as bool? ?? false;
      if (showPreview) {
        final previewer = ProjectPreview(logger: context.logger);
        previewer.show(config);

        if (!skipPrompts) {
          final confirmed = await context.prompter.confirm(
            '🚀 Proceed with generation?',
            defaultValue: true,
          );
          if (!confirmed) {
            return const Result.success(
              CommandResult.ok('Cancelled. No files were created.'),
            );
          }
        }
      }

      // Fetch latest deps if requested
      final fetchLatestDeps = args['latest-deps'] as bool? ?? false;
      if (fetchLatestDeps) {
        await _fetchLatestDeps(config, context.logger);
      }

      // Validate config
      final validationErrors = config.validate();
      if (validationErrors.isNotEmpty) {
        return Result.failure(
          CommandError(
            'Configuration validation failed:\n${validationErrors.join('\n')}',
            command: name,
          ),
        );
      }

      // Resolve target path inside --output (if specified) or context directory.
      final outputRoot = _resolveOutputRoot(args, context);
      final targetPath = p.join(outputRoot, config.appName);
      final overwrite = args['force'] as bool;
      final generator = _resolveGenerator(skipFlutterBootstrap);

      final genResult = await generator.generate(
        config,
        targetPath,
        overwrite: overwrite,
      );
      if (genResult.isFailure) {
        return Result.failure(
          CommandError(
            'Project generation failed: ${genResult.errorOrNull}',
            command: name,
            cause: genResult.errorOrNull,
          ),
        );
      }

      context.logger.success(
        '✅ Generated ${genResult.valueOrNull!.filesGenerated} files',
      );

      return const Result.success(CommandResult.ok('Project created'));
    } catch (e) {
      return Result.failure(
        CommandError('Failed to create project: $e', command: name, cause: e),
      );
    }
  }

  /// Interactive wizard mode with fast Quick Start, Standard, and Custom
  /// paths so developers are never forced through 10+ prompts unnecessarily.
  Future<Result<CommandResult, CommandError>> _runWizardMode(
    ArgResults args,
    CommandContext context,
  ) async {
    final logger = context.logger;
    final prompter = context.prompter;
    final skipPrompts = args['yes'] as bool;
    final skipFlutterBootstrap = args['no-pub'] as bool;

    logger.info('');
    logger.info('🎯 Welcome to flutter_blueprint!');
    logger.info(
      '   Let\'s create your Flutter app with professional architecture.',
    );
    logger.info('');

    // Step 1: App name with validation
    String appName;
    while (true) {
      appName = await prompter.prompt('📱 App name', defaultValue: 'my_app');
      try {
        appName = InputValidator.validatePackageName(
          appName,
          fieldName: 'app name',
        );
        break;
      } on ArgumentError catch (e) {
        logger.error('❌ ${e.message}');
        logger.info('💡 Example: my_app, user_profile, shopping_cart');
        continue;
      }
    }

    // Step 2: State management
    logger.info('');
    final stateChoice = await prompter.choose(
      '🎯 Choose state management',
      [
        'riverpod   — Providers & StateNotifier (safe & testable)',
        'provider   — ChangeNotifier + Consumer (simple & lightweight)',
        'bloc       — Event/State streams (strict & scalable)',
        'getx       — GetxController + Obx (all-in-one: state, routing, DI)',
      ],
      defaultValue: 'riverpod   — Providers & StateNotifier (safe & testable)',
    );
    final stateMgmt =
        StateManagement.parse(stateChoice.split(' ').first.trim());

    // Step 3: Fast setup path choice to avoid lengthy repetitive prompting
    logger.info('');
    final setupMode = await prompter.choose(
      '⚡ Choose setup speed',
      [
        'Quick Start (Recommended) — Mobile, REST API, Theme, Tests',
        'Standard — Choose platforms, CI/CD, and common features',
        'Custom — Full step-by-step configuration',
      ],
      defaultValue:
          'Quick Start (Recommended) — Mobile, REST API, Theme, Tests',
    );

    if (setupMode.startsWith('Quick Start')) {
      final quickConfig = BlueprintConfig(
        appName: appName,
        stateManagement: stateMgmt,
        platforms: const [TargetPlatform.mobile],
        includeTheme: true,
        includeLocalization: false,
        includeEnv: true,
        includeApi: true,
        includeTests: true,
        routingStrategy: stateMgmt == StateManagement.getx
            ? RoutingStrategy.getx
            : RoutingStrategy.navigator,
        includeAiGovernance: true,
        aiGovernanceLevel: AIGovernanceLevel.minimal,
      );
      return _finalizeWizardGeneration(
        quickConfig,
        args,
        context,
        skipPrompts: skipPrompts,
        skipFlutterBootstrap: skipFlutterBootstrap,
        showAdvancedPrompts: false,
      );
    }

    final isCustomMode = setupMode.startsWith('Custom');

    // Platforms
    logger.info('');
    final platformSelections = await prompter.multiSelect(
      '💻 Choose target platforms',
      ['Mobile (iOS & Android)', 'Web', 'Desktop (Windows, macOS, Linux)'],
      defaultValues: ['Mobile (iOS & Android)'],
    );
    final targetPlatforms = _parsePlatformSelections(platformSelections);

    // CI/CD
    logger.info('');
    final ciChoice = await prompter.choose(
      '🚀 Choose CI/CD provider (optional)',
      ['none', 'github', 'gitlab', 'azure'],
      defaultValue: 'none',
    );
    final ciProvider = CIProvider.parse(ciChoice);

    // Features
    logger.info('');
    final selectedFeatures = await prompter.multiSelect(
      '✨ Select features to include',
      [
        'Theme system (Light/Dark modes)',
        'Localization (i18n support)',
        'Environment config (.env)',
        'REST API client (Dio + interceptors)',
        'Test scaffolding',
        'Hive offline caching',
        'Pagination support',
        'Analytics & Crash Reporting',
        'WebSocket',
        'Push Notifications',
        'Image Picker/Camera',
        'Maps Integration',
        'Social Auth',
        'Dark/Light Mode Detection',
        'Accessibility',
      ],
      defaultValues: [
        'Theme system (Light/Dark modes)',
        'REST API client (Dio + interceptors)',
        'Test scaffolding',
      ],
    );

    final features = _parseFeatureSelections(selectedFeatures);

    // Analytics provider
    AnalyticsProvider analyticsProvider = AnalyticsProvider.none;
    if (features['analytics']!) {
      logger.info('');
      final providerChoice = await prompter.choose(
        '📊 Choose analytics provider',
        ['firebase', 'sentry'],
        defaultValue: 'firebase',
      );
      analyticsProvider = AnalyticsProvider.parse(providerChoice);
    }

    GraphqlClient graphqlClient = GraphqlClient.none;
    ApiConfig apiConfig = ApiConfig.modern;
    var includeAiGovernance = true;
    var aiGovernanceLevel = AIGovernanceLevel.standard;
    var aiCiMode = AICiMode.advisory;
    var aiOwner = '@your-github-handle';

    if (isCustomMode) {
      // GraphQL client
      logger.info('');
      final graphqlChoice = await prompter.choose(
        '🔌 Include GraphQL support?',
        [
          'none             — REST/Dio only (no GraphQL)',
          'graphql_flutter  — Simple queries, mutations & subscriptions',
          'ferry            — Type-safe code generation (requires build_runner)',
        ],
        defaultValue: 'none             — REST/Dio only (no GraphQL)',
      );
      graphqlClient = GraphqlClient.parse(
        graphqlChoice.split(' ').first.trim(),
      );

      if (graphqlClient == GraphqlClient.ferry) {
        logger.info('');
        logger.info('💡 ferry setup: after generation, run:');
        logger.info(
            '   dart run build_runner build --delete-conflicting-outputs');
      }

      // API config
      if (features['api']!) {
        logger.info('');
        final apiChoice = await prompter.choose(
          '🔌 Choose your backend type',
          [
            'Modern REST (HTTP 200 + JSON data)',
            'Legacy .NET (success: true/false)',
            'Laravel (data wrapper)',
            'Django REST (results array)',
            'Custom (configure manually)',
          ],
          defaultValue: 'Modern REST (HTTP 200 + JSON data)',
        );
        apiConfig = _parseApiChoice(apiChoice);
        if (apiChoice.startsWith('Custom')) {
          apiConfig = await _promptForCustomApiConfig(prompter, logger);
        }
      }

      // AI governance scaffolding
      logger.info('');
      includeAiGovernance = await prompter.confirm(
        '🧠 Scaffold AI governance files (.github + .cursor)?',
        defaultValue: true,
      );
      aiGovernanceLevel = AIGovernanceLevel.full;
      if (includeAiGovernance) {
        final levelChoice = await prompter.choose(
          '📁 Choose AI governance scaffold depth',
          ['minimal', 'standard', 'full'],
          defaultValue: 'full',
        );
        aiGovernanceLevel = AIGovernanceLevel.parse(levelChoice);
        final aiCiModeChoice = await prompter.choose(
          '🧪 Choose AI governance CI mode',
          ['advisory', 'mixed', 'blocking'],
          defaultValue: 'advisory',
        );
        aiCiMode = AICiMode.parse(aiCiModeChoice);
        aiOwner = await prompter.prompt(
          '👤 CODEOWNERS handle',
          defaultValue: '@your-github-handle',
        );
      }
    }

    // Build config
    final config = BlueprintConfig(
      appName: appName,
      stateManagement: stateMgmt,
      platforms: targetPlatforms,
      ciProvider: ciProvider,
      includeTheme: features['theme']!,
      includeLocalization: features['localization']!,
      includeEnv: features['env']!,
      includeApi: features['api']!,
      includeTests: features['tests']!,
      includeHive: features['hive']!,
      includePagination: features['pagination']!,
      includeAnalytics: features['analytics']!,
      analyticsProvider: analyticsProvider,
      apiConfig: apiConfig,
      includeWebSocket: features['websocket']!,
      includePushNotifications: features['push_notifications']!,
      includeMedia: features['media']!,
      includeMaps: features['maps']!,
      includeSocialAuth: features['social_auth']!,
      includeThemeMode: features['theme_mode']!,
      includeAccessibility: features['accessibility']!,
      graphqlClient: graphqlClient,
      routingStrategy: stateMgmt == StateManagement.getx
          ? RoutingStrategy.getx
          : RoutingStrategy.navigator,
      includeAiGovernance: includeAiGovernance,
      aiGovernanceLevel: aiGovernanceLevel,
      aiCiMode: aiCiMode,
      aiOwner: aiOwner,
    );

    return _finalizeWizardGeneration(
      config,
      args,
      context,
      skipPrompts: skipPrompts,
      skipFlutterBootstrap: skipFlutterBootstrap,
      showAdvancedPrompts: isCustomMode,
    );
  }

  Future<Result<CommandResult, CommandError>> _finalizeWizardGeneration(
    BlueprintConfig config,
    ArgResults args,
    CommandContext context, {
    required bool skipPrompts,
    required bool skipFlutterBootstrap,
    required bool showAdvancedPrompts,
  }) async {
    final logger = context.logger;
    final prompter = context.prompter;

    _printConfigSummary(logger, config);

    if (showAdvancedPrompts) {
      final wantPreview = await prompter.confirm(
        '🏗️  Show project structure preview?',
        defaultValue: false,
      );
      if (wantPreview) {
        ProjectPreview(logger: logger).show(config);
      }

      final fetchLatest = await prompter.confirm(
        '🔍 Fetch latest dependency versions?',
        defaultValue: false,
      );
      if (fetchLatest) {
        await _fetchLatestDeps(config, logger);
      }
    }

    final validationErrors = config.validate();
    if (validationErrors.isNotEmpty) {
      return Result.failure(
        CommandError(
          'Validation failed:\n${validationErrors.join('\n')}',
          command: name,
        ),
      );
    }

    if (!skipPrompts) {
      logger.info('');
      final confirmed = await prompter.confirm(
        '🚀 Ready to generate your app?',
        defaultValue: true,
      );
      if (!confirmed) {
        return const Result.success(
          CommandResult.ok('Cancelled. No files were created.'),
        );
      }
    }

    final outputRoot = _resolveOutputRoot(args, context);
    final targetPath = p.join(outputRoot, config.appName);
    final overwrite = args['force'] as bool;
    final generator = _resolveGenerator(skipFlutterBootstrap);
    final genResult = await generator.generate(
      config,
      targetPath,
      overwrite: overwrite,
    );
    if (genResult.isFailure) {
      return Result.failure(
        CommandError(
          'Project generation failed: ${genResult.errorOrNull}',
          command: name,
          cause: genResult.errorOrNull,
        ),
      );
    }

    logger.success(
      '✅ Generated ${genResult.valueOrNull!.filesGenerated} files',
    );

    return const Result.success(CommandResult.ok('Project created'));
  }

  ProjectGenerator _resolveGenerator(bool skipFlutterBootstrap) {
    if (_injectedGenerator != null) {
      return _injectedGenerator;
    }
    return ProjectGenerator(runFlutterBootstrap: !skipFlutterBootstrap);
  }

  String _resolveOutputRoot(ArgResults args, CommandContext context) {
    final outputArg = (args['output'] as String?)?.trim();
    if (outputArg == null || outputArg.isEmpty) {
      return context.workingDirectory;
    }
    return InputValidator.validateTargetDirectory(outputArg);
  }

  Future<BlueprintConfig> _gatherConfig(
    ArgResults results,
    String appName,
    CommandContext context,
  ) async {
    final fromConfig = results['from-config'] as String?;
    if (fromConfig != null) {
      final repository = ConfigRepository(logger: context.logger);
      final sharedConfig = await repository.load(fromConfig);
      context.logger.info('✅ Loaded configuration: ${sharedConfig.name}');

      final includeAiGovernanceArg = results['with-ai-governance'] as bool?;
      final aiGovernanceLevelArg = results['ai-governance-level'] as String?;
      final aiCiModeArg = results['ai-ci-mode'] as String?;
      final aiOwnerArg = results['ai-owner'] as String?;
      final routerArg = results['router'] as String?;
      final flavorsArg = results['flavors'] as bool?;

      return sharedConfig.toBlueprintConfig(appName).copyWith(
            routingStrategy:
                routerArg != null ? RoutingStrategy.parse(routerArg) : null,
            includeFlavors: flavorsArg,
            includeAiGovernance: includeAiGovernanceArg,
            aiGovernanceLevel: aiGovernanceLevelArg != null
                ? AIGovernanceLevel.parse(aiGovernanceLevelArg)
                : null,
            aiCiMode: aiCiModeArg != null ? AICiMode.parse(aiCiModeArg) : null,
            aiOwner: aiOwnerArg,
          );
    }

    if (appName.isEmpty) {
      while (true) {
        appName = await context.prompter.prompt(
          'Enter app name',
          defaultValue: 'my_app',
        );
        try {
          appName = InputValidator.validatePackageName(
            appName,
            fieldName: 'app name',
          );
          break;
        } on ArgumentError catch (e) {
          context.logger.error('❌ ${e.message}');
        }
      }
    }

    final preset = results['preset'] as String?;
    final stateArg = results['state'] as String?;
    final ciArg = results['ci'] as String?;
    final platformsArg = results['platforms'] as String?;
    final analyticsArg = results['analytics'] as String?;
    final graphqlArg = results['graphql-client'] as String? ?? 'none';
    final routerArg = results['router'] as String?;

    // Apply preset baselines so developers can scaffold in one short command
    // (`--preset quick|standard|enterprise`) while still overriding any flag.
    final isQuickPreset = preset == 'quick';
    final isStandardPreset = preset == 'standard';
    final isEnterprisePreset = preset == 'enterprise';

    final stateMgmt = stateArg != null
        ? StateManagement.parse(stateArg)
        : (isQuickPreset || isEnterprisePreset
            ? StateManagement.riverpod
            : StateManagement.provider);

    final ciProvider = ciArg != null
        ? CIProvider.parse(ciArg)
        : (isEnterprisePreset ? CIProvider.github : CIProvider.none);

    final targetPlatforms = platformsArg != null
        ? TargetPlatform.parseMultiple(platformsArg)
        : (isEnterprisePreset
            ? const [TargetPlatform.mobile, TargetPlatform.web]
            : const [TargetPlatform.mobile]);

    final bool includeAnalytics;
    final AnalyticsProvider analyticsProvider;
    if (analyticsArg != null && analyticsArg != 'none') {
      includeAnalytics = true;
      analyticsProvider = AnalyticsProvider.parse(analyticsArg);
    } else {
      includeAnalytics = false;
      analyticsProvider = AnalyticsProvider.none;
    }

    final graphqlClient = GraphqlClient.parse(graphqlArg);
    final routingStrategy = routerArg != null
        ? RoutingStrategy.parse(routerArg)
        : (stateMgmt == StateManagement.getx
            ? RoutingStrategy.getx
            : RoutingStrategy.navigator);
    final includeFlavors = _resolveBool(results, 'flavors', isEnterprisePreset);
    final includeAiGovernance =
        _resolveBool(results, 'with-ai-governance', true);
    final aiGovernanceLevelArg = results['ai-governance-level'] as String?;
    final aiCiModeArg = results['ai-ci-mode'] as String?;
    final defaultGovLevel = isQuickPreset
        ? AIGovernanceLevel.minimal
        : isStandardPreset
            ? AIGovernanceLevel.standard
            : AIGovernanceLevel.full;
    final aiGovernanceLevel = aiGovernanceLevelArg != null
        ? AIGovernanceLevel.parse(aiGovernanceLevelArg)
        : defaultGovLevel;
    final aiCiMode =
        aiCiModeArg != null ? AICiMode.parse(aiCiModeArg) : AICiMode.advisory;
    final aiOwner = (results['ai-owner'] as String?)?.trim().isNotEmpty == true
        ? (results['ai-owner'] as String).trim()
        : '@your-github-handle';

    return BlueprintConfig(
      appName: appName,
      platforms: targetPlatforms,
      stateManagement: stateMgmt,
      ciProvider: ciProvider,
      includeTheme: _resolveBool(results, 'theme', true),
      includeLocalization: _resolveBool(
        results,
        'localization',
        isStandardPreset || isEnterprisePreset,
      ),
      includeEnv: _resolveBool(results, 'env', true),
      includeApi: _resolveBool(results, 'api', true),
      includeTests: _resolveBool(results, 'tests', true),
      includeHive: _resolveBool(results, 'hive', isEnterprisePreset),
      includePagination:
          _resolveBool(results, 'pagination', isEnterprisePreset),
      includeAnalytics: includeAnalytics,
      analyticsProvider: analyticsProvider,
      includeWebSocket: _resolveBool(results, 'websocket', false),
      includePushNotifications:
          _resolveBool(results, 'push-notifications', false),
      includeMedia: _resolveBool(results, 'media', false),
      includeMaps: _resolveBool(results, 'maps', false),
      includeSocialAuth: _resolveBool(results, 'social-auth', false),
      includeThemeMode: _resolveBool(results, 'theme-mode', false),
      includeAccessibility: _resolveBool(results, 'a11y', isEnterprisePreset),
      graphqlClient: graphqlClient,
      routingStrategy: routingStrategy,
      includeFlavors: includeFlavors,
      includeAiGovernance: includeAiGovernance,
      aiGovernanceLevel: aiGovernanceLevel,
      aiCiMode: aiCiMode,
      aiOwner: aiOwner,
    );
  }

  bool _resolveBool(ArgResults results, String flagName, bool defaultValue) {
    final value = results[flagName] as bool?;
    return value ?? defaultValue;
  }

  void _printConfigSummary(
    Logger logger,
    BlueprintConfig config,
  ) {
    logger.info('');
    logger.info('📋 Configuration Summary:');
    logger.info('   App name: ${config.appName}');
    logger.info(
      '   Platforms: ${config.platforms.map((p) => p.label).join(', ')}',
    );
    logger.info('   State management: ${config.stateManagement.label}');
    logger.info('   Routing: ${config.routingStrategy.label}');
    logger.info('   GraphQL: ${config.graphqlClient.label}');
    logger.info('   CI/CD: ${config.ciProvider.label}');
    _printFeatureFlag(logger, 'Multi-flavors', config.includeFlavors);
    _printFeatureFlag(logger, 'Theme', config.includeTheme);
    _printFeatureFlag(logger, 'Localization', config.includeLocalization);
    _printFeatureFlag(logger, 'Environment', config.includeEnv);
    _printFeatureFlag(logger, 'REST API client', config.includeApi);
    _printFeatureFlag(logger, 'Tests', config.includeTests);
    _printFeatureFlag(logger, 'Hive caching', config.includeHive);
    _printFeatureFlag(logger, 'Pagination', config.includePagination);
    if (config.includeAnalytics) {
      logger.info(
        '   Analytics: ✅ (${config.analyticsProvider.label})',
      );
    } else {
      _printFeatureFlag(logger, 'Analytics', false);
    }
    _printFeatureFlag(logger, 'WebSocket', config.includeWebSocket);
    _printFeatureFlag(
      logger,
      'Push Notifications',
      config.includePushNotifications,
    );
    _printFeatureFlag(logger, 'Image Picker/Camera', config.includeMedia);
    _printFeatureFlag(logger, 'Maps', config.includeMaps);
    _printFeatureFlag(logger, 'Social Auth', config.includeSocialAuth);
    _printFeatureFlag(logger, 'Theme Mode Detection', config.includeThemeMode);
    _printFeatureFlag(logger, 'Accessibility', config.includeAccessibility);
    if (config.includeAiGovernance) {
      logger.info(
        '   AI governance: ✅ (${config.aiGovernanceLevel.label}, CI: ${config.aiCiMode.label}, owner: ${config.aiOwner})',
      );
    } else {
      _printFeatureFlag(logger, 'AI governance scaffolding', false);
    }
    logger.info('');
  }

  void _printFeatureFlag(Logger logger, String name, bool enabled) {
    logger.info('   $name: ${enabled ? '✅' : '❌'}');
  }

  List<TargetPlatform> _parsePlatformSelections(List<String> selections) {
    final platforms = <TargetPlatform>[];
    if (selections.any((s) => s.contains('Mobile'))) {
      platforms.add(TargetPlatform.mobile);
    }
    if (selections.any((s) => s.contains('Web'))) {
      platforms.add(TargetPlatform.web);
    }
    if (selections.any((s) => s.contains('Desktop'))) {
      platforms.add(TargetPlatform.desktop);
    }
    if (platforms.isEmpty) platforms.add(TargetPlatform.mobile);
    return platforms;
  }

  Map<String, bool> _parseFeatureSelections(List<String> selections) {
    return {
      'theme': selections.any((f) => f.contains('Theme system')),
      'localization': selections.any((f) => f.contains('Localization')),
      'env': selections.any((f) => f.contains('Environment')),
      'api': selections
          .any((f) => f.contains('REST API') || f.contains('API client')),
      'tests': selections.any((f) => f.contains('Test')),
      'hive': selections.any((f) => f.contains('Hive')),
      'pagination': selections.any((f) => f.contains('Pagination')),
      'analytics': selections.any((f) => f.contains('Analytics')),
      'websocket': selections.any((f) => f.contains('WebSocket')),
      'push_notifications':
          selections.any((f) => f.contains('Push Notifications')),
      'media': selections.any((f) => f.contains('Image Picker')),
      'maps': selections.any((f) => f.contains('Maps Integration')),
      'social_auth': selections.any((f) => f.contains('Social Auth')),
      'theme_mode': selections.any((f) => f.contains('Dark/Light Mode')),
      'accessibility': selections.any((f) => f.contains('Accessibility')),
    };
  }

  ApiConfig _parseApiChoice(String choice) {
    if (choice.startsWith('Modern')) return ApiConfig.modern;
    if (choice.startsWith('Legacy .NET')) return ApiConfig.legacyDotNet;
    if (choice.startsWith('Laravel')) return ApiConfig.laravel;
    if (choice.startsWith('Django')) return ApiConfig.django;
    return ApiConfig.modern;
  }

  Future<ApiConfig> _promptForCustomApiConfig(
    dynamic prompter,
    Logger logger,
  ) async {
    logger.info('');
    logger.info('📝 Custom API Configuration:');
    logger.info('');

    final successKey = await prompter.prompt(
      'Success key (leave empty for none)',
      defaultValue: '',
    ) as String;

    dynamic successValue = true;
    if (successKey.isNotEmpty) {
      final successValueStr = await prompter.prompt(
        'Success value (e.g., "true", "200")',
        defaultValue: 'true',
      ) as String;
      if (successValueStr == 'true') {
        successValue = true;
      } else if (successValueStr == 'false') {
        successValue = false;
      } else if (int.tryParse(successValueStr) != null) {
        successValue = int.parse(successValueStr);
      } else {
        successValue = successValueStr;
      }
    }

    final dataKey = await prompter.prompt(
      'Data key',
      defaultValue: 'data',
    ) as String;
    final nestedDataPath = await prompter.prompt(
      'Nested data path (leave empty if none)',
      defaultValue: '',
    ) as String;
    final errorMessagePath = await prompter.prompt(
      'Error message path',
      defaultValue: 'message',
    ) as String;
    final errorCodePath = await prompter.prompt(
      'Error code path',
      defaultValue: 'code',
    ) as String;

    final tokenSourceChoice = await prompter.choose(
      'Where are auth tokens returned?',
      ['Response body', 'Response headers'],
      defaultValue: 'Response body',
    ) as String;
    final tokenSource = tokenSourceChoice.contains('body')
        ? TokenSource.body
        : TokenSource.header;

    final accessTokenPath = await prompter.prompt(
      'Access token path',
      defaultValue: 'data.accessToken',
    ) as String;
    final refreshTokenPath = await prompter.prompt(
      'Refresh token path (leave empty if none)',
      defaultValue: 'data.refreshToken',
    ) as String;
    final authHeaderName = await prompter.prompt(
      'Auth header name',
      defaultValue: 'Authorization',
    ) as String;
    final authHeaderPrefix = await prompter.prompt(
      'Auth header prefix',
      defaultValue: 'Bearer ',
    ) as String;

    return ApiConfig(
      successKey: successKey,
      successValue: successValue,
      dataKey: dataKey,
      nestedDataPath: nestedDataPath.isEmpty ? null : nestedDataPath,
      errorMessagePath: errorMessagePath,
      errorCodePath: errorCodePath,
      tokenSource: tokenSource,
      accessTokenPath: accessTokenPath,
      refreshTokenPath: refreshTokenPath.isEmpty ? null : refreshTokenPath,
      authHeaderName: authHeaderName,
      authHeaderPrefix: authHeaderPrefix,
    );
  }

  Future<void> _fetchLatestDeps(BlueprintConfig config, Logger logger) async {
    logger.info('');
    final depManager = DependencyManager(logger: logger);
    try {
      await depManager.getRecommendedDependencies(
        stateManagement: config.stateManagement.label,
        includeApi: config.includeApi,
        includeLocalization: config.includeLocalization,
        includeHive: config.includeHive,
        includeAnalytics: config.includeAnalytics,
        analyticsProvider: config.analyticsProvider.label,
      );
    } finally {
      depManager.close();
    }
  }
}
