import 'dart:io';

import 'package:path/path.dart' as p;

import '../config/blueprint_config.dart';
import '../generator/feature_templates/data_layer_template.dart';
import '../generator/feature_templates/domain_layer_template.dart';
import '../generator/feature_templates/presentation_layer_template.dart';
import '../utils/io_utils.dart';
import '../utils/logger.dart';
import '../utils/string_extensions.dart';
import 'json_model_generator.dart';

/// Generates feature scaffolding in existing blueprint projects.
class FeatureGenerator {
  FeatureGenerator({
    IoUtils? ioUtils,
    Logger? logger,
  })  : _ioUtils = ioUtils ?? const IoUtils(),
        _logger = logger ?? Logger();

  final IoUtils _ioUtils;
  final Logger _logger;

  Future<void> generate({
    required String featureName,
    required BlueprintConfig config,
    required String targetPath,
    required bool includeData,
    required bool includeDomain,
    required bool includePresentation,
    required bool includeApi,
    bool updateRouter = true,
    bool? includeTests,
    String? modelJsonPath,
    bool useFreezed = false,
  }) async {
    _logger.info('🔨 Generating feature structure...');

    final featurePath = p.join(targetPath, 'lib', 'features', featureName);
    final shouldIncludeTests = includeTests ?? config.includeTests;
    JsonModelSchema? modelSchema;
    if (modelJsonPath != null && modelJsonPath.trim().isNotEmpty) {
      modelSchema = await JsonModelGenerator.parseFile(
        modelJsonPath.trim(),
        workingDirectory: targetPath,
      );
      _logger.info(
        '🧬 Inferred ${modelSchema.fields.length} typed fields from $modelJsonPath',
      );
    }

    var fileCount = 0;

    // Generate data layer
    if (includeData) {
      fileCount += await _generateDataLayer(
        featureName: featureName,
        featurePath: featurePath,
        rootPath: targetPath,
        config: config,
        includeApi: includeApi,
        modelSchema: modelSchema,
        useFreezed: useFreezed,
      );
    }

    // Generate domain layer
    if (includeDomain) {
      fileCount += await _generateDomainLayer(
        featureName: featureName,
        featurePath: featurePath,
        rootPath: targetPath,
        config: config,
        modelSchema: modelSchema,
      );
    }

    // Generate presentation layer
    if (includePresentation) {
      fileCount += await _generatePresentationLayer(
        featureName: featureName,
        featurePath: featurePath,
        rootPath: targetPath,
        config: config,
        includeData: includeData,
        includeDomain: includeDomain,
        includeApi: includeApi,
        modelSchema: modelSchema,
      );
    }

    // Generate matching unit tests for the feature when enabled
    if (shouldIncludeTests && (includeData || includeDomain)) {
      fileCount += await _generateFeatureTests(
        featureName: featureName,
        rootPath: targetPath,
        config: config,
        includeData: includeData,
        includeDomain: includeDomain,
        modelSchema: modelSchema,
      );
    }

    _logger.success('Generated $fileCount files');

    // Update router if presentation layer was generated and updateRouter is true
    if (includePresentation && updateRouter) {
      await _updateRouter(
        featureName: featureName,
        targetPath: targetPath,
        config: config,
      );
    } else if (includePresentation && !updateRouter) {
      _logger.info('ℹ️  Router update skipped (--no-router flag)');
      _logger.info('   Manually add route to app_router.dart if needed');
    }
  }

  Future<int> _generateDataLayer({
    required String featureName,
    required String featurePath,
    required String rootPath,
    required BlueprintConfig config,
    required bool includeApi,
    JsonModelSchema? modelSchema,
    bool useFreezed = false,
  }) async {
    final templates = DataLayerTemplate.generate(
      featureName: featureName,
      includeApi: includeApi,
      apiConfig: config.apiConfig,
      modelSchema: modelSchema,
      useFreezed: useFreezed,
    );

    final operations = templates.map((template) {
      final relativePath = p.join(
        p.relative(featurePath, from: rootPath),
        template.relativePath,
      );
      return FileWriteOperation(
        relativePath: relativePath,
        content: template.content,
      );
    }).toList();

    final result = await _ioUtils.writeFilesParallel(rootPath, operations);
    return result.successful;
  }

