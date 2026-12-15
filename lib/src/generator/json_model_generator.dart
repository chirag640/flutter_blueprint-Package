import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../utils/input_validator.dart';
import '../utils/io_utils.dart';

/// Represents a single typed field inferred from a JSON sample payload.
class JsonModelField {
  const JsonModelField({
    required this.jsonKey,
    required this.dartName,
    required this.dartType,
    required this.castExpression,
    required this.sampleValueLiteral,
    required this.sampleJsonLiteral,
  });

  /// Original JSON property key (e.g., `user_id`).
  final String jsonKey;

  /// Valid Dart camelCase identifier (e.g., `userId`).
  final String dartName;

  /// Dart type declaration (e.g., `String`, `int`, `double`, `bool`, `List<String>`).
  final String dartType;

  /// Expression extracting and coercing `json['<jsonKey>']` safely.
  final String castExpression;

  /// Valid Dart expression used in unit tests when constructing an instance.
  final String sampleValueLiteral;

  /// JSON literal used in `fromJson`/`toJson` unit tests.
  final String sampleJsonLiteral;
}

/// Parsed model schema derived from a `--model-json` file or raw JSON string.
class JsonModelSchema {
  const JsonModelSchema({
    required this.fields,
  });

  /// Ordered list of inferred model fields.
  final List<JsonModelField> fields;

  bool get hasIdField => fields.any((f) => f.dartName == 'id');

  /// Best field to show as a list tile primary title.
  JsonModelField get displayTitleField {
    for (final preferred in const ['name', 'title', 'label', 'email', 'id']) {
      for (final f in fields) {
        if (f.dartName == preferred) return f;
      }
    }
    for (final f in fields) {
      if (f.dartType == 'String') return f;
    }
    return fields.first;
  }

  /// Best field to show as a list tile subtitle.
  JsonModelField get displaySubtitleField {
    for (final preferred in const ['id', 'description', 'subtitle', 'status']) {
      for (final f in fields) {
        if (f.dartName == preferred &&
            f.dartName != displayTitleField.dartName) {
          return f;
        }
      }
    }
    return fields.length > 1 ? fields[1] : fields.first;
  }
}

/// Generates typed Dart domain entities and JSON data models from a sample JSON
/// file or string.
class JsonModelGenerator {
  const JsonModelGenerator._();

  static const Set<String> _dartKeywords = {
    'abstract',
    'as',
    'assert',
    'async',
    'await',
    'base',
    'break',
    'case',
    'catch',
    'class',
    'const',
    'continue',
    'covariant',
    'default',
    'deferred',
    'do',
    'dynamic',
    'else',
    'enum',
    'export',
    'extends',
    'extension',
    'external',
    'factory',
    'false',
    'final',
    'finally',
    'for',
    'function',
    'get',
    'hide',
    'if',
    'implements',
    'import',
    'in',
    'interface',
    'is',
    'late',
    'library',
    'mixin',
    'new',
    'null',
    'of',
    'on',
    'operator',
    'part',
    'required',
    'rethrow',
    'return',
    'sealed',
    'set',
    'show',
    'static',
    'super',
    'switch',
    'sync',
    'this',
    'throw',
    'true',
    'try',
    'typedef',
    'var',
    'void',
    'when',
    'while',
    'with',
    'yield',
  };

  /// Reads and parses a `--model-json` file safely inside size and path bounds.
  static Future<JsonModelSchema> parseFile(
    String rawPath, {
    required String workingDirectory,
  }) async {
    final safePath = InputValidator.validateFilePath(
      rawPath,
      allowAbsolute: true,
      fieldName: 'model-json path',
    );
    final resolvedPath =
        p.isRelative(safePath) ? p.join(workingDirectory, safePath) : safePath;
    final file = File(resolvedPath);
    if (!await file.exists()) {
      throw ArgumentError('Model JSON file not found: $rawPath');
    }
    final length = await file.length();
    if (length > IoUtils.maxFileSize) {
      throw ArgumentError(
        'Model JSON file exceeds max size (${IoUtils.maxFileSize} bytes)',
      );
    }
    final raw = await file.readAsString();
    return parseJsonString(raw);
  }

