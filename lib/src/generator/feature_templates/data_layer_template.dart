import '../../config/api_config.dart';
import '../../generator/feature_generator.dart';
import '../../generator/json_model_generator.dart';
import '../../utils/string_extensions.dart';

/// Generates data layer files (repositories, models, data sources).
class DataLayerTemplate {
  static List<FileTemplate> generate({
    required String featureName,
    required bool includeApi,
    ApiConfig? apiConfig,
    JsonModelSchema? modelSchema,
    bool useFreezed = false,
  }) {
    final templates = <FileTemplate>[];
    final pascalName = featureName.toPascalCase();
    final resolvedApiConfig = apiConfig ?? ApiConfig.modern;

    // Models
    templates.add(FileTemplate(
      relativePath: 'data/models/${featureName}_model.dart',
      content: modelSchema != null
          ? JsonModelGenerator.renderModel(
              featureName,
              pascalName,
              modelSchema,
              useFreezed: useFreezed,
            )
          : _modelTemplate(featureName, pascalName),
    ));

    // Data sources
    if (includeApi) {
      templates.add(FileTemplate(
        relativePath: 'data/datasources/${featureName}_remote_data_source.dart',
        content: _remoteDataSourceTemplate(
          featureName,
          pascalName,
          resolvedApiConfig,
        ),
      ));
    }

    templates.add(FileTemplate(
      relativePath: 'data/datasources/${featureName}_local_data_source.dart',
      content: _localDataSourceTemplate(featureName, pascalName),
    ));

    // Repository implementation
    templates.add(FileTemplate(
      relativePath: 'data/repositories/${featureName}_repository_impl.dart',
      content: _repositoryImplTemplate(
        featureName,
        pascalName,
        includeApi,
        modelSchema: modelSchema,
        useFreezed: useFreezed,
      ),
    ));

    return templates;
  }

  static String _modelTemplate(String featureName, String pascalName) {
    return '''
import '../../domain/entities/${featureName}_entity.dart';

/// Data model for $pascalName feature.
class ${pascalName}Model extends ${pascalName}Entity {
  const ${pascalName}Model({
    required super.id,
    required super.name,
  });

  /// Creates a model from JSON.
  factory ${pascalName}Model.fromJson(Map<String, dynamic> json) {
    return ${pascalName}Model(
      id: json['id'] as String,
      name: json['name'] as String,
    );
  }

  /// Converts model to JSON.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
    };
  }

  /// Creates a copy with updated fields.
  ${pascalName}Model copyWith({
    String? id,
    String? name,
  }) {
    return ${pascalName}Model(
      id: id ?? this.id,
      name: name ?? this.name,
    );
  }
}
''';
  }

  static String _remoteDataSourceTemplate(
    String featureName,
    String pascalName,
    ApiConfig apiConfig,
  ) {
    final dataPath = apiConfig.nestedDataPath?.isNotEmpty == true
        ? apiConfig.nestedDataPath!
        : apiConfig.dataKey;
    final escapedPath = dataPath.replaceAll("'", r"\'");

    return '''
import 'package:dio/dio.dart';

import '../models/${featureName}_model.dart';

/// Remote data source for $pascalName feature.
abstract class ${pascalName}RemoteDataSource {
  /// Fetches $featureName list from API.
  Future<List<${pascalName}Model>> getAll();

  /// Fetches a single $featureName by ID.
  Future<${pascalName}Model> getById(String id);

  /// Creates a new $featureName.
  Future<${pascalName}Model> create(${pascalName}Model model);

  /// Updates an existing $featureName.
  Future<${pascalName}Model> update(String id, ${pascalName}Model model);

  /// Deletes a $featureName.
  Future<void> delete(String id);
}

/// Implementation of remote data source using Dio.
///
/// Configured to unwrap payloads using `ApiConfig` path `'$escapedPath'`.
class ${pascalName}RemoteDataSourceImpl implements ${pascalName}RemoteDataSource {
  ${pascalName}RemoteDataSourceImpl(this._dio);

  final Dio _dio;
  static const String _dataPath = '$escapedPath';

  dynamic _unwrapEnvelope(dynamic raw) {
    if (_dataPath.isEmpty || raw is! Map) {
      return raw;
    }
    dynamic current = raw;
    for (final segment in _dataPath.split('.')) {
      if (current is Map && current.containsKey(segment)) {
        current = current[segment];
      } else {
        return raw;
      }
    }
    return current;
  }

  Map<String, dynamic> _extractObject(dynamic raw) {
    final unwrapped = _unwrapEnvelope(raw);
    if (unwrapped is Map<String, dynamic>) {
      return unwrapped;
    }
    if (unwrapped is Map) {
      return Map<String, dynamic>.from(unwrapped);
    }
    throw FormatException('Expected JSON object for $featureName payload');
  }

  List<dynamic> _extractList(dynamic raw) {
    final unwrapped = _unwrapEnvelope(raw);
    if (unwrapped is List<dynamic>) {
      return unwrapped;
    }
    if (unwrapped is Map && unwrapped['items'] is List<dynamic>) {
      return unwrapped['items'] as List<dynamic>;
    }
    throw FormatException('Expected JSON list for $featureName list payload');
  }

  @override
  Future<List<${pascalName}Model>> getAll() async {
    try {
      final response = await _dio.get('/$featureName');
      final data = _extractList(response.data);
      return data
          .map(
            (json) => ${pascalName}Model.fromJson(
              Map<String, dynamic>.from(json as Map),
            ),
          )
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch $featureName list: \$e');
    }
  }

  @override
  Future<${pascalName}Model> getById(String id) async {
    try {
      final response = await _dio.get('/$featureName/\$id');
      return ${pascalName}Model.fromJson(_extractObject(response.data));
    } catch (e) {
      throw Exception('Failed to fetch $featureName: \$e');
    }
  }

  @override
  Future<${pascalName}Model> create(${pascalName}Model model) async {
    try {
      final response = await _dio.post('/$featureName', data: model.toJson());
      return ${pascalName}Model.fromJson(_extractObject(response.data));
    } catch (e) {
      throw Exception('Failed to create $featureName: \$e');
    }
  }

  @override
  Future<${pascalName}Model> update(String id, ${pascalName}Model model) async {
    try {
      final response =
          await _dio.put('/$featureName/\$id', data: model.toJson());
      return ${pascalName}Model.fromJson(_extractObject(response.data));
    } catch (e) {
      throw Exception('Failed to update $featureName: \$e');
    }
  }

  @override
  Future<void> delete(String id) async {
    try {
      await _dio.delete('/$featureName/\$id');
    } catch (e) {
      throw Exception('Failed to delete $featureName: \$e');
    }
  }
}
''';
  }