  Future<int> _generateDomainLayer({
    required String featureName,
    required String featurePath,
    required String rootPath,
    required BlueprintConfig config,
    JsonModelSchema? modelSchema,
  }) async {
    final templates = DomainLayerTemplate.generate(
      featureName: featureName,
      modelSchema: modelSchema,
    );

    final operations = templates.map((template) {
      final relativePath = p.join(
        p.relative(featurePath, from: rootPath),
        template.relativePath,
      );
      return FileWriteOperation(
        relativePath: relativePath,
        content: template.content,
      );
    }).toList();

    final result = await _ioUtils.writeFilesParallel(rootPath, operations);
    return result.successful;
  }

  Future<int> _generatePresentationLayer({
    required String featureName,
    required String featurePath,
    required String rootPath,
    required BlueprintConfig config,
    required bool includeData,
    required bool includeDomain,
    required bool includeApi,
    JsonModelSchema? modelSchema,
  }) async {
    final templates = PresentationLayerTemplate.generate(
      featureName: featureName,
      stateManagement: config.stateManagement,
      includeData: includeData,
      includeDomain: includeDomain,
      includeApi: includeApi,
      modelSchema: modelSchema,
    );

    final operations = templates.map((template) {
      final relativePath = p.join(
        p.relative(featurePath, from: rootPath),
        template.relativePath,
      );
      return FileWriteOperation(
        relativePath: relativePath,
        content: template.content,
      );
    }).toList();

    final result = await _ioUtils.writeFilesParallel(rootPath, operations);
    return result.successful;
  }

  Future<int> _generateFeatureTests({
    required String featureName,
    required String rootPath,
    required BlueprintConfig config,
    required bool includeData,
    required bool includeDomain,
    JsonModelSchema? modelSchema,
  }) async {
    final pascalName = featureName.toPascalCase();
    final operations = <FileWriteOperation>[];

    if (includeData) {
      operations.add(
        FileWriteOperation(
          relativePath: p.join(
            'test',
            'features',
            featureName,
            'data',
            'models',
            '${featureName}_model_test.dart',
          ),
          content: _buildModelUnitTest(
            appName: config.appName,
            featureName: featureName,
            pascalName: pascalName,
            modelSchema: modelSchema,
          ),
        ),
      );
    }

    if (includeDomain) {
      operations.add(
        FileWriteOperation(
          relativePath: p.join(
            'test',
            'features',
            featureName,
            'domain',
            'usecases',
            'get_${featureName}_list_test.dart',
          ),
          content: _buildUseCaseUnitTest(
            appName: config.appName,
            featureName: featureName,
            pascalName: pascalName,
            modelSchema: modelSchema,
          ),
        ),
      );
    }

    if (operations.isEmpty) return 0;
    final result = await _ioUtils.writeFilesParallel(rootPath, operations);
    return result.successful;
  }

  String _buildModelUnitTest({
    required String appName,
    required String featureName,
    required String pascalName,
    JsonModelSchema? modelSchema,
  }) {
    final jsonMapEntries = modelSchema != null
        ? modelSchema.fields
            .map((f) => "      '${f.jsonKey}': ${f.sampleJsonLiteral},")
            .join('\n')
        : "      'id': '1',\n      'name': 'Sample $pascalName',";
    final fieldAssertions = modelSchema != null
        ? modelSchema.fields
            .map(
              (f) =>
                  '      expect(model.${f.dartName}, ${f.sampleValueLiteral});',
            )
            .join('\n')
        : "      expect(model.id, '1');\n      expect(model.name, 'Sample $pascalName');";
    final roundTripKey =
        modelSchema != null ? modelSchema.fields.first.jsonKey : 'id';
    final roundTripVal = modelSchema != null
        ? modelSchema.fields.first.sampleJsonLiteral
        : "'1'";

    return '''
import 'package:flutter_test/flutter_test.dart';
import 'package:$appName/features/$featureName/data/models/${featureName}_model.dart';

void main() {
  group('${pascalName}Model', () {
    final sampleJson = <String, dynamic>{
$jsonMapEntries
    };

    test('fromJson parses typed fields accurately', () {
      final model = ${pascalName}Model.fromJson(sampleJson);
$fieldAssertions
    });

    test('toJson serializes back to expected keys', () {
      final model = ${pascalName}Model.fromJson(sampleJson);
      final encoded = model.toJson();
      expect(encoded['$roundTripKey'], $roundTripVal);
    });
  });
}
''';
  }

