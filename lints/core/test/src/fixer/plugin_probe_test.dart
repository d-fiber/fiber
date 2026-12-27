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

import 'dart:io';

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_lint/fiber_lint.dart';
import 'package:fiber_lint/fixer.dart';
import 'package:fiber_lint/src/fixer/package_options.dart';
import 'package:fiber_lint/src/fixer/plugin_probe.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// The time a test that starts the plugins of a package may take: the
/// analyzer resolves and compiles them the first time.
const Timeout _pluginsTimeout = Timeout(Duration(minutes: 8));

/// The rule the plugins of the fixture report, named as they name it.
final class _BaseRule extends AnalysisRule {
  static const LintCode code = LintCode('base_rule', 'base_rule on a top-level function.');

  _BaseRule() : super(name: 'base_rule', description: 'Reports every top-level function.');

  @override
  LintCode get diagnosticCode => code;
}

const String _ruleCode = '''
import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';
import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

final plugin = FixturePlugin();

class FixturePlugin extends Plugin {
  @override
  String get name => 'NAME';

  @override
  void register(PluginRegistry registry) => registry.registerWarningRule(BaseRule());
}

class BaseRule extends AnalysisRule {
  static const LintCode code = LintCode('base_rule', 'base_rule on a top-level function.', severity: DiagnosticSeverity.WARNING);

  BaseRule() : super(name: 'base_rule', description: 'Reports every top-level function.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) =>
      registry.addFunctionDeclaration(this, _Visitor(this));
}

class _Visitor extends SimpleAstVisitor<void> {
  final AnalysisRule rule;

  _Visitor(this.rule);

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) => rule.reportAtToken(node.name);
}
''';

String _pubspec({required String name, String dependencies = ''}) =>
    'name: $name\nversion: 1.0.0\npublish_to: none\nenvironment:\n  sdk: ^3.13.0\n'
    'dependencies:\n  analysis_server_plugin: ^0.3.27\n  analyzer: ^14.8.0\n$dependencies';

void _write({required Directory root, required Map<String, String> files}) {
  for (final entry in files.entries) {
    File(p.join(root.path, entry.key))
      ..createSync(recursive: true)
      ..writeAsStringSync(entry.value);
  }
}

/// Writes a package named [name] in [root] whose analysis options turn on
/// [plugins], a `plugins:` section.
Directory _project({required Directory root, required String name, required String plugins}) {
  final package = Directory(p.join(root.path, name));
  _write(
    root: package,
    files: <String, String>{
      'pubspec.yaml': 'name: $name\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\n',
      'analysis_options.yaml': 'plugins:\n$plugins',
      'lib/main.dart': 'const int answer = 42;\n',
    },
  );
  Process.runSync(Platform.resolvedExecutable, <String>['pub', 'get', '--offline'], workingDirectory: package.path);
  return package;
}

/// Whether the analyzer runs only the plugins the user trusts, as from
/// Dart 3.15.
final bool _isTrustAsked =
    (Process.runSync(Platform.resolvedExecutable, <String>['analyze', '--help']).stdout as String).contains(
      '--trust-plugins',
    );

/// Trusts the plugins of [package], where the analyzer asks for it.
void _trust(Directory package) {
  if (!_isTrustAsked) return;
  Process.runSync(Platform.resolvedExecutable, <String>['analyze', '--trust-plugins', package.path]);
}

List<String> _probeFiles(Directory package) => <String>[
  for (final entity in package.listSync(recursive: true))
    if (p.basename(entity.path).startsWith('fiber_lint_probe_')) entity.path,
];

