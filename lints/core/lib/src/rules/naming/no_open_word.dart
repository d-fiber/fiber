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
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_lint/src/analysis/library/own_element.dart';
import 'package:fiber_lint/src/analysis/members/inherited_member.dart';
import 'package:fiber_lint/src/analysis/members/serialized_field.dart';
import 'package:fiber_lint/src/analysis/members/setup.dart';
import 'package:fiber_lint/src/analysis/names/boolean_declaration.dart';
import 'package:fiber_lint/src/analysis/names/name_words.dart';
import 'package:fiber_lint/src/base/rule/code_rule.dart';
import 'package:fiber_lint/src/base/rule/rule_visitor.dart';

/// A warning on a function, a method or a constructor named with `open`:
/// what sets an object up is `initialize`, and the other senses of `open`
/// have their own word, `connect`, `start`, `unseal`. Only what the user
/// sees opening keeps it, as a page, a settings screen or a route.
///
/// One word per meaning: `open` says neither whether an object is set up,
/// a socket connected, a session started or a value decrypted.
///
/// Bad, then good:
///
/// ```dart
/// final class TasksDao {
///   static Future<TasksDao> open({required String path}) async { ... }
///   void close() { ... }
/// }
/// final dao = await TasksDao.open(path: path);
/// final text = box.open(sealed);
///
/// final class TasksDao with Initializable {
///   Future<void> initialize({required String path}) => initializing(() async { ... });
///   Future<void> dispose() => disposing(() async { ... });
/// }
/// final dao = TasksDao();
/// await dao.initialize(path: path);
/// final text = box.unseal(sealed);
/// ```
///
/// A name holds `open` when one of its words, cut at each `_` and where the
/// case changes, is `open`, `opens`, `opened`, `opening` or `opener`.
/// Reported, when the name is public:
///
/// - a method, static or not, of a class, a mixin, an enum, an extension or
///   an extension type, as `ValueVault.open()` or `FileSeals.openWith()`;
/// - a named constructor, a factory too, as `factory Tree.open()`;
/// - a top-level function, as `openMediaCache()`;
/// - a getter or a field named `isOpen` or `isOpened`, of type `bool` or
///   `Observable<bool>`, on a class that declares `initialize`: the class
///   exposes `Observable<bool> isInitialized` instead.
///
/// The correction follows the shape: a static method that builds its class
/// and a named constructor become the unnamed constructor and
/// `initialize()`, a method next to `initialize` does its work in it, and
/// anything else is named after what it does.
///
/// Not reported, as `open` there is what the user sees opening:
///
/// - a member of a widget, a `State`, a `Route` or a `NavigatorObserver` of
///   Flutter, or of a class that extends one;
/// - a member of a type whose name holds `route`, `router`, `navigation` or
///   `navigator`, as `RouteNavigation.open(location)`;
/// - a name whose words after `open` name something shown, as
///   `openSettings`, `openPage`, `openThread` or `openInBrowser`: one of
///   [NoOpenWord.shownWords].
///
/// Not reported either:
///
/// - a private name, and a test of `test_reflective_loader`, named `test_`
///   and what it checks;
/// - `openRead` and `openWrite`, which mirror `File` of `dart:io`;
///   `OpenId`, `OpenID` or `openId`, a proper noun; a name that holds the
///   name of this rule, as `NoOpenWord`;
/// - a member of a class that holds functions or pointers of `dart:ffi`, a
///   binding whose names mirror those of C, as `open(path, flags)`;
/// - a member that overrides another one, as the overridden member is
///   reported where it is declared, or its name is imposed by another
///   package; a getter or a field other than the flags above, as the `bool
///   isOpen` of a panel;
/// - the files of a Pigeon input, the fields of a `@Json` model, a `@Table`,
///   a `@DatabaseView` or a `@Job`, and the generated files.
final class NoOpenWord extends CodeRule {
  /// The diagnostic: `{0}` is the name, `{1}` what to do.
  static const LintCode code = LintCode(
    'no_open_word',
    "'{0}' is named with 'open', which does not say what it does.",
    correctionMessage: '{1}',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The words that say `open`.
  static const List<String> words = <String>['open', 'opens', 'opened', 'opening', 'opener'];

  /// The names that mirror `File` of `dart:io`.
  static const List<String> fileMirrors = <String>['openRead', 'openWrite'];

  /// The names of the flags of the setup that `isInitialized` replaces.
  static const List<String> flags = <String>['isOpen', 'isOpened'];

  /// The teardowns that tell a class is set up.
  static const List<String> teardowns = <String>['close', 'dispose'];

  /// The words, after `open` in a name, of what the user sees opening.
  static const List<String> shownWords = <String>[
    'browser',
    'dialog',
    'drawer',
    'link',
    'menu',
    'modal',
    'overlay',
    'page',
    'panel',
    'popup',
    'route',
    'screen',
    'settings',
    'sheet',
    'tab',
    'thread',
    'url',
    'window',
  ];

  /// The words, in the name of a type, of the navigation between pages.
  static const List<String> navigationWords = <String>['navigation', 'navigator', 'route', 'router'];

  /// The classes of Flutter whose members open what the user sees.
  static const List<String> shownTypes = <String>['NavigatorObserver', 'Route', 'State', 'Widget'];

  /// The words of the name of this rule, which a name may hold.
  static const List<String> ownName = <String>['no', 'open', 'word'];

  /// The prefix of the tests of `test_reflective_loader`.
  static const String testPrefix = 'test_';

  /// What to do with a static method or a function that builds and sets up.
  static const String constructThenInitialize = "Construct it, then call 'initialize()' on it.";

  /// What to do with a named constructor.
  static const String unnamedThenInitialize = "Build it with its unnamed constructor, then call 'initialize()' on it.";

  /// What to do with a method that sets up next to `initialize`.
  static const String setUpInInitialize = "Do the setup in 'initialize()'.";

  /// What to do with a flag of the setup.
  static const String exposeInitialized = "Expose 'Observable<bool> isInitialized' instead.";

  /// What to do with any other `open`.
  static const String nameWhatItDoes =
      "Name it after what it does: 'initialize' sets up, 'connect' reaches a file or a socket, 'start' begins a "
      "session or a run, 'unseal' decrypts, 'show' opens what the user sees.";

  /// The rule, as the plugins register it.
  NoOpenWord() : super(code: code, description: "A name says what it does, not 'open'.");

  /// Whether [name] says `open`, and is neither a mirror of `dart:io`, nor
  /// `OpenId`, nor the name of this rule.
  static bool saysOpen(String name) {
    if (fileMirrors.contains(bareName(name))) return false;
    final split = nameWords(name);
    if (holdsSequence(words: split, sequence: ownName)) return false;
    for (var index = 0; index < split.length; index++) {
      final isOpenId = split[index] == 'open' && index + 1 < split.length && split[index + 1] == 'id';
      if (words.contains(split[index]) && !isOpenId) return true;
    }
    return false;
  }

  /// Whether a word of [name] after its `open` is one of [shownWords], as
  /// in `openSettings` or `openInBrowser`.
  static bool opensWhatIsShown(String name) {
    final split = nameWords(name);
    final start = split.indexWhere(words.contains);
    return start >= 0 && split.skip(start + 1).any(shownWords.contains);
  }

  /// Whether [name] is one the rule reads: public, not a test, saying
  /// `open` in a sense other than what the user sees.
  static bool isReported(String name) =>
      !Identifier.isPrivateName(name) && !name.startsWith(testPrefix) && saysOpen(name) && !opensWhatIsShown(name);

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(rule: this, context: context);
    registry
      ..addMethodDeclaration(this, visitor)
      ..addConstructorDeclaration(this, visitor)
      ..addFunctionDeclaration(this, visitor)
      ..addFieldDeclaration(this, visitor);
  }
}