  String _buildUseCaseUnitTest({
    required String appName,
    required String featureName,
    required String pascalName,
    JsonModelSchema? modelSchema,
  }) {
    final entityArgs = modelSchema != null
        ? modelSchema.fields
            .map((f) => '        ${f.dartName}: ${f.sampleValueLiteral},')
            .join('\n')
        : "        id: '1',\n        name: 'Sample $pascalName',";

    return '''
import 'package:flutter_test/flutter_test.dart';
import 'package:$appName/features/$featureName/domain/entities/${featureName}_entity.dart';
import 'package:$appName/features/$featureName/domain/repositories/${featureName}_repository.dart';
import 'package:$appName/features/$featureName/domain/usecases/get_${featureName}_list.dart';

class _Fake${pascalName}Repository implements ${pascalName}Repository {
  _Fake${pascalName}Repository(this.seed);

  final List<${pascalName}Entity> seed;

  @override
  Future<List<${pascalName}Entity>> getAll() async => seed;

  @override
  Future<${pascalName}Entity> getById(String id) async => seed.first;

  @override
  Future<${pascalName}Entity> create(${pascalName}Entity entity) async => entity;

  @override
  Future<${pascalName}Entity> update(
    String id,
    ${pascalName}Entity entity,
  ) async =>
      entity;

  @override
  Future<void> delete(String id) async {}
}

void main() {
  test('Get${pascalName}List returns repository entities', () async {
    const sample = ${pascalName}Entity(
$entityArgs
    );
    final useCase = Get${pascalName}List(
      _Fake${pascalName}Repository(const [sample]),
    );

    final result = await useCase();

    expect(result, const [sample]);
  });
}
''';
  }

  Future<void> _updateRouter({
    required String featureName,
    required String targetPath,
    required BlueprintConfig config,
  }) async {
    // GetX projects use app_pages.dart unless explicitly configured for go_router
    if (config.stateManagement == StateManagement.getx &&
        config.routingStrategy != RoutingStrategy.goRouter) {
      await _updateGetxRouter(featureName: featureName, targetPath: targetPath);
      return;
    }

    final routerFile = File(
      p.join(targetPath, 'lib', 'core', 'routing', 'app_router.dart'),
    );
    if (await routerFile.exists()) {
      final routerContent = await routerFile.readAsString();
      if (config.routingStrategy == RoutingStrategy.goRouter ||
          routerContent.contains('GoRouter(')) {
        await _updateGoRouter(featureName: featureName, targetPath: targetPath);
        return;
      }
    }

    await _updateNavigatorRouter(
      featureName: featureName,
      targetPath: targetPath,
    );
  }