void main() {
  late Directory root;
  late Directory healthy;
  late Directory broken;
  final lints = <Lint>[Lint(rule: _BaseRule())];

  setUpAll(() {
    root = Directory(Directory.systemTemp.createTempSync('plugin_probe_').resolveSymbolicLinksSync());
    _write(
      root: root,
      files: <String, String>{
        'base/pubspec.yaml': _pubspec(name: 'base_lints'),
        'base/lib/main.dart': _ruleCode.replaceFirst('NAME', 'base_lints'),
        'base_v2/pubspec.yaml': _pubspec(name: 'base_lints').replaceFirst('1.0.0', '2.0.0'),
        'base_v2/lib/main.dart': _ruleCode.replaceFirst('NAME', 'base_lints'),
        'umbrella/pubspec.yaml': _pubspec(name: 'umbrella_lints', dependencies: '  base_lints:\n    path: ../base\n'),
        'umbrella/lib/main.dart': _ruleCode.replaceFirst('NAME', 'umbrella_lints'),
      },
    );
    healthy = _project(
      root: root,
      name: 'healthy',
      plugins: '  base_lints:\n    path: ../base\n  umbrella_lints:\n    path: ../umbrella\n',
    );
    broken = _project(
      root: root,
      name: 'broken',
      plugins: '  base_lints:\n    path: ../base_v2\n  umbrella_lints:\n    path: ../umbrella\n',
    );
    _trust(healthy);
    _trust(broken);
  });

  tearDownAll(() => root.deleteSync(recursive: true));

  test('plugins that agree pass the probe, and the check exits with 0', () async {
    // Act
    final code = await runCheckCommand(arguments: const <String>[], lints: lints, directory: healthy);

    // Assert
    expect(code, noFindingExitCode);
  }, timeout: _pluginsTimeout);

  test('plugins whose dependencies disagree stop the check with 2', () async {
    // Act
    final code = await runCheckCommand(arguments: const <String>[], lints: lints, directory: broken);

    // Assert
    expect(code, failureExitCode);
  }, timeout: _pluginsTimeout);

  test('plugins whose dependencies disagree stop the fix with 2, before any fix', () async {
    // Act
    final code = await runFixCommand(arguments: const <String>[], lints: lints, directory: broken);

    // Assert
    expect(code, failureExitCode);
    expect(File(p.join(broken.path, 'lib/main.dart')).readAsStringSync(), 'const int answer = 42;\n');
  }, timeout: _pluginsTimeout);

  test('the failure names the package and asks about the constraints of fiber_lint', () async {
    // Act
    final check = LintChecker(directory: broken, lints: lints).check();

    // Assert
    await expectLater(
      check,
      throwsA(
        isA<CommonLintsException>()
            .having((failure) => failure.code, 'code', CommonLintsErrorCode.pluginsNotStarted)
            .having((failure) => failure.message, 'message', contains('their fiber_lint constraints disagree?'))
            .having((failure) => failure.message, 'message', contains(broken.path)),
      ),
    );
  }, timeout: _pluginsTimeout);

  test('a plugin that never reports one of the codes fails once the time is up', () async {
    // Arrange
    final probe = PluginProbe(
      package: healthy,
      codes: const <String>['other_rule'],
      timeout: const Duration(seconds: 5),
    );

    // Act
    final run = probe.run();

    // Assert
    await expectLater(
      run,
      throwsA(isA<CommonLintsException>().having((failure) => failure.message, 'message', contains('within 5 s'))),
    );
  }, timeout: _pluginsTimeout);

  test('the probe leaves no file behind', () async {
    // Act
    await PluginProbe(package: healthy, codes: const <String>['base_rule']).run();

    // Assert
    expect(_probeFiles(healthy), isEmpty);
    expect(_probeFiles(broken), isEmpty);
  }, timeout: _pluginsTimeout);

  test(
    'plugins the user has not trusted stop the check with a way to trust them',
    () async {
      // Arrange
      _write(
        root: root,
        files: <String, String>{
          'lone/pubspec.yaml': _pubspec(name: 'lone_lints'),
          'lone/lib/main.dart': _ruleCode.replaceFirst('NAME', 'lone_lints'),
        },
      );
      final untrusted = _project(root: root, name: 'untrusted', plugins: '  lone_lints:\n    path: ../lone\n');

      // Act
      final check = LintChecker(directory: untrusted, lints: lints).check();

      // Assert
      await expectLater(
        check,
        throwsA(
          isA<CommonLintsException>().having(
            (failure) => failure.message,
            'message',
            allOf(contains('--trust-plugins'), contains(PluginProbe.untrustedFailure)),
          ),
        ),
      );
    },
    timeout: _pluginsTimeout,
    skip: _isTrustAsked ? false : 'The analyzer runs every plugin before Dart 3.15.',
  );

  test('a package with no plugin is not probed', () {
    // Arrange
    final plain = Directory(p.join(root.path, 'plain'));
    _write(root: plain, files: <String, String>{'pubspec.yaml': 'name: plain\n'});

    // Act
    final isOn = isPluginOn(plain);

    // Assert
    expect(isOn, isFalse);
  });

  test('a plugin turned on through an include is seen', () {
    // Arrange
    final included = Directory(p.join(root.path, 'included'));
    _write(
      root: included,
      files: <String, String>{
        'pubspec.yaml': 'name: included\n',
        'analysis_options.yaml': 'include: shared/lints.yaml\n',
        'shared/lints.yaml': 'include: [missing.yaml, base.yaml]\n',
        'shared/base.yaml': 'plugins:\n  base_lints: ^1.0.0\n',
      },
    );

    // Act
    final isOn = isPluginOn(included);

    // Assert
    expect(isOn, isTrue);
  });

  test('a plugin turned on through the include of another package is seen', () {
    // Act
    final isOn = isPluginOn(healthy);
    final throughPackage = Directory(p.join(root.path, 'through_package'));
    _write(
      root: throughPackage,
      files: <String, String>{
        'pubspec.yaml': 'name: through_package\n',
        'analysis_options.yaml': 'include: package:kit/lints.yaml\n',
        '.dart_tool/package_config.json': '{"configVersion": 2, "packages": [{"name": "kit", "rootUri": "../../kit"}]}',
        '../kit/lib/lints.yaml': 'plugins:\n  base_lints: ^1.0.0\n',
      },
    );
    final isThroughPackageOn = isPluginOn(throughPackage);

    // Assert
    expect(isOn, isTrue);
    expect(isThroughPackageOn, isTrue);
  });

  test('options without plugins, or that cannot be read, turn none on', () {
    // Arrange
    final quiet = Directory(p.join(root.path, 'quiet'));
    _write(
      root: quiet,
      files: <String, String>{
        'pubspec.yaml': 'name: quiet\n',
        'analysis_options.yaml': 'include: package:unknown/lints.yaml\nlinter:\n  rules:\n    - unawaited_futures\n',
      },
    );
    final unreadable = Directory(p.join(root.path, 'unreadable'));
    _write(
      root: unreadable,
      files: <String, String>{'pubspec.yaml': 'name: unreadable\n', 'analysis_options.yaml': ': ['},
    );

    // Act
    final isQuietOn = isPluginOn(quiet);
    final isUnreadableOn = isPluginOn(unreadable);

    // Assert
    expect(isQuietOn, isFalse);
    expect(isUnreadableOn, isFalse);
  });
}
