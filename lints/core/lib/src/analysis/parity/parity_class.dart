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

import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';

/// A class that mixes in `Parity` of fiber_parity, with the fields its `props` should name and those it
/// does name.
///
/// The rules `parity_missing_prop` and `parity_unknown_prop` report
/// what differs, and the fix `WriteParityProps` writes the method again:
///
/// ```dart
/// final parity = ParityClass.of(classDeclaration);
/// for (final field in parity?.missing ?? const <FieldElement>[]) {
///   print(field.name);
/// }
/// ```
final class ParityClass {
  /// The declaration of the class.
  final ClassDeclaration declaration;

  /// The element of the class.
  final ClassElement element;

  /// The `props` the class declares, or `null` when it inherits it.
  final MethodDeclaration? props;

  /// The fields declared by the class that `props` should name, in their
  /// order.
  final List<FieldElement> ownFields;

  /// The fields declared by the superclasses that mix in `Parity` too, the
  /// topmost first, that `props` names when it does not call
  /// `super.props`.
  final List<FieldElement> inheritedFields;

  /// Whether a superclass below `Parity` declares a `props` with a body,
  /// which `super.props(props)` calls.
  final bool isSuperclassWithProps;

  /// Whether [props] calls `super.props`.
  final bool isCallingSuper;

  /// The names that the `props` above the class give before it, when the
  /// class inherits its `props` or calls `super.props`: those of its mixins
  /// and superclasses, nearest first, up to the first one that does not call
  /// `super.props`. A field that overrides the getter such a `props` reads is
  /// already given, as `spacing` of a style that mixes in a `HasSpacing`
  /// whose `props` writes `props.value(name: 'spacing', value: spacing)`.
  final List<String> namesGivenAbove;

  /// The fields of the class that its getters read when a `props` above
  /// gives the value of that getter, as `track` read by `parts` of a style
  /// whose `ComposedStyle.props` writes `props.value(name: 'parts', value:
  /// parts)`: the field reaches `props` through the getter. Empty unless
  /// [namesGivenAbove] applies.
  final List<FieldElement> fieldsReadThroughGetters;

  /// Each `props.value(name: 'name', value: value)` of [props], in order,
  /// or `props.value('name', value)` of fiber_parity 2.
  final List<WrittenProp> written;

  /// Whether `ParityProps.value` of the fiber_parity the package resolves
  /// takes its name and its value by name, as fiber_parity 3 does:
  /// `props.value(name: 'id', value: id)`. fiber_parity 2 takes them in
  /// order, `props.value('id', id)`.
  final bool isValueNamed;

  /// The name of the library of `Parity`.
  static const String library = 'package:fiber_parity/';

  const ParityClass._({
    required this.declaration,
    required this.element,
    required this.props,
    required this.ownFields,
    required this.inheritedFields,
    required this.isSuperclassWithProps,
    required this.isCallingSuper,
    required this.namesGivenAbove,
    required this.fieldsReadThroughGetters,
    required this.written,
    required this.isValueNamed,
  });

  /// The class of [declaration] when it mixes in `Parity`, or `null`.
  static ParityClass? of(ClassDeclaration declaration) {
    final fragment = declaration.declaredFragment;
    final element = fragment?.element;
    if (element == null || !_isParity(element)) return null;
    final props = _propsOf(declaration);
    final inherited = <FieldElement>[];
    var isSuperclassWithProps = false;
    for (final superclass in _paritySuperclasses(element)) {
      inherited.insertAll(0, _comparedFields(superclass));
      final method = superclass.getMethod('props');
      if (method != null && !method.isAbstract) isSuperclassWithProps = true;
    }
    final body = props?.body;
    final isCallingSuper = body != null && _callsSuper(body);
    final above = props == null || isCallingSuper ? _readAbove(element) : _NameCollector();
    return ParityClass._(
      declaration: declaration,
      element: element,
      props: props,
      ownFields: _comparedFields(element),
      inheritedFields: inherited,
      isSuperclassWithProps: isSuperclassWithProps,
      isCallingSuper: isCallingSuper,
      namesGivenAbove: above.names,
      fieldsReadThroughGetters: _fieldsReadByGetters(declaration: declaration, getters: above.reads),
      written: body == null ? const <WrittenProp>[] : WrittenProp.allIn(body),
      isValueNamed: _isValueNamed(element),
    );
  }