  Future<void> _updateGoRouter({
    required String featureName,
    required String targetPath,
  }) async {
    final routerPath = p.join(
      targetPath,
      'lib',
      'core',
      'routing',
      'app_router.dart',
    );
    final routerFile = File(routerPath);
    if (!await routerFile.exists()) {
      _logger.warning('⚠️  app_router.dart not found. Skipping router update.');
      return;
    }

    final content = await routerFile.readAsString();
    final routeConstName = featureName.toCamelCase();
    final pascalName = featureName.toPascalCase();

    if (content.contains("'$featureName'") ||
        content.contains("'/$featureName'") ||
        content.contains('RouteNames.$routeConstName')) {
      _logger.info('ℹ️  Route already exists in app_router.dart');
      return;
    }

    // Update route_names.dart if present so routes remain strongly typed.
    final routeNamesFile = File(
      p.join(targetPath, 'lib', 'core', 'routing', 'route_names.dart'),
    );
    final usesRouteNames = await routeNamesFile.exists();
    if (usesRouteNames) {
      final namesContent = await routeNamesFile.readAsString();
      if (!namesContent.contains('static const String $routeConstName')) {
        final closeIdx = namesContent.lastIndexOf('}');
        if (closeIdx != -1) {
          final updatedNames = '${namesContent.substring(0, closeIdx)}'
              "  static const String $routeConstName = '/$featureName';\n"
              '${namesContent.substring(closeIdx)}';
          await routeNamesFile.writeAsString(updatedNames);
        }
      }
    }

    final importLine =
        "import '../../features/$featureName/presentation/pages/${featureName}_page.dart';";
    var updatedContent = content;
    final lastImportIndex = updatedContent.lastIndexOf("import '");
    if (lastImportIndex != -1) {
      final endOfImport = updatedContent.indexOf(';', lastImportIndex);
      if (endOfImport != -1) {
        updatedContent = '${updatedContent.substring(0, endOfImport + 1)}'
            '\n$importLine'
            '${updatedContent.substring(endOfImport + 1)}';
      }
    }

    final routeValue =
        usesRouteNames ? 'RouteNames.$routeConstName' : "'/$featureName'";
    final constDecl = '  static const String $routeConstName = $routeValue;';
    final homeConstIdx = updatedContent.indexOf('static const String home');
    if (homeConstIdx != -1) {
      final endOfHomeConst = updatedContent.indexOf(';', homeConstIdx);
      if (endOfHomeConst != -1) {
        updatedContent = '${updatedContent.substring(0, endOfHomeConst + 1)}'
            '\n$constDecl'
            '${updatedContent.substring(endOfHomeConst + 1)}';
      }
    }

    final goRouteEntry = '''
      GoRoute(
        path: $routeValue,
        name: '$featureName',
        builder: (context, state) => const ${pascalName}Page(),
      ),''';

    final errorBuilderIdx = updatedContent.indexOf('errorBuilder:');
    final searchEnd =
        errorBuilderIdx != -1 ? errorBuilderIdx : updatedContent.length;
    final closingRoutesIdx = updatedContent.lastIndexOf('],', searchEnd);
    if (closingRoutesIdx != -1) {
      updatedContent = '${updatedContent.substring(0, closingRoutesIdx)}'
          '$goRouteEntry\n    '
          '${updatedContent.substring(closingRoutesIdx)}';
    }

    await routerFile.writeAsString(updatedContent);
    _logger.success('✅ Updated GoRouter in app_router.dart with new GoRoute');
  }

  Future<void> _updateNavigatorRouter({
    required String featureName,
    required String targetPath,
  }) async {
    final routerPath = p.join(
      targetPath,
      'lib',
      'core',
      'routing',
      'app_router.dart',
    );

    final routerFile = File(routerPath);
    if (!await routerFile.exists()) {
      _logger.warning('⚠️  app_router.dart not found. Skipping router update.');
      _logger.info('   Please manually add your route to the router.');
      return;
    }

    final content = await routerFile.readAsString();

    // Check if route already exists using the actual generated path or constant
    // so re-running `add feature` stays idempotent.
    final routeConstName = featureName.toCamelCase();
    if (content.contains("'/$featureName'") ||
        content.contains('RouteNames.$routeConstName')) {
      _logger.info('ℹ️  Route already exists in app_router.dart');
      return;
    }

    // Add import after the last existing import directive
    final importLine =
        "import '../../features/$featureName/presentation/pages/${featureName}_page.dart';";
    String updatedContent = content;

    final lastImportIndex = content.lastIndexOf("import '");
    if (lastImportIndex != -1) {
      final endOfImport = content.indexOf(';', lastImportIndex);
      if (endOfImport != -1) {
        updatedContent = '${content.substring(0, endOfImport + 1)}'
            '\n$importLine'
            '${content.substring(endOfImport + 1)}';
      }
    }

    // Add route to RouteNames class
    final routeNameConstant =
        "  static const String ${featureName.toCamelCase()} = '/$featureName';";
    final routeNamesMatch =
        RegExp(r'class RouteNames\s*{([^}]+)}').firstMatch(updatedContent);
    if (routeNamesMatch != null) {
      final classEnd = routeNamesMatch.end - 1; // Before closing brace
      updatedContent = '${updatedContent.substring(0, classEnd)}'
          '\n$routeNameConstant\n'
          '${updatedContent.substring(classEnd)}';
    }

    // Add route to routes method
    final routeCase = '''
    case RouteNames.${featureName.toCamelCase()}:
      return MaterialPageRoute(
        builder: (_) => const ${featureName.toPascalCase()}Page(),
        settings: settings,
      );''';

    final defaultCaseIndex = updatedContent.lastIndexOf('default:');
    if (defaultCaseIndex != -1) {
      updatedContent = '${updatedContent.substring(0, defaultCaseIndex)}'
          '$routeCase\n    '
          '${updatedContent.substring(defaultCaseIndex)}';
    }

    await routerFile.writeAsString(updatedContent);
    _logger.success('✅ Updated app_router.dart with new route');
  }