/// Reports the declarations that break [NoOpenWord].
final class _Visitor extends RuleVisitor<NoOpenWord> {
  _Visitor({required super.rule, required super.context});

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    final element = node.declaredFragment?.element;
    final owner = element?.enclosingElement;
    if (!_isChecked || element == null || overridesInherited(element)) return;
    final name = node.name.lexeme;
    final interface = owner is InterfaceElement ? owner : null;
    if (node.isGetter) {
      if (NoOpenWord.flags.contains(name) && declaresInitialize(interface) && _isFlag(element.returnType)) {
        _report(name: node.name, fix: NoOpenWord.exposeInitialized);
      }
      return;
    }
    if (node.isSetter || node.isOperator || !NoOpenWord.isReported(name)) return;
    final type = owner is ExtensionElement ? owner.extendedType.element : interface;
    if (_isShownOrNavigation(type is InterfaceElement ? type : null) || _isFfiBinding(interface)) return;
    if (element.isStatic && interface != null && _builds(type: element.returnType, element: interface)) {
      _report(name: node.name, fix: NoOpenWord.constructThenInitialize);
    } else if (!element.isStatic && declaresInitialize(interface)) {
      _report(name: node.name, fix: NoOpenWord.setUpInInitialize);
    } else {
      _report(name: node.name, fix: NoOpenWord.nameWhatItDoes);
    }
  }

  @override
  void visitConstructorDeclaration(ConstructorDeclaration node) {
    final name = node.name;
    final owner = node.declaredFragment?.element.enclosingElement;
    if (!_isChecked || name == null || !NoOpenWord.isReported(name.lexeme)) return;
    if (_isShownOrNavigation(owner) || _isFfiBinding(owner)) return;
    _report(name: name, fix: NoOpenWord.unnamedThenInitialize);
  }

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    if (!_isChecked || node.parent is! CompilationUnit || node.isGetter || node.isSetter) return;
    if (!NoOpenWord.isReported(node.name.lexeme)) return;
    final returned = node.declaredFragment?.element.returnType;
    final built = returned == null ? null : awaitedType(returned);
    final isSetUp = built is InterfaceType && _isOwnSetUpClass(built.element);
    _report(name: node.name, fix: isSetUp ? NoOpenWord.constructThenInitialize : NoOpenWord.nameWhatItDoes);
  }

  @override
  void visitFieldDeclaration(FieldDeclaration node) {
    final owner = node.parent?.parent;
    final element = switch (owner) {
      ClassDeclaration() => owner.declaredFragment?.element,
      MixinDeclaration() => owner.declaredFragment?.element,
      ExtensionTypeDeclaration() => owner.declaredFragment?.element,
      _ => null,
    };
    if (!_isChecked || element == null || !declaresInitialize(element)) return;
    for (final variable in node.fields.variables) {
      final field = variable.declaredFragment?.element;
      if (!NoOpenWord.flags.contains(variable.name.lexeme) ||
          field == null ||
          overridesInherited(field) ||
          isSerializedField(field) ||
          !_isFlag(field.type)) {
        continue;
      }
      _report(name: variable.name, fix: NoOpenWord.exposeInitialized);
    }
  }

  /// Whether the file is one the rule reads: neither generated nor a Pigeon
  /// input.
  bool get _isChecked {
    final unit = context.currentUnit;
    return unit != null && !isGenerated && !isPigeonInput(unit.unit);
  }

  void _report({required Token name, required String fix}) =>
      rule.reportAtToken(name, arguments: <Object>[name.lexeme, fix]);

  /// Whether [type] is, or extends, one of [NoOpenWord.shownTypes] of
  /// Flutter, or its name holds one of [NoOpenWord.navigationWords].
  static bool _isShownOrNavigation(InterfaceElement? type) {
    if (type == null) return false;
    if (nameWords(type.name ?? '').any(NoOpenWord.navigationWords.contains)) return true;
    return <InterfaceElement>[type, ...type.allSupertypes.map((supertype) => supertype.element)].any(
      (candidate) =>
          NoOpenWord.shownTypes.contains(candidate.name) &&
          candidate.library.uri.toString().startsWith('package:flutter/'),
    );
  }

  /// Whether [type] has a field that holds a function or a pointer of
  /// `dart:ffi`: a binding of C, whose names mirror those of C.
  static bool _isFfiBinding(InterfaceElement? type) => type != null && type.fields.any((field) => _isFfi(field.type));

  /// Whether [type] is a type of `dart:ffi`, or a function or a generic
  /// type that takes or gives one.
  static bool _isFfi(DartType type) {
    if (type is FunctionType) {
      return _isFfi(type.returnType) || type.formalParameters.any((parameter) => _isFfi(parameter.type));
    }
    if (type is! InterfaceType) return false;
    return type.element.library.uri.toString() == 'dart:ffi' || type.typeArguments.any(_isFfi);
  }

  /// Whether [type] is [element], or a `Future` of it.
  static bool _builds({required DartType type, required InterfaceElement element}) {
    final built = awaitedType(type);
    return built is InterfaceType && built.element == element;
  }

  /// Whether [element] is a class of the package with a `close` or a
  /// `dispose` method, its own or one it inherits.
  bool _isOwnSetUpClass(InterfaceElement element) {
    if (!isOwnElement(element: element, context: context)) return false;
    final owners = <InterfaceElement>[element, ...element.allSupertypes.map((type) => type.element)];
    return owners.any((owner) => NoOpenWord.teardowns.any((name) => owner.getMethod(name) != null));
  }

  /// Whether [type] is `bool` or `Observable<bool>`.
  static bool _isFlag(DartType type) => type.isDartCoreBool || isObservableBoolean(type);
}