  /// Whether `ParityProps.value`, read from the `props` of the `Parity` that
  /// [element] mixes in, takes named parameters; `true` when it cannot be
  /// read.
  static bool _isValueNamed(ClassElement element) {
    final parity = element.allSupertypes.where(_isParityType).firstOrNull;
    final props = parity?.element.getMethod('props')?.formalParameters.firstOrNull?.type;
    if (props is! InterfaceType) return true;
    final first = props.element.getMethod('value')?.formalParameters.firstOrNull;
    return first == null || first.isNamed;
  }

  /// Whether the code of the class cannot name [field], a private field
  /// of a superclass declared in another library.
  bool isHidden(FieldElement field) => field.isPrivate && field.library != element.library;

  /// Whether a superclass declares a field that the class cannot name, so
  /// that only `super.props(props)` gives it.
  bool get hasHiddenInheritedFields => inheritedFields.any(isHidden);

  /// Whether [field] carries `@ParityIgnore()`.
  static bool isIgnored(FieldElement field) => field.metadata.annotations.any((annotation) {
    final constructor = annotation.element;
    if (constructor is! ConstructorElement) return false;
    final owner = constructor.enclosingElement;
    return owner.name == 'ParityIgnore' && owner.library.uri.toString().startsWith(library);
  });

  /// The fields that `props` should name and does not, those of the class
  /// first.
  ///
  /// A class that inherits its `props` only owes its own fields; one that
  /// calls `super.props` too; any other one owes those of its superclasses
  /// that mix in `Parity` as well.
  List<FieldElement> get missing {
    if (props == null && !isSuperclassWithProps) return const <FieldElement>[];
    final isInheriting = props == null || isCallingSuper && isSuperclassWithProps;
    final named = <FieldElement>{
      for (final prop in written)
        if (prop.field case final FieldElement field) field.baseElement,
    };
    return <FieldElement>[
      for (final field in <FieldElement>[...ownFields, if (!isInheriting) ...inheritedFields])
        if (!named.contains(field.baseElement) && !(isInheriting && _isGivenAbove(field))) field,
    ];
  }

  /// Whether a `props` above gives [field], by its name or through a getter
  /// of the class that reads it.
  bool _isGivenAbove(FieldElement field) =>
      namesGivenAbove.contains(field.name) ||
      fieldsReadThroughGetters.any((read) => read.baseElement == field.baseElement);

  /// The props of [props] that do not name a field as they should, with
  /// what is wrong with each.
  List<UnknownProp> get unknown {
    final seen = <FieldElement>{};
    final unknown = <UnknownProp>[];
    for (final prop in written) {
      final field = prop.field?.baseElement;
      final problem = switch (field) {
        null => UnknownPropProblem.notAField,
        _ when isIgnored(field) => UnknownPropProblem.ignored,
        _ when !seen.add(field) => UnknownPropProblem.repeated,
        _ when !prop.hasNameOf(field) => UnknownPropProblem.otherName,
        _ => null,
      };
      if (problem != null) {
        unknown.add(UnknownProp(prop: prop, problem: problem));
      }
    }
    return unknown;
  }

  /// What the `props` that the `props` of [element] reaches through
  /// `super.props` write, nearest first: those of its mixins, the last one
  /// first, then its superclass and its mixins, and so on, up to the first
  /// `props` that does not call `super.props`. The collector holds the names
  /// given and the names the values read.
  static _NameCollector _readAbove(ClassElement element) {
    final collector = _NameCollector();
    for (final above in _propsChainAbove(element)) {
      final method = above.getMethod('props');
      if (method == null || method.isAbstract) continue;
      final declaration = _declarationOf(method);
      if (declaration == null) break;
      declaration.body.accept(collector);
      if (!_callsSuper(declaration.body)) break;
    }
    return collector;
  }

  /// The fields of the class of [declaration] that its getters named in
  /// [getters] read, as `track` in
  /// `List<Part<SwitchPart>> get parts => [if (track case final track?) ...]`.
  static List<FieldElement> _fieldsReadByGetters({
    required ClassDeclaration declaration,
    required List<String> getters,
  }) {
    if (getters.isEmpty) return const <FieldElement>[];
    final finder = _FieldReadFinder();
    for (final member in declaration.body.members) {
      if (member is MethodDeclaration && member.isGetter && !member.isStatic && getters.contains(member.name.lexeme)) {
        member.body.accept(finder);
      }
    }
    return finder.fields;
  }