  /// Infers a [JsonModelSchema] from a JSON object or non-empty JSON object array.
  static JsonModelSchema parseJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson);
    Map<String, dynamic> targetMap;

    if (decoded is Map<String, dynamic>) {
      targetMap = decoded;
    } else if (decoded is Map) {
      targetMap = Map<String, dynamic>.from(decoded);
    } else if (decoded is List && decoded.isNotEmpty && decoded.first is Map) {
      targetMap = Map<String, dynamic>.from(decoded.first as Map);
    } else {
      throw const FormatException(
        'JSON model payload must be a JSON object {...} or array of objects [{...}]',
      );
    }

    if (targetMap.isEmpty) {
      throw const FormatException(
          'JSON model object must have at least one key');
    }

    final fields = <JsonModelField>[];
    final usedNames = <String>{};
    for (final entry in targetMap.entries) {
      final key = entry.key;
      var dartName = _toCamelIdentifier(key);
      if (usedNames.contains(dartName)) {
        dartName = '${dartName}Value';
      }
      usedNames.add(dartName);
      fields.add(_inferField(key, dartName, entry.value));
    }

    return JsonModelSchema(fields: fields);
  }

  /// Renders `<feature>_entity.dart` from [schema].
  static String renderEntity(
    String pascalName,
    JsonModelSchema schema,
  ) {
    final ctorParams =
        schema.fields.map((f) => '    required this.${f.dartName},').join('\n');
    final declarations = schema.fields
        .map((f) => '  final ${f.dartType} ${f.dartName};')
        .join('\n');
    final props = schema.fields.map((f) => f.dartName).join(', ');

    return '''
import 'package:equatable/equatable.dart';

/// Domain entity for $pascalName feature.
class ${pascalName}Entity extends Equatable {
  const ${pascalName}Entity({
$ctorParams
  });

$declarations

  @override
  List<Object?> get props => [$props];
}
''';
  }

  /// Renders `<feature>_model.dart` from [schema] (either Equatable-subclass
  /// or `@freezed` model).
  static String renderModel(
    String featureName,
    String pascalName,
    JsonModelSchema schema, {
    bool useFreezed = false,
  }) {
    if (useFreezed) {
      return _renderFreezedModel(featureName, pascalName, schema);
    }

    final superParams = schema.fields
        .map((f) => '    required super.${f.dartName},')
        .join('\n');
    final fromJsonFields = schema.fields
        .map((f) => '      ${f.dartName}: ${f.castExpression},')
        .join('\n');
    final toJsonEntries = schema.fields
        .map((f) => "      '${_escapeSingleQuotes(f.jsonKey)}': ${f.dartName},")
        .join('\n');
    final copyWithParams = schema.fields
        .map(
          (f) => f.dartType == 'dynamic'
              ? '    dynamic ${f.dartName},'
              : '    ${f.dartType}? ${f.dartName},',
        )
        .join('\n');
    final copyWithArgs = schema.fields
        .map((f) => '      ${f.dartName}: ${f.dartName} ?? this.${f.dartName},')
        .join('\n');

    return '''
import '../../domain/entities/${featureName}_entity.dart';

/// Data model for $pascalName feature.
class ${pascalName}Model extends ${pascalName}Entity {
  const ${pascalName}Model({
$superParams
  });

  /// Creates a model from JSON.
  factory ${pascalName}Model.fromJson(Map<String, dynamic> json) {
    return ${pascalName}Model(
$fromJsonFields
    );
  }

  /// Converts model to JSON.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
$toJsonEntries
    };
  }

  /// Creates a copy with updated fields.
  ${pascalName}Model copyWith({
$copyWithParams
  }) {
    return ${pascalName}Model(
$copyWithArgs
    );
  }
}
''';
  }

  static String _renderFreezedModel(
    String featureName,
    String pascalName,
    JsonModelSchema schema,
  ) {
    final params = schema.fields
        .map((f) => '    required ${f.dartType} ${f.dartName},')
        .join('\n');
    final entityArgs = schema.fields
        .map((f) => '        ${f.dartName}: ${f.dartName},')
        .join('\n');

    return '''
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/${featureName}_entity.dart';

part '${featureName}_model.freezed.dart';
part '${featureName}_model.g.dart';

/// Immutable `@freezed` data model for $pascalName feature.
@freezed
class ${pascalName}Model with _\$${pascalName}Model {
  const ${pascalName}Model._();

  const factory ${pascalName}Model({
$params
  }) = _${pascalName}Model;

  /// Creates a model from JSON.
  factory ${pascalName}Model.fromJson(Map<String, dynamic> json) =>
      _\$${pascalName}ModelFromJson(json);

  /// Maps this data model to its domain entity.
  ${pascalName}Entity toEntity() => ${pascalName}Entity(
$entityArgs
      );
}
''';
  }

  static JsonModelField _inferField(
    String jsonKey,
    String dartName,
    dynamic value,
  ) {
    final keyLit = _escapeSingleQuotes(jsonKey);
    if (value is bool) {
      return JsonModelField(
        jsonKey: jsonKey,
        dartName: dartName,
        dartType: 'bool',
        castExpression: "json['$keyLit'] as bool? ?? false",
        sampleValueLiteral: '$value',
        sampleJsonLiteral: '$value',
      );
    }
    if (value is int) {
      return JsonModelField(
        jsonKey: jsonKey,
        dartName: dartName,
        dartType: 'int',
        castExpression: "(json['$keyLit'] as num?)?.toInt() ?? 0",
        sampleValueLiteral: '$value',
        sampleJsonLiteral: '$value',
      );
    }
    if (value is double) {
      return JsonModelField(
        jsonKey: jsonKey,
        dartName: dartName,
        dartType: 'double',
        castExpression: "(json['$keyLit'] as num?)?.toDouble() ?? 0.0",
        sampleValueLiteral: '$value',
        sampleJsonLiteral: '$value',
      );
    }
    if (value is String) {
      final escaped = _escapeSingleQuotes(value);
      return JsonModelField(
        jsonKey: jsonKey,
        dartName: dartName,
        dartType: 'String',
        castExpression: "json['$keyLit']?.toString() ?? ''",
        sampleValueLiteral: "'$escaped'",
        sampleJsonLiteral: "'$escaped'",
      );
    }
    if (value is List) {
      if (value.isNotEmpty && value.every((e) => e is String)) {
        final items = value
            .map((e) => "'${_escapeSingleQuotes(e as String)}'")
            .join(', ');
        return JsonModelField(
          jsonKey: jsonKey,
          dartName: dartName,
          dartType: 'List<String>',
          castExpression:
              "(json['$keyLit'] as List<dynamic>? ?? const []).map((e) => e.toString()).toList()",
          sampleValueLiteral: '<String>[$items]',
          sampleJsonLiteral: '[$items]',
        );
      }
      if (value.isNotEmpty && value.every((e) => e is int)) {
        final items = value.join(', ');
        return JsonModelField(
          jsonKey: jsonKey,
          dartName: dartName,
          dartType: 'List<int>',
          castExpression:
              "(json['$keyLit'] as List<dynamic>? ?? const []).map((e) => (e as num).toInt()).toList()",
          sampleValueLiteral: '<int>[$items]',
          sampleJsonLiteral: '[$items]',
        );
      }
      if (value.isNotEmpty && value.every((e) => e is num)) {
        final items = value.map((e) => (e as num).toDouble()).join(', ');
        return JsonModelField(
          jsonKey: jsonKey,
          dartName: dartName,
          dartType: 'List<double>',
          castExpression:
              "(json['$keyLit'] as List<dynamic>? ?? const []).map((e) => (e as num).toDouble()).toList()",
          sampleValueLiteral: '<double>[$items]',
          sampleJsonLiteral: '[$items]',
        );
      }
      return JsonModelField(
        jsonKey: jsonKey,
        dartName: dartName,
        dartType: 'List<dynamic>',
        castExpression:
            "List<dynamic>.from((json['$keyLit'] as List<dynamic>?) ?? const [])",
        sampleValueLiteral: '<dynamic>[]',
        sampleJsonLiteral: '<dynamic>[]',
      );
    }
    if (value is Map) {
      return JsonModelField(
        jsonKey: jsonKey,
        dartName: dartName,
        dartType: 'Map<String, dynamic>',
        castExpression:
            "Map<String, dynamic>.from((json['$keyLit'] as Map?) ?? const <String, dynamic>{})",
        sampleValueLiteral: '<String, dynamic>{}',
        sampleJsonLiteral: '<String, dynamic>{}',
      );
    }

    return JsonModelField(
      jsonKey: jsonKey,
      dartName: dartName,
      dartType: 'dynamic',
      castExpression: "json['$keyLit']",
      sampleValueLiteral: 'null',
      sampleJsonLiteral: 'null',
    );
  }

  static String _toCamelIdentifier(String key) {
    final parts = key
        .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')
        .split('_')
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'fieldValue';

    final buffer = StringBuffer(parts.first.toLowerCase());
    for (var i = 1; i < parts.length; i++) {
      final part = parts[i];
      buffer.write('${part[0].toUpperCase()}${part.substring(1)}');
    }
    var result = buffer.toString();
    if (RegExp(r'^[0-9]').hasMatch(result)) {
      result = 'field$result';
    }
    if (_dartKeywords.contains(result)) {
      result = '${result}Value';
    }
    return result;
  }

  static String _escapeSingleQuotes(String value) {
    return value
        .replaceAll('\\', r'\\')
        .replaceAll("'", r"\'")
        .replaceAll(r'$', r'\$')
        .replaceAll('\n', r'\n')
        .replaceAll('\r', r'\r');
  }
}
