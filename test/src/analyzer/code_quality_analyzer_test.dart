import 'dart:io';

import 'package:flutter_blueprint/src/analyzer/code_quality_analyzer.dart';
import 'package:flutter_blueprint/src/analyzer/quality_issue.dart';
import 'package:flutter_blueprint/src/utils/logger.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  group('CodeQualityAnalyzer precision', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('quality_analyzer_test_');
      await Directory(p.join(tempDir.path, 'lib')).create();
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test(
        'ignores numeric literals inside strings and respects ignore directive',
        () async {
      await File(p.join(tempDir.path, 'lib/sample.dart')).writeAsString('''
/// Sample service.
class SampleService {
  /// Returns version label.
  String versionLabel() {
    const label = 'v3.0.0 build 42';
    // ignore: magicNumber
    final retries = 7;
    return '\$label (\$retries)';
  }
}
''');

      final analyzer = CodeQualityAnalyzer(
        logger: Logger(minLevel: LogLevel.error),
      );
      final report = await analyzer.analyze(tempDir.path);

      final magicIssues = report.getByType(IssueType.magicNumber);
      final docIssues = report.getByType(IssueType.undocumentedApi);
      expect(magicIssues, isEmpty);
      expect(docIssues, isEmpty);
    });
  });
}