  /// The classes and mixins whose `props` the `props` of [element] reaches
  /// by `super.props`, nearest first, down to `Parity`.
  static List<InterfaceElement> _propsChainAbove(ClassElement element) {
    final chain = <InterfaceElement>[];
    InterfaceElement current = element;
    while (true) {
      for (final mixin in current.mixins.reversed) {
        if (_isParityType(mixin)) return chain;
        chain.add(mixin.element);
      }
      final supertype = current.supertype;
      if (supertype == null || _isParityType(supertype)) return chain;
      current = supertype.element;
      chain.add(current);
    }
  }

  /// The parsed declaration of [method], read from its library, or `null`
  /// when it cannot be read.
  static MethodDeclaration? _declarationOf(MethodElement method) {
    final fragment = method.firstFragment;
    final offset = fragment.nameOffset;
    final library = method.library;
    if (offset == null) return null;
    final parsed = library.session.getParsedLibraryByElement(library);
    if (parsed is! ParsedLibraryResult) return null;
    final path = fragment.libraryFragment.source.fullName;
    for (final unit in parsed.units) {
      if (unit.path != path) continue;
      final finder = _MethodAtFinder(offset);
      unit.unit.accept(finder);
      return finder.method;
    }
    return null;
  }

  static bool _isParity(InterfaceElement element) => element.allSupertypes.any(_isParityType);

  static bool _isParityType(InterfaceType type) =>
      type.element.name == 'Parity' && type.element.library.uri.toString().startsWith(library);

  /// The superclasses of [element] that mix in `Parity` themselves, the
  /// nearest first.
  static List<InterfaceElement> _paritySuperclasses(ClassElement element) {
    final superclasses = <InterfaceElement>[];
    var type = element.supertype;
    while (type != null && !_isParityType(type) && _isParity(type.element)) {
      superclasses.add(type.element);
      type = type.element.supertype;
    }
    return superclasses;
  }

  /// The instance fields [element] declares, without those marked
  /// `@ParityIgnore()`.
  static List<FieldElement> _comparedFields(InterfaceElement element) => <FieldElement>[
    for (final field in element.fields)
      if (!field.isStatic && (field.isOriginDeclaration || field.isOriginDeclaringFormalParameter) && !isIgnored(field))
        field,
  ];

  static MethodDeclaration? _propsOf(ClassDeclaration declaration) {
    for (final member in declaration.body.members) {
      if (member is MethodDeclaration &&
          !member.isStatic &&
          !member.isGetter &&
          !member.isSetter &&
          member.name.lexeme == 'props') {
        return member;
      }
    }
    return null;
  }

  static bool _callsSuper(FunctionBody body) {
    final finder = _SuperPropsFinder();
    body.accept(finder);
    return finder.isFound;
  }
}

/// One `props.value(name: 'name', value: value)` of a `props` method.
final class WrittenProp {
  /// The call, `props.value(name: 'name', value: value)` or
  /// `..value(name: 'name', value: value)`, or the same calls of fiber_parity
  /// 2 with the name and the value in order.
  final MethodInvocation node;

  /// The name given, or `null` when it is not a literal text.
  final String? name;

  /// The field the value reads, or `null` when it reads something else. An
  /// abstract getter counts as a field: the class leaves its value to its
  /// subclasses, which give it with a field or a getter of their own, as
  /// `parts` of a style made of parts.
  final FieldElement? field;

  /// A prop of [node].
  const WrittenProp({required this.node, required this.name, required this.field});

  /// Every prop written in [body], in order.
  static List<WrittenProp> allIn(AstNode body) {
    final collector = _PropsCollector();
    body.accept(collector);
    return collector.props;
  }

  /// Whether [name] is the name of [field], with or without its leading
  /// underscore.
  bool hasNameOf(FieldElement field) {
    final fieldName = field.name ?? '';
    return name == fieldName || fieldName.startsWith('_') && name == fieldName.substring(1);
  }

  /// The prop of [node] when it calls `value` of a `ParityProps`, or
  /// `null`.
  static WrittenProp? of(MethodInvocation node) {
    if (node.methodName.name != 'value') return null;
    final type = node.realTarget?.staticType;
    if (type is! InterfaceType || type.element.name != 'ParityProps') {
      return null;
    }
    final arguments = node.argumentList.arguments;
    if (arguments.length != 2) return null;
    final name = _argument(arguments: arguments, label: 'name', position: 0);
    final value = _argument(arguments: arguments, label: 'value', position: 1);
    if (value == null) return null;
    return WrittenProp(node: node, name: name is SimpleStringLiteral ? name.value : null, field: _fieldRead(value));
  }