  Future<void> _updateGetxRouter({
    required String featureName,
    required String targetPath,
  }) async {
    final pagesPath = p.join(
      targetPath,
      'lib',
      'core',
      'routing',
      'app_pages.dart',
    );

    final pagesFile = File(pagesPath);
    if (!await pagesFile.exists()) {
      _logger.warning(
        '⚠️  app_pages.dart not found. Skipping GetX router update.',
      );
      _logger.info(
        '   Manually add a GetPage entry for /$featureName in app_pages.dart.',
      );
      return;
    }

    final content = await pagesFile.readAsString();
    final pascalName = featureName.toPascalCase();

    // Check if route is already registered
    if (content.contains("'/$featureName'")) {
      _logger.info('ℹ️  Route /$featureName already exists in app_pages.dart');
      return;
    }

    // Add imports
    final pageImport =
        "import '../../features/$featureName/presentation/pages/${featureName}_page.dart';";
    final bindingImport =
        "import '../../features/$featureName/presentation/bindings/${featureName}_binding.dart';";

    String updatedContent = content;

    final lastImportIndex = content.lastIndexOf("import '");
    if (lastImportIndex != -1) {
      final endOfImport = content.indexOf(';', lastImportIndex);
      if (endOfImport != -1) {
        updatedContent = '${content.substring(0, endOfImport + 1)}'
            '\n$pageImport\n$bindingImport'
            '${content.substring(endOfImport + 1)}';
      }
    }

    // Add static route constant to Routes class
    final routeConst =
        "  static const String ${featureName.toCamelCase()} = '/$featureName';";
    final routesClassMatch =
        RegExp(r'class Routes\s*\{([^}]+)\}').firstMatch(updatedContent);
    if (routesClassMatch != null) {
      final classEnd = routesClassMatch.end - 1;
      updatedContent = '${updatedContent.substring(0, classEnd)}'
          '\n$routeConst\n'
          '${updatedContent.substring(classEnd)}';
    }

    // Add GetPage entry
    final getPageEntry = '''
    GetPage(
      name: Routes.${featureName.toCamelCase()},
      page: () => const ${pascalName}Page(),
      binding: ${pascalName}Binding(),
    ),''';

    // Insert before the last ]; in the routes list
    final lastBracket = updatedContent.lastIndexOf('];');
    if (lastBracket != -1) {
      updatedContent = '${updatedContent.substring(0, lastBracket)}'
          '$getPageEntry\n  '
          '${updatedContent.substring(lastBracket)}';
    }

    await pagesFile.writeAsString(updatedContent);
    _logger.success('✅ Updated app_pages.dart with new GetPage route');
  }
}

/// Represents a generated file template.
class FileTemplate {
  const FileTemplate({
    required this.relativePath,
    required this.content,
  });

  final String relativePath;
  final String content;
}