  static String _localDataSourceTemplate(
      String featureName, String pascalName) {
    return '''
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/${featureName}_model.dart';

/// Local data source for $pascalName feature.
abstract class ${pascalName}LocalDataSource {
  /// Fetches cached $featureName list.
  Future<List<${pascalName}Model>> getCached();

  /// Caches $featureName list.
  Future<void> cache(List<${pascalName}Model> items);

  /// Clears cache.
  Future<void> clearCache();
}

/// Implementation of local data source using shared preferences.
class ${pascalName}LocalDataSourceImpl implements ${pascalName}LocalDataSource {
  ${pascalName}LocalDataSourceImpl(this._prefs);

  final SharedPreferences _prefs;
  static const String _cacheKey = '${featureName}_cache';

  @override
  Future<List<${pascalName}Model>> getCached() async {
    try {
      final jsonString = _prefs.getString(_cacheKey);
      if (jsonString == null) {
        return [];
      }

      final jsonList = json.decode(jsonString) as List;
      return jsonList
          .map((json) => ${pascalName}Model.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      // If decoding fails, clear invalid cache
      await clearCache();
      return [];
    }
  }

  @override
  Future<void> cache(List<${pascalName}Model> items) async {
    try {
      final jsonList = items.map((item) => item.toJson()).toList();
      final jsonString = json.encode(jsonList);
      await _prefs.setString(_cacheKey, jsonString);
    } catch (e) {
      throw Exception('Failed to cache $featureName data: \$e');
    }
  }

  @override
  Future<void> clearCache() async {
    await _prefs.remove(_cacheKey);
  }
}
''';
  }

  static String _repositoryImplTemplate(
    String featureName,
    String pascalName,
    bool includeApi, {
    JsonModelSchema? modelSchema,
    bool useFreezed = false,
  }) {
    final modelImport =
        useFreezed ? "import '../models/${featureName}_model.dart';\n" : '';
    final remoteImport = includeApi
        ? "import '../datasources/${featureName}_remote_data_source.dart';\n"
        : '';
    final remoteField = includeApi
        ? '  final ${pascalName}RemoteDataSource _remoteDataSource;\n'
        : '';
    final remoteParam = includeApi
        ? '    required ${pascalName}RemoteDataSource remoteDataSource,\n'
        : '';
    final remoteInit =
        includeApi ? '        _remoteDataSource = remoteDataSource,\n' : '';
    final implementation = includeApi
        ? _withApiImplementation(
            featureName,
            pascalName,
            modelSchema: modelSchema,
            useFreezed: useFreezed,
          )
        : _withoutApiImplementation(
            featureName,
            pascalName,
            modelSchema: modelSchema,
            useFreezed: useFreezed,
          );

    return '''
$modelImport${remoteImport}import '../datasources/${featureName}_local_data_source.dart';
import '../../domain/entities/${featureName}_entity.dart';
import '../../domain/repositories/${featureName}_repository.dart';

/// Implementation of ${pascalName}Repository.
class ${pascalName}RepositoryImpl implements ${pascalName}Repository {
  ${pascalName}RepositoryImpl({
$remoteParam    required ${pascalName}LocalDataSource localDataSource,
  })  : ${remoteInit}_localDataSource = localDataSource;

$remoteField  final ${pascalName}LocalDataSource _localDataSource;

$implementation}
''';
  }

