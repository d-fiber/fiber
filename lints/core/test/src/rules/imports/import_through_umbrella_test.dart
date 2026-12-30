// Copyright (C) 2026 Fiber
//
// All rights reserved. This script, including its code and logic, is the
// exclusive property of Fiber. Redistribution, reproduction,
// or modification of any part of this script is strictly prohibited
// without prior written permission from Fiber.
//
// Conditions of use:
// - The code may not be copied, duplicated, or used, in whole or in part,
//   for any purpose without explicit authorization.
// - Redistribution of this code, with or without modification, is not
//   permitted unless expressly agreed upon by Fiber.
// - The name "Fiber" and any associated branding, logos, or
//   trademarks may not be used to endorse or promote derived products
//   or services without prior written approval.
//
// Disclaimer:
// THIS SCRIPT AND ITS CODE ARE PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND,
// EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE, OR NON-INFRINGEMENT. IN NO EVENT SHALL
// Fiber BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
// EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING BUT NOT LIMITED TO LOSS OF USE,
// DATA, PROFITS, OR BUSINESS INTERRUPTION) ARISING OUT OF OR RELATED TO THE USE
// OR INABILITY TO USE THIS SCRIPT, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//
// Unauthorized copying or reproduction of this script, in whole or in part,
// is a violation of applicable intellectual property laws and will result
// in legal action.

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:analyzer_testing/package_config_file_builder.dart';
import 'package:fiber_lint/src/rules/imports/import_through_umbrella.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ImportThroughUmbrellaTest);
    defineReflectiveTests(ImportOfItselfTest);
    defineReflectiveTests(ImportFromPluginTest);
    defineReflectiveTests(ImportFromChronoTest);
    defineReflectiveTests(ImportFromUmbrellaTest);
    defineReflectiveTests(ImportFromSpecTest);
    defineReflectiveTests(ImportFromWebKitTest);
  });
}

/// The parts of analytika and network media, as pub.dev names them.
const List<String> _publishedParts = <String>[
  'fiber_analytika',
  'fiber_app_analytika',
  'fiber_services_analytika',
  'fiber_network_media',
  'fiber_app_network_media',
  'fiber_services_network_media',
];

/// The library of an umbrella package that exports [packages], each with
/// its names hidden so the stubs do not clash.
String _exporting(List<String> packages) => <String>[
  for (final name in packages) "export 'package:$name/$name.dart' hide log, part, observable, chrono, parity;",
  'const int umbrella = 1;',
  '',
].join('\n');

/// Makes the package of [test] depend on [umbrella] in its `pubspec.yaml`,
/// or on nothing when [umbrella] is `null`.
void _dependOn({required AnalysisRuleTest test, required String? umbrella}) => test.newFile(
  '${test.testPackageRootPath}/pubspec.yaml',
  umbrella == null ? 'name: test\n' : 'name: test\ndependencies:\n  $umbrella: any\n',
);