  /// The argument labelled [label] of [arguments], as fiber_parity 3 takes
  /// it, or the one at [position] when none is labelled, as fiber_parity 2
  /// takes it.
  static Expression? _argument({required List<Argument> arguments, required String label, required int position}) {
    final named = arguments.whereType<NamedArgument>().toList();
    if (named.isEmpty) return arguments[position].argumentExpression;
    return named.where((argument) => argument.name.lexeme == label).firstOrNull?.argumentExpression;
  }

  static FieldElement? _fieldRead(Expression value) {
    final element = switch (value) {
      SimpleIdentifier() => value.element,
      PropertyAccess(target: ThisExpression() || SuperExpression()) => value.propertyName.element,
      _ => null,
    };
    if (element is! PropertyAccessorElement) return null;
    final variable = element.variable;
    if (variable is! FieldElement || variable.isStatic) return null;
    final isDeclared = variable.isOriginDeclaration || variable.isOriginDeclaringFormalParameter;
    return isDeclared || element is GetterElement && element.isAbstract ? variable : null;
  }
}

/// What is wrong with an [UnknownProp].
enum UnknownPropProblem {
  /// The value is not a field of the class: a getter with a body, a
  /// computation or anything else.
  notAField,

  /// The field is written a second time.
  repeated,

  /// The field is given under a name other than its own.
  otherName,

  /// The field carries `@ParityIgnore()`.
  ignored,
}

/// A prop of a `props` method that does not name a field as it should.
final class UnknownProp {
  /// The prop.
  final WrittenProp prop;

  /// What is wrong with it.
  final UnknownPropProblem problem;

  /// The [problem] of [prop].
  const UnknownProp({required this.prop, required this.problem});
}

/// Finds a call of `super.props`.
final class _SuperPropsFinder extends RecursiveAstVisitor<void> {
  bool isFound = false;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.target is SuperExpression && node.methodName.name == 'props') {
      isFound = true;
    }
    super.visitMethodInvocation(node);
  }
}

/// Collects the props written in a body.
final class _PropsCollector extends RecursiveAstVisitor<void> {
  final List<WrittenProp> props = <WrittenProp>[];

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final prop = WrittenProp.of(node);
    if (prop != null) props.add(prop);
    super.visitMethodInvocation(node);
  }
}

/// Finds the method declared at an offset.
final class _MethodAtFinder extends RecursiveAstVisitor<void> {
  final int offset;
  MethodDeclaration? method;

  _MethodAtFinder(this.offset);

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    if (node.name.offset == offset) method = node;
  }
}

/// Collects the literal names given to `value` in parsed bodies, as
/// `props.value(name: 'spacing', value: spacing)` or, of fiber_parity 2,
/// `props.value('spacing', spacing)`, and the names their values read, as
/// `spacing`, read without types.
final class _NameCollector extends RecursiveAstVisitor<void> {
  final List<String> names = <String>[];
  final List<String> reads = <String>[];

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final arguments = node.argumentList.arguments;
    if (node.methodName.name == 'value' && arguments.length == 2) {
      final named = arguments.whereType<NamedArgument>().toList();
      final name =
          (named.isEmpty ? arguments.first : named.where((argument) => argument.name.lexeme == 'name').firstOrNull)
              ?.argumentExpression;
      final value =
          (named.isEmpty ? arguments.last : named.where((argument) => argument.name.lexeme == 'value').firstOrNull)
              ?.argumentExpression;
      if (name is SimpleStringLiteral) names.add(name.value);
      final read = switch (value) {
        SimpleIdentifier() => value.name,
        PropertyAccess(target: ThisExpression()) => value.propertyName.name,
        _ => null,
      };
      if (read != null) reads.add(read);
    }
    super.visitMethodInvocation(node);
  }
}

/// Collects the instance fields a resolved body reads.
final class _FieldReadFinder extends RecursiveAstVisitor<void> {
  final List<FieldElement> fields = <FieldElement>[];

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final element = node.element;
    if (element is PropertyAccessorElement) {
      final variable = element.variable;
      if (variable is FieldElement && !variable.isStatic && !fields.contains(variable.baseElement)) {
        fields.add(variable.baseElement);
      }
    }
    super.visitSimpleIdentifier(node);
  }
}
