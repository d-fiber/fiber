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
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_lint/src/analysis/library/fiber_packages.dart';
import 'package:fiber_lint/src/analysis/library/package_names.dart';
import 'package:fiber_lint/src/analysis/members/inherited_member.dart';
import 'package:fiber_lint/src/analysis/members/setup.dart';
import 'package:fiber_lint/src/analysis/names/boolean_declaration.dart';
import 'package:fiber_lint/src/base/rule/code_rule.dart';
import 'package:fiber_lint/src/base/rule/rule_visitor.dart';

/// A warning on an `initialize` that returns a value, or whose class has no
/// `Observable<bool> isInitialized`: a class set up by `initialize` says
/// when it is, and `initialize` returns nothing, unless it is the static
/// factory that returns the instance, ready.
///
/// The two forms of a lifecycle:
///
/// - one instance per process: the lifecycle is static,
///   `Mailer.initialize(...)` with `static Observable<bool> isInitialized`.
///   A test or a widget waits for the setup the same way on every class,
///   `isInitialized.stream`, and the setup has one outcome to read: it
///   completed, or it threw;
/// - several instances per process: a static factory,
///   `final mailer = await Mailer.initialize(...)`, returns an instance
///   that is ready to use, so it has no `isInitialized`. A refused input
///   throws; the factory never returns `false` or `null`.
///
/// Bad, then good:
///
/// ```dart
/// final class Mailer {
///   static Future<bool> initialize(Uri server) async { ... }
/// }
///
/// final class Mailer {
///   static Observable<bool> get isInitialized => _isInitialized;
///
///   static Future<void> initialize(Uri server) async { ... }
/// }
///
/// final class Mailer {
///   Mailer._(this._connection);
///
///   static Future<Mailer> initialize(Uri server) async => Mailer._(await connect(server));
/// }
/// ```
///
/// Read on every class, mixin and extension type that declares a method
/// named `initialize`, static or not:
///
/// - a static `initialize` that returns its own class, as `Mailer` or
///   `Future<Mailer>`, is the static factory, and is left alone;
/// - any other `initialize` that returns anything but `void`,
///   `Future<void>` or `FutureOr<void>`, as `Future<bool>`, is reported;
/// - otherwise the class is reported when neither it, nor a class it
///   extends, implements or mixes in, has a getter or a field named
///   `isInitialized` of type `Observable<bool>`, static when `initialize` is
///   static. `Initializable` of fiber_observable gives it.
///
/// An `initialize` written without a return type is read for the flag
/// only: `always_declare_return_types` asks for the type.
///
/// Left alone:
///
/// - an `initialize` that overrides another one;
/// - the files of a Pigeon input and the generated files;
/// - the packages that have no `Observable` to give: those that neither
///   are fiber_observable, nor depend on it, nor depend on an umbrella
///   package that exports it, as fiber_app. A file of `lib` reads the
///   `dependencies` only, a test or a tool the `dev_dependencies` too.
final class InitializedFlag extends CodeRule {
  /// The diagnostic: `{0}` is the class, `{1}` what is wrong and `{2}` what
  /// to do.
  static const LintCode code = LintCode(
    'initialized_flag',
    "'{0}' {1}.",
    correctionMessage: '{2}',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugins register it.
  InitializedFlag()
    : super(code: code, description: "A class with 'initialize' exposes 'Observable<bool> isInitialized'.");

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(rule: this, context: context);
    registry
      ..addClassDeclaration(this, visitor)
      ..addMixinDeclaration(this, visitor)
      ..addExtensionTypeDeclaration(this, visitor);
  }
}

/// Reports the classes that break [InitializedFlag].
final class _Visitor extends RuleVisitor<InitializedFlag> {
  static const String _returnsValue = "has an 'initialize' that returns a value";
  static const String _returnNothing =
      "Make 'initialize' return 'void' or 'Future<void>', with 'isInitialized' saying the setup completed, or, "
      "for several instances, make it a static factory that returns the ready instance, as 'Future<{0}>'. A "
      'failure is an error it throws.';
  static const String _lacksFlag = "has 'initialize' but no 'isInitialized'";
  static const String _exposeStaticFlag = "Expose 'static Observable<bool> get isInitialized'.";
  static const String _exposeFlag = "Mix in 'Initializable', or expose 'Observable<bool> get isInitialized'.";

  /// Whether the package of the file checked can give an `Observable`,
  /// read once for the file.
  late final bool _hasObservable = _readHasObservable();

  _Visitor({required super.rule, required super.context});

  @override
  void visitClassDeclaration(ClassDeclaration node) =>
      _check(element: node.declaredFragment?.element, members: node.body.members);

  @override
  void visitMixinDeclaration(MixinDeclaration node) =>
      _check(element: node.declaredFragment?.element, members: node.body.members);

  @override
  void visitExtensionTypeDeclaration(ExtensionTypeDeclaration node) =>
      _check(element: node.declaredFragment?.element, members: node.body.members);

  void _check({required InterfaceElement? element, required List<ClassMember> members}) {
    final unit = context.currentUnit;
    if (element == null || unit == null || isGenerated || isPigeonInput(unit.unit) || !_hasObservable) return;
    for (final member in members) {
      final method = member is MethodDeclaration ? member.declaredFragment?.element : null;
      if (member is! MethodDeclaration ||
          method == null ||
          member.isGetter ||
          member.isSetter ||
          member.name.lexeme != initializeName ||
          overridesInherited(method)) {
        continue;
      }
      final owner = element.name ?? '';
      if (method.isStatic && _returnsOwner(type: method.returnType, element: element)) continue;
      if (member.returnType != null && !_returnsNothing(method.returnType)) {
        final fix = _returnNothing.replaceFirst('{0}', owner);
        rule.reportAtToken(member.name, arguments: <Object>[owner, _returnsValue, fix]);
      } else if (!_hasFlag(element: element, isStatic: method.isStatic)) {
        final fix = method.isStatic ? _exposeStaticFlag : _exposeFlag;
        rule.reportAtToken(member.name, arguments: <Object>[owner, _lacksFlag, fix]);
      }
    }
  }

  /// Whether the package of the file checked is fiber_observable, or
  /// depends on it, directly or through an umbrella package that exports
  /// it.
  bool _readHasObservable() {
    final file = context.currentUnit?.file;
    if (file == null) return false;
    return enclosingPackageNames(file).contains(observablePackage) ||
        dependenciesSeenBy(file).contains(observablePackage) ||
        exportedByUmbrellas(context).contains(observablePackage);
  }

  static bool _returnsNothing(DartType type) => awaitedType(type) is VoidType;

  /// Whether [type], once awaited, is the class [element] itself, whatever
  /// its type arguments: the static factory.
  static bool _returnsOwner({required DartType type, required InterfaceElement element}) {
    final value = awaitedType(type);
    return value is InterfaceType && value.element == element;
  }

  /// Whether [element], or for an instance flag one of its supertypes, has a
  /// getter `isInitialized` of type `Observable<bool>`.
  static bool _hasFlag({required InterfaceElement element, required bool isStatic}) {
    final owners = isStatic
        ? <InterfaceElement>[element]
        : <InterfaceElement>[element, ...element.allSupertypes.map((type) => type.element)];
    return owners.any((owner) {
      final getter = owner.getGetter(isInitializedName);
      return getter != null && getter.isStatic == isStatic && isObservableBoolean(getter.returnType);
    });
  }
}