@reflectiveTest
final class ImportThroughUmbrellaTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = ImportThroughUmbrella();
    newPackage('fiber_log').addFile('lib/log.dart', 'const int log = 1;\n');
    newPackage('fiber_log_extra').addFile('lib/extra.dart', 'const int extra = 1;\n');
    newPackage('fiber_json').addFile('lib/fiber_json.dart', 'const int json = 1;\n');
    newPackage('fiber_services')
      ..addFile(
        'lib/fiber_services.dart',
        "export 'src/logs.dart';\n${_exporting(_publishedParts)}const int services = 1;\n",
      )
      ..addFile('lib/src/logs.dart', "export 'package:fiber_log/log.dart' hide log;\n")
      ..addFile('lib/src/preferences/preferences.dart', 'const int preferences = 1;\n');
    newPackage('fiber_app_services').addFile(
      'lib/fiber_app_services.dart',
      "export 'package:fiber_log/log.dart' hide log;\nconst int appServices = 1;\n",
    );
    for (final name in _publishedParts) {
      newPackage(name).addFile('lib/$name.dart', 'const int part = 1;\n');
    }
    super.setUp();
    _dependOn(test: this, umbrella: 'fiber_services');
  }

  Future<void> test_noUmbrellaInTheDependenciesIsNotReported() async {
    // Arrange
    _dependOn(test: this, umbrella: null);
    const code = '''
import 'package:fiber_log/log.dart';

const int value = log;
''';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_packageTheUmbrellaDoesNotExportIsNotReported() async {
    // Arrange
    const code = '''
import 'package:fiber_json/fiber_json.dart';

const int value = json;
''';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_umbrellaInTheDevDependenciesIsNotSeenFromLib() async {
    // Arrange
    newFile('$testPackageRootPath/pubspec.yaml', 'name: test\ndev_dependencies:\n  fiber_services: any\n');
    const code = '''
import 'package:fiber_log/log.dart';

const int value = log;
''';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_umbrellaInTheDevDependenciesIsSeenFromATest() async {
    // Arrange
    newFile('$testPackageRootPath/pubspec.yaml', 'name: test\ndev_dependencies:\n  fiber_services: any\n');
    const uri = "'package:fiber_log/log.dart'";
    final file = newFile('$testPackageRootPath/test/log_test.dart', 'import $uri;\n\nconst int value = log;\n');

    // Assert
    await assertDiagnosticsInFile(file.path, [lint(file.readAsStringSync().indexOf(uri), uri.length)]);
  }

  Future<void> _assertUri({required String code, required String uri}) =>
      assertDiagnostics(code, [lint(code.indexOf(uri), uri.length)]);

  Future<void> test_importOfAnInnerPackage() async {
    // Arrange
    const code = '''
import 'package:fiber_log/log.dart';

const int value = log;
''';

    // Assert
    await _assertUri(code: code, uri: "'package:fiber_log/log.dart'");
  }

  Future<void> test_importOfAnalytika() async {
    // Arrange
    const code = '''
import 'package:fiber_analytika/fiber_analytika.dart';

const int value = part;
''';

    // Assert
    await _assertUri(code: code, uri: "'package:fiber_analytika/fiber_analytika.dart'");
  }

  Future<void> test_importOfAppAnalytika() async {
    // Arrange
    const code = '''
import 'package:fiber_app_analytika/fiber_app_analytika.dart';

const int value = part;
''';

    // Assert
    await _assertUri(code: code, uri: "'package:fiber_app_analytika/fiber_app_analytika.dart'");
  }

  Future<void> test_importOfServicesAnalytika() async {
    // Arrange
    const code = '''
import 'package:fiber_services_analytika/fiber_services_analytika.dart';

const int value = part;
''';

    // Assert
    await _assertUri(code: code, uri: "'package:fiber_services_analytika/fiber_services_analytika.dart'");
  }

  Future<void> test_importOfNetworkMedia() async {
    // Arrange
    const code = '''
import 'package:fiber_network_media/fiber_network_media.dart';

const int value = part;
''';

    // Assert
    await _assertUri(code: code, uri: "'package:fiber_network_media/fiber_network_media.dart'");
  }

  Future<void> test_importOfAppNetworkMedia() async {
    // Arrange
    const code = '''
import 'package:fiber_app_network_media/fiber_app_network_media.dart';

const int value = part;
''';

    // Assert
    await _assertUri(code: code, uri: "'package:fiber_app_network_media/fiber_app_network_media.dart'");
  }

  Future<void> test_importOfServicesNetworkMedia() async {
    // Arrange
    const code = '''
import 'package:fiber_services_network_media/fiber_services_network_media.dart';

const int value = part;
''';

    // Assert
    await _assertUri(code: code, uri: "'package:fiber_services_network_media/fiber_services_network_media.dart'");
  }

  Future<void> test_exportOfAnInnerPackage() async {
    // Arrange
    const code = "export 'package:fiber_log/log.dart';\n";

    // Assert
    await _assertUri(code: code, uri: "'package:fiber_log/log.dart'");
  }

  Future<void> test_sourcesOfTheUmbrellaAreNotAnInnerPackage() async {
    // Arrange
    const code = '''
import 'package:fiber_services/src/preferences/preferences.dart';

const int value = preferences;
''';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_appServicesIsAnUmbrella() async {
    // Arrange
    _dependOn(test: this, umbrella: 'fiber_app_services');
    const uri = "'package:fiber_log/log.dart'";
    const code = 'import $uri;\n\nconst int value = log;\n';

    // Assert
    await _assertUri(code: code, uri: uri);
  }

  Future<void> test_importOfTheUmbrella() async {
    // Arrange
    const code = '''
import 'package:fiber_services/fiber_services.dart';

const int value = services;
''';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_generatedFile() async {
    // Arrange
    final file = newFile(
      '$testPackageLibPath/services.g.dart',
      "import 'package:fiber_log/log.dart';\n\nconst int value = log;\n",
    );

    // Assert
    await assertNoDiagnosticsInFile(file.path);
  }

  Future<void> test_conditionalImportOfAnInnerPackage() async {
    // Arrange
    newFile('$testPackageLibPath/stub.dart', 'const int log = 0;\n');
    const code = """
import 'stub.dart' if (dart.library.io) 'package:fiber_log/log.dart';

const int value = log;
""";

    // Assert
    await _assertUri(code: code, uri: "'package:fiber_log/log.dart'");
  }

  Future<void> test_prefixedImportOfAnInnerPackage() async {
    // Arrange
    const code = """
import 'package:fiber_log/log.dart' as logs;

const int value = logs.log;
""";

    // Assert
    await _assertUri(code: code, uri: "'package:fiber_log/log.dart'");
  }

  void test_messageNamesNoUmbrella() {
    // Arrange
    const code = ImportThroughUmbrella.code;

    // Assert
    expect(code.correctionMessage, isNot(contains('fiber_app')));
    expect(code.correctionMessage, isNot(contains('fiber_services')));
  }

  Future<void> test_packageWhoseNameStartsLikeAnInnerOne() async {
    // Arrange
    const code = """
import 'package:fiber_log_extra/extra.dart';

const int value = extra;
""";

    // Assert
    await assertNoDiagnostics(code);
  }
}

/// `import_through_umbrella` in a package inside Fiber: its tests, its example
/// package and its imports of the other inner packages.
@reflectiveTest
final class ImportOfItselfTest extends AnalysisRuleTest {
  String get _observableRoot => '$testPackageRootPath/observable';

  @override
  void setUp() {
    rule = ImportThroughUmbrella();
    newPackage('fiber_parity').addFile('lib/fiber_parity.dart', 'const int parity = 1;\n');
    newPackage('fiber_app').addFile('lib/fiber_app.dart', _exporting(<String>['fiber_observable']));
    super.setUp();
    _dependOn(test: this, umbrella: 'fiber_app');
    newFile('$_observableRoot/pubspec.yaml', 'name: fiber_observable\n');
    newFile('$_observableRoot/lib/fiber_observable.dart', 'const int observable = 1;\n');
    newFile('$_observableRoot/example/pubspec.yaml', 'name: observable_example\n');
  }

  @override
  void writeTestPackageConfig2({PackageConfigFileBuilder? config, String? languageVersion}) {
    final builder = (config ?? PackageConfigFileBuilder()).copy()
      ..add(name: 'fiber_observable', rootFolder: getFolder(_observableRoot));
    super.writeTestPackageConfig2(config: builder, languageVersion: languageVersion);
  }

  Future<void> test_testOfThePackageImportsItself() async {
    // Arrange
    final file = newFile('$_observableRoot/test/observable_test.dart', '''
import 'package:fiber_observable/fiber_observable.dart';

const int value = observable;
''');

    // Assert
    await assertNoDiagnosticsInFile(file.path);
  }

  Future<void> test_exampleOfThePackageImportsItsParent() async {
    // Arrange
    final file = newFile('$_observableRoot/example/bin/main.dart', '''
import 'package:fiber_observable/fiber_observable.dart';

const int value = observable;
''');

    // Assert
    await assertNoDiagnosticsInFile(file.path);
  }

  Future<void> test_innerPackageImportsAnotherOne() async {
    // Arrange
    final file = newFile('$_observableRoot/test/select_test.dart', '''
import 'package:fiber_parity/fiber_parity.dart';

const int value = parity;
''');

    // Assert
    await assertNoDiagnosticsInFile(file.path);
  }

  Future<void> test_projectIsStillReported() async {
    // Arrange
    const code = '''
import 'package:fiber_observable/fiber_observable.dart';

const int value = observable;
''';
    const uri = "'package:fiber_observable/fiber_observable.dart'";

    // Assert
    await assertDiagnostics(code, [lint(code.indexOf(uri), uri.length)]);
  }
}

/// `import_through_umbrella` in the analyzer plugins of the umbrella
/// packages, which build on fiber_lint.
@reflectiveTest
final class ImportFromPluginTest extends AnalysisRuleTest {
  String get _servicesLintsRoot => '$testPackageRootPath/services_lints';

  String get _appLintsRoot => '$testPackageRootPath/app_lints';

  @override
  void setUp() {
    rule = ImportThroughUmbrella();
    newPackage('fiber_lint').addFile('lib/fiber_lint.dart', 'const int lint = 1;\n');
    super.setUp();
    newFile('$_servicesLintsRoot/pubspec.yaml', 'name: fiber_services_lints\n');
    newFile('$_servicesLintsRoot/lib/fiber_services_lints.dart', 'const int servicesLints = 1;\n');
    newFile('$_appLintsRoot/pubspec.yaml', 'name: fiber_app_lints\n');
  }

  @override
  void writeTestPackageConfig2({PackageConfigFileBuilder? config, String? languageVersion}) {
    final builder = (config ?? PackageConfigFileBuilder()).copy()
      ..add(name: 'fiber_services_lints', rootFolder: getFolder(_servicesLintsRoot));
    super.writeTestPackageConfig2(config: builder, languageVersion: languageVersion);
  }

  Future<void> test_servicesLintsImportsFiberLint() async {
    // Arrange
    final file = newFile('$_servicesLintsRoot/lib/src/rule.dart', '''
import 'package:fiber_lint/fiber_lint.dart';

const int value = lint;
''');

    // Assert
    await assertNoDiagnosticsInFile(file.path);
  }

  Future<void> test_appLintsImportsFiberLint() async {
    // Arrange
    final file = newFile('$_appLintsRoot/lib/src/rule.dart', '''
import 'package:fiber_lint/fiber_lint.dart';

const int value = lint;
''');

    // Assert
    await assertNoDiagnosticsInFile(file.path);
  }

  Future<void> test_projectImportingServicesLintsIsNotReported() async {
    // Arrange
    _dependOn(test: this, umbrella: 'fiber_services');
    const code = '''
import 'package:fiber_services_lints/fiber_services_lints.dart';

const int value = servicesLints;
''';

    // Assert
    await assertNoDiagnostics(code);
  }
}

/// `import_through_umbrella` in fiber_chrono, a package inside Fiber that
/// builds on fiber_database.
@reflectiveTest
final class ImportFromChronoTest extends AnalysisRuleTest {
  String get _chronoRoot => '$testPackageRootPath/chrono';

  @override
  void setUp() {
    rule = ImportThroughUmbrella();
    newPackage('fiber_database').addFile('lib/fiber_database.dart', 'const int database = 1;\n');
    newPackage('fiber_services').addFile('lib/fiber_services.dart', _exporting(<String>['fiber_chrono']));
    super.setUp();
    _dependOn(test: this, umbrella: 'fiber_services');
    newFile('$_chronoRoot/pubspec.yaml', 'name: fiber_chrono\n');
    newFile('$_chronoRoot/lib/fiber_chrono.dart', 'const int chrono = 1;\n');
  }

  @override
  void writeTestPackageConfig2({PackageConfigFileBuilder? config, String? languageVersion}) {
    final builder = (config ?? PackageConfigFileBuilder()).copy()
      ..add(name: 'fiber_chrono', rootFolder: getFolder(_chronoRoot));
    super.writeTestPackageConfig2(config: builder, languageVersion: languageVersion);
  }

  Future<void> test_chronoImportsDatabase() async {
    // Arrange
    final file = newFile('$_chronoRoot/lib/src/stopwatch_store.dart', '''
import 'package:fiber_database/fiber_database.dart';

const int value = database;
''');

    // Assert
    await assertNoDiagnosticsInFile(file.path);
  }

  Future<void> test_projectImportingChronoIsReported() async {
    // Arrange
    const code = '''
import 'package:fiber_chrono/fiber_chrono.dart';

const int value = chrono;
''';
    const uri = "'package:fiber_chrono/fiber_chrono.dart'";

    // Assert
    await assertDiagnostics(code, [lint(code.indexOf(uri), uri.length)]);
  }
}

/// `import_through_umbrella` in fiber_services, an umbrella package that
/// brings the packages inside Fiber, and in an app that imports it.
@reflectiveTest
final class ImportFromUmbrellaTest extends AnalysisRuleTest {
  String get _servicesRoot => '$testPackageRootPath/services';

  @override
  void setUp() {
    rule = ImportThroughUmbrella();
    newPackage('fiber_log').addFile('lib/fiber_log.dart', 'const int log = 1;\n');
    super.setUp();
    newFile('$_servicesRoot/pubspec.yaml', 'name: fiber_services\n');
    newFile(
      '$_servicesRoot/lib/fiber_services.dart',
      "export 'package:fiber_log/fiber_log.dart' hide log;\nconst int services = 1;\n",
    );
    newFile('$_servicesRoot/example/pubspec.yaml', 'name: services_example\n');
    _dependOn(test: this, umbrella: 'fiber_services');
  }

  @override
  void writeTestPackageConfig2({PackageConfigFileBuilder? config, String? languageVersion}) {
    final builder = (config ?? PackageConfigFileBuilder()).copy()
      ..add(name: 'fiber_services', rootFolder: getFolder(_servicesRoot));
    super.writeTestPackageConfig2(config: builder, languageVersion: languageVersion);
  }

  Future<void> test_umbrellaImportsLog() async {
    // Arrange
    final file = newFile('$_servicesRoot/lib/src/logs.dart', '''
import 'package:fiber_log/fiber_log.dart';

const int value = log;
''');

    // Assert
    await assertNoDiagnosticsInFile(file.path);
  }

  Future<void> test_exampleOfTheUmbrellaImportsLog() async {
    // Arrange
    final file = newFile('$_servicesRoot/example/lib/main.dart', '''
import 'package:fiber_log/fiber_log.dart';

const int value = log;
''');

    // Assert
    await assertNoDiagnosticsInFile(file.path);
  }

  Future<void> test_appImportsTheUmbrella() async {
    // Arrange
    const code = '''
import 'package:fiber_services/fiber_services.dart';

const int value = services;
''';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_appImportingLogIsReported() async {
    // Arrange
    const code = '''
import 'package:fiber_log/fiber_log.dart';

const int value = log;
''';
    const uri = "'package:fiber_log/fiber_log.dart'";

    // Assert
    await assertDiagnostics(code, [lint(code.indexOf(uri), uri.length)]);
  }
}

/// `import_through_umbrella` in fiber_app_spec, the spec that fiber_app,
/// Forge and the command line import directly, and in a project that
/// imports it.
@reflectiveTest
final class ImportFromSpecTest extends AnalysisRuleTest {
  String get _specRoot => '$testPackageRootPath/spec';

  @override
  void setUp() {
    rule = ImportThroughUmbrella();
    newPackage('fiber_parity').addFile('lib/fiber_parity.dart', 'const int parity = 1;\n');
    super.setUp();
    newFile('$_specRoot/pubspec.yaml', 'name: fiber_app_spec\n');
    newFile(
      '$_specRoot/lib/fiber_app_spec.dart',
      "export 'package:fiber_parity/fiber_parity.dart' hide parity;\nconst int spec = 1;\n",
    );
    _dependOn(test: this, umbrella: 'fiber_app_spec');
  }

  @override
  void writeTestPackageConfig2({PackageConfigFileBuilder? config, String? languageVersion}) {
    final builder = (config ?? PackageConfigFileBuilder()).copy()
      ..add(name: 'fiber_app_spec', rootFolder: getFolder(_specRoot));
    super.writeTestPackageConfig2(config: builder, languageVersion: languageVersion);
  }

  Future<void> test_specImportsParity() async {
    // Arrange
    final file = newFile('$_specRoot/lib/src/props.dart', '''
import 'package:fiber_parity/fiber_parity.dart';

const int value = parity;
''');

    // Assert
    await assertNoDiagnosticsInFile(file.path);
  }

  Future<void> test_projectImportsTheSpec() async {
    // Arrange
    const code = '''
import 'package:fiber_app_spec/fiber_app_spec.dart';

const int value = spec;
''';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_projectImportingParityIsReported() async {
    // Arrange
    const code = '''
import 'package:fiber_parity/fiber_parity.dart';

const int value = parity;
''';
    const uri = "'package:fiber_parity/fiber_parity.dart'";

    // Assert
    await assertDiagnostics(code, [lint(code.indexOf(uri), uri.length)]);
  }
}

/// `import_through_umbrella` in the web kits, fiber_web_app and
/// fiber_web_services, which bring the packages inside Fiber like the
/// umbrella packages, in their analyzer plugin fiber_web_app_lints, and in a
/// project that imports them.
@reflectiveTest
final class ImportFromWebKitTest extends AnalysisRuleTest {
  String get _webAppRoot => '$testPackageRootPath/web_app';

  String get _webServicesRoot => '$testPackageRootPath/web_services';

  String get _webAppLintsRoot => '$testPackageRootPath/web_app_lints';

  @override
  void setUp() {
    rule = ImportThroughUmbrella();
    newPackage('fiber_log').addFile('lib/fiber_log.dart', 'const int log = 1;\n');
    newPackage('fiber_lint').addFile('lib/fiber_lint.dart', 'const int lint = 1;\n');
    super.setUp();
    newFile('$_webAppRoot/pubspec.yaml', 'name: fiber_web_app\n');
    newFile('$_webAppRoot/lib/fiber_web_app.dart', 'const int webApp = 1;\n');
    newFile('$_webServicesRoot/pubspec.yaml', 'name: fiber_web_services\n');
    newFile('$_webServicesRoot/lib/fiber_web_services.dart', 'const int webServices = 1;\n');
    newFile('$_webAppLintsRoot/pubspec.yaml', 'name: fiber_web_app_lints\n');
    newFile('$_webAppLintsRoot/lib/fiber_web_app_lints.dart', 'const int webAppLints = 1;\n');
  }

  @override
  void writeTestPackageConfig2({PackageConfigFileBuilder? config, String? languageVersion}) {
    final builder = (config ?? PackageConfigFileBuilder()).copy()
      ..add(name: 'fiber_web_app', rootFolder: getFolder(_webAppRoot))
      ..add(name: 'fiber_web_services', rootFolder: getFolder(_webServicesRoot))
      ..add(name: 'fiber_web_app_lints', rootFolder: getFolder(_webAppLintsRoot));
    super.writeTestPackageConfig2(config: builder, languageVersion: languageVersion);
  }

  Future<void> test_webAppImportsLog() async {
    // Arrange
    final file = newFile('$_webAppRoot/lib/src/logs.dart', '''
import 'package:fiber_log/fiber_log.dart';

const int value = log;
''');

    // Assert
    await assertNoDiagnosticsInFile(file.path);
  }

  Future<void> test_webServicesImportsLog() async {
    // Arrange
    final file = newFile('$_webServicesRoot/lib/src/logs.dart', '''
import 'package:fiber_log/fiber_log.dart';

const int value = log;
''');

    // Assert
    await assertNoDiagnosticsInFile(file.path);
  }

  Future<void> test_projectImportsTheWebKits() async {
    // Arrange
    const code = '''
import 'package:fiber_web_app/fiber_web_app.dart';
import 'package:fiber_web_services/fiber_web_services.dart';

const int value = webApp + webServices;
''';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_webAppLintsImportsFiberLint() async {
    // Arrange
    final file = newFile('$_webAppLintsRoot/lib/src/rule.dart', '''
import 'package:fiber_lint/fiber_lint.dart';

const int value = lint;
''');

    // Assert
    await assertNoDiagnosticsInFile(file.path);
  }

  Future<void> test_projectImportingWebAppLintsIsNotReported() async {
    // Arrange
    _dependOn(test: this, umbrella: 'fiber_web_app');
    const code = '''
import 'package:fiber_web_app_lints/fiber_web_app_lints.dart';

const int value = webAppLints;
''';

    // Assert
    await assertNoDiagnostics(code);
  }
}