  static String _modelFromEntityExpr(
    String pascalName,
    JsonModelSchema? modelSchema,
    bool useFreezed,
  ) {
    if (!useFreezed || modelSchema == null) {
      return 'entity as ${pascalName}Model';
    }
    final args = modelSchema.fields
        .map((f) => '${f.dartName}: entity.${f.dartName}')
        .join(', ');
    return '${pascalName}Model($args)';
  }

  static String _withApiImplementation(
    String featureName,
    String pascalName, {
    JsonModelSchema? modelSchema,
    bool useFreezed = false,
  }) {
    final toEntities = useFreezed && modelSchema != null
        ? '.map((m) => m.toEntity()).toList()'
        : '';
    final toEntitySingle =
        useFreezed && modelSchema != null ? '.toEntity()' : '';
    final toModel = _modelFromEntityExpr(pascalName, modelSchema, useFreezed);

    return '''
  @override
  Future<List<${pascalName}Entity>> getAll() async {
    try {
      // Try to fetch from remote
      final items = await _remoteDataSource.getAll();
      
      // Cache the results
      await _localDataSource.cache(items);
      
      return items$toEntities;
    } catch (e) {
      // If remote fails, try to get from cache
      final cachedItems = await _localDataSource.getCached();
      if (cachedItems.isNotEmpty) {
        return cachedItems$toEntities;
      }
      throw Exception('Failed to fetch $featureName list: \$e');
    }
  }

  @override
  Future<${pascalName}Entity> getById(String id) async {
    try {
      final result = await _remoteDataSource.getById(id);
      return result$toEntitySingle;
    } catch (e) {
      throw Exception('Failed to fetch $featureName: \$e');
    }
  }

  @override
  Future<${pascalName}Entity> create(${pascalName}Entity entity) async {
    try {
      final model = $toModel;
      final created = await _remoteDataSource.create(model);
      return created$toEntitySingle;
    } catch (e) {
      throw Exception('Failed to create $featureName: \$e');
    }
  }

  @override
  Future<${pascalName}Entity> update(String id, ${pascalName}Entity entity) async {
    try {
      final model = $toModel;
      final updated = await _remoteDataSource.update(id, model);
      return updated$toEntitySingle;
    } catch (e) {
      throw Exception('Failed to update $featureName: \$e');
    }
  }

  @override
  Future<void> delete(String id) async {
    try {
      await _remoteDataSource.delete(id);
    } catch (e) {
      throw Exception('Failed to delete $featureName: \$e');
    }
  }''';
  }

  static String _withoutApiImplementation(
    String featureName,
    String pascalName, {
    JsonModelSchema? modelSchema,
    bool useFreezed = false,
  }) {
    final toEntities = useFreezed && modelSchema != null
        ? '.map((m) => m.toEntity()).toList()'
        : '';
    final toEntitySingle =
        useFreezed && modelSchema != null ? '.toEntity()' : '';
    final toModel = _modelFromEntityExpr(pascalName, modelSchema, useFreezed);
    final hasId = modelSchema?.hasIdField ?? true;
    final idMatchExpr =
        hasId ? "item.id.toString() == id" : "item.toString() == id";

    return '''
  @override
  Future<List<${pascalName}Entity>> getAll() async {
    try {
      final items = await _localDataSource.getCached();
      return items$toEntities;
    } catch (e) {
      throw Exception('Failed to fetch $featureName list: \$e');
    }
  }

  @override
  Future<${pascalName}Entity> getById(String id) async {
    try {
      final items = await _localDataSource.getCached();
      final match = items.firstWhere(
        (item) => $idMatchExpr,
        orElse: () => throw Exception('$pascalName with id \$id not found'),
      );
      return match$toEntitySingle;
    } catch (e) {
      throw Exception('Failed to fetch $featureName: \$e');
    }
  }

  @override
  Future<${pascalName}Entity> create(${pascalName}Entity entity) async {
    try {
      final items = await _localDataSource.getCached();
      final model = $toModel;
      final updatedItems = [...items, model];
      await _localDataSource.cache(updatedItems);
      return model$toEntitySingle;
    } catch (e) {
      throw Exception('Failed to create $featureName: \$e');
    }
  }

  @override
  Future<${pascalName}Entity> update(String id, ${pascalName}Entity entity) async {
    try {
      final items = await _localDataSource.getCached();
      final index = items.indexWhere((item) => $idMatchExpr);
      if (index == -1) {
        throw Exception('$pascalName with id \$id not found');
      }
      final model = $toModel;
      final updatedItems = [...items];
      updatedItems[index] = model;
      await _localDataSource.cache(updatedItems);
      return model$toEntitySingle;
    } catch (e) {
      throw Exception('Failed to update $featureName: \$e');
    }
  }

  @override
  Future<void> delete(String id) async {
    try {
      final items = await _localDataSource.getCached();
      final updatedItems = items.where((item) => !($idMatchExpr)).toList();
      await _localDataSource.cache(updatedItems);
    } catch (e) {
      throw Exception('Failed to delete $featureName: \$e');
    }
  }''';
  }
}
