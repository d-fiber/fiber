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

import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:fiber_lint/rule_kit.dart';
import 'package:fiber_services_lints/src/analysis/services/service_source.dart';

/// A warning on a service that sets up the tables of the package, with
/// `ServicesTables.initialize()`, when another file of the package sets them
/// up too: each call takes its own lease of the same tables, so the data of
/// the package gets two owners that write it without each other's rules, and
/// the tables stay leased until both are disposed.
///
/// Bad:
///
/// ```dart
/// // lib/src/tasks/task_service.dart
/// final ServicesTables database = await ServicesTables.initialize();
///
/// // lib/src/drafts/draft_service.dart
/// final ServicesTables database = await ServicesTables.initialize();
/// ```
///
/// Good:
///
/// ```dart
/// // lib/src/tasks/task_service.dart
/// final ServicesTables database = await ServicesTables.initialize();
///
/// // lib/src/drafts/draft_service.dart
/// final TaskService _tasks; // reads and writes the drafts through the service that owns the tables
/// ```
///
/// The other files of `lib/` are read as text, the generated ones left out,
/// so tables set up in another file are seen once that file is saved.
final class ServiceSingleDatabase extends CodeRule {
  /// The diagnostic: `{0}` is the other files that set up the tables.
  static const LintCode code = LintCode(
    'service_single_database',
    'The tables of the package are set up here and in {0}: each one takes its own lease of the same tables, so '
        'their data has two owners.',
    correctionMessage:
        'Initialize them in one service that owns the tables, and read them through its contract everywhere else.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// `ServicesTables.initialize(`, as text.
  static final RegExp _initialization = RegExp(r'\bServicesTables\s*\.\s*initialize\s*\(');

  /// The rule, as the plugin registers it.
  ServiceSingleDatabase() : super(code: code, description: 'One service of the package initializes its database.');

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) =>
      registry.addCompilationUnit(this, _Visitor(rule: this, context: context));

  /// The paths, relative to `lib/`, of the hand-written files of the
  /// package of [file] other than [file] that set up the tables.
  static List<String> otherInitializationsOf(File file) {
    var folder = file.parent;
    while (!folder.getFile('pubspec.yaml').exists) {
      final parent = folder.parent;
      if (parent.path == folder.path) return const <String>[];
      folder = parent;
    }
    final lib = folder.getFolder('lib');
    final found = <String>[];
    void read(Folder current) {
      for (final child in current.getChildren()) {
        if (child is Folder) {
          read(child);
        } else if (child is File &&
            child.path != file.path &&
            child.path.endsWith('.dart') &&
            !child.path.endsWith('.g.dart') &&
            _initialization.hasMatch(child.readAsStringSync())) {
          found.add(child.path.substring(lib.path.length + 1).replaceAll(r'\', '/'));
        }
      }
    }

    if (lib.exists) read(lib);
    return found..sort();
  }
}

/// Reports the tables set up against [ServiceSingleDatabase].
final class _Visitor extends RuleVisitor<ServiceSingleDatabase> {
  _Visitor({required super.rule, required super.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final file = context.currentUnit?.file;
    if (ServiceSource.of(node) == null || file == null) return;
    final initializations = _Initializations();
    node.accept(initializations);
    if (initializations.calls.isEmpty) return;
    final others = ServiceSingleDatabase.otherInitializationsOf(file);
    if (others.isEmpty) return;
    for (final call in initializations.calls) {
      rule.reportAtNode(call, arguments: <Object>[others.map((other) => "'lib/$other'").join(', ')]);
    }
  }
}

/// Collects the calls of `ServicesTables.initialize()`, each a lease of the
/// tables.
final class _Initializations extends RecursiveAstVisitor<void> {
  final List<MethodInvocation> calls = <MethodInvocation>[];

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final target = node.target;
    if (target is SimpleIdentifier && target.name == 'ServicesTables' && node.methodName.name == 'initialize') {
      calls.add(node);
    }
    super.visitMethodInvocation(node);
  }
}
