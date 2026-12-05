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

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:caleb_ci/src/checks/finding.dart';
import 'package:caleb_ci/src/repository.dart';

/// Checks that no hand-written Dart file uses a record: no record type
/// `(int, String)`, no record literal `(a, b)`, no record pattern
/// `final (a, b) = ...`, and no `.indexed`, which yields records.
///
/// The repository models a value made of several parts with a small class
/// whose fields have names and doc comments. The files are parsed, not
/// searched with a regular expression, so a parenthesized expression or a
/// record written inside a string is not a finding.
final class RecordCheck implements RepositoryCheck {
  /// The record check.
  const RecordCheck();

  @override
  String get name => 'No record';

  @override
  List<Finding> run(Repository repository) => <Finding>[
    for (final path in repository.files())
      if (path.endsWith('.dart'))
        ...check(path: path, source: repository.read(path)),
  ];

  /// The findings of the file at [path], whose text is [source].
  List<Finding> check({required String path, required String source}) {
    if (isGeneratedDart(path: path, source: source)) return const <Finding>[];
    final unit = parseString(content: source, throwIfDiagnostics: false).unit;
    final visitor = _RecordVisitor(unit: unit, path: path);
    unit.accept(visitor);
    return visitor.findings;
  }
}

/// The visitor that collects every record of one file.
final class _RecordVisitor extends RecursiveAstVisitor<void> {
  final CompilationUnit unit;
  final String path;
  final List<Finding> findings = <Finding>[];

  _RecordVisitor({required this.unit, required this.path});

  void _add({required AstNode node, required String kind}) {
    final line = unit.lineInfo.getLocation(node.offset).lineNumber;
    final source = node.toSource().replaceAll('\n', ' ');
    final excerpt = source.length > 60
        ? '${source.substring(0, 60)}...'
        : source;
    findings.add(Finding(path: path, line: line, message: '$kind: $excerpt'));
  }

  @override
  void visitRecordTypeAnnotation(RecordTypeAnnotation node) {
    _add(node: node, kind: 'record type');
    super.visitRecordTypeAnnotation(node);
  }

  @override
  void visitRecordLiteral(RecordLiteral node) {
    _add(node: node, kind: 'record literal');
    super.visitRecordLiteral(node);
  }

  @override
  void visitRecordPattern(RecordPattern node) {
    _add(node: node, kind: 'record pattern');
    super.visitRecordPattern(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    if (node.propertyName.name == 'indexed') {
      _add(node: node, kind: '.indexed');
    }
    super.visitPropertyAccess(node);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (node.identifier.name == 'indexed') {
      _add(node: node, kind: '.indexed');
    }
    super.visitPrefixedIdentifier(node);
  }
}
