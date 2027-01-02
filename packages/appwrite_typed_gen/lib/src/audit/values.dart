import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/constant/value.dart';
import 'package:analyzer/dart/element/element.dart';

/// The strings an expression may be.
final class Values {
  /// Creates [Values].
  const Values(this.found, {required this.isComplete});

  /// One string that is known.
  Values.of(String value) : this({value}, isComplete: true);

  /// Nothing that can be told.
  static const unknown = Values({}, isComplete: false);

  /// The strings that were found.
  final Set<String> found;

  /// Whether there are no others.
  final bool isComplete;

  /// What either of the two may be.
  Values operator |(Values other) => Values(
    {...found, ...other.found},
    isComplete: isComplete && other.isComplete,
  );
}

/// Tells what strings the expressions of an application may be, such as the
/// id of a table that is a constant, a field the constructor sets or a
/// parameter of a helper.
///
/// It looks at where a value comes from and not at when: a parameter may be
/// whatever any call gives it.
final class ValueIndex {
  /// What a variable, a parameter or a getter gets its value from: an
  /// [Expression], or the [String] key of another of them.
  final _sources = <String, List<Object>>{};

  /// Takes what the code of [unit] gives to variables.
  void add(CompilationUnit unit) => unit.accept(_Sources(this));

  void _put(Element? to, Object? from) {
    if (to == null || from == null) return;
    (_sources[_keyOf(to)] ??= []).add(from);
  }

  /// What [expression] may be. What is not known in the middle of a string
  /// is `*` there.
  Values of(Expression? expression) => _of(expression, {});

  /// An element has another object in every package it is seen from, and one
  /// place in the sources.
  static String _keyOf(Element element) {
    final base = element.baseElement;
    if (base is PropertyAccessorElement) {
      final variable = base.variable;
      if (variable.firstFragment.nameOffset != null) return _keyOf(variable);
    }
    final fragment = base.firstFragment;
    return [
      fragment.libraryFragment?.source.uri ?? '',
      fragment.nameOffset ?? base.enclosingElement?.name ?? '',
      base.name ?? '',
      if (base is SetterElement) '=',
    ].join('#');
  }

  Values _of(Expression? expression, Set<String> seen) => switch (expression) {
    null => Values.unknown,
    SimpleStringLiteral(:final value) => Values.of(value),
    AdjacentStrings(:final strings) => _join([
      for (final string in strings) _of(string, seen),
    ]),
    StringInterpolation(:final elements) => _join([
      for (final element in elements)
        switch (element) {
          InterpolationString(:final value) => Values.of(value),
          InterpolationExpression(:final expression) => _of(expression, seen),
        },
    ]),
    BinaryExpression(
      :final leftOperand,
      :final rightOperand,
      :final operator,
    )
        when operator.lexeme == '+' =>
      _join([_of(leftOperand, seen), _of(rightOperand, seen)]),
    BinaryExpression(
      :final leftOperand,
      :final rightOperand,
      :final operator,
    )
        when operator.lexeme == '??' =>
      _of(leftOperand, seen) | _of(rightOperand, seen),
    ParenthesizedExpression(:final expression) => _of(expression, seen),
    PostfixExpression(:final operand) => _of(operand, seen),
    AsExpression(:final expression) => _of(expression, seen),
    AwaitExpression(:final expression) => _of(expression, seen),
    ConditionalExpression(:final thenExpression, :final elseExpression) =>
      _of(thenExpression, seen) | _of(elseExpression, seen),
    SwitchExpression(:final cases) =>
      cases
          .map((one) => _of(one.expression, seen))
          .fold(const Values({}, isComplete: true), (all, one) => all | one),
    PrefixedIdentifier(:final prefix, :final identifier) => _member(
      prefix,
      identifier,
      seen,
    ),
    PropertyAccess(:final target, :final propertyName) => _member(
      target,
      propertyName,
      seen,
    ),
    SimpleIdentifier(:final element) => _element(element, seen),
    MethodInvocation(:final target, :final methodName) =>
      _channel(expression, seen) ??
          (methodName.name == 'toString'
              ? _of(target, seen)
              : _element(methodName.element, seen)),
    _ => Values.unknown,
  };

  /// The member [name] of [target], which may be a constant object, such as
  /// a value of an enum with an `id`.
  Values _member(Expression? target, SimpleIdentifier name, Set<String> seen) {
    final constant = switch (target) {
      Identifier(:final element) => _constantOf(element),
      PropertyAccess(:final propertyName) => _constantOf(propertyName.element),
      _ => null,
    };
    if (constant != null) {
      if (name.name == 'name' && constant.variable is FieldElement) {
        final value = constant.variable!;
        if (value is FieldElement && value.isEnumConstant) {
          return Values.of(value.name ?? '*');
        }
      }
      for (DartObject? at = constant; at != null; at = at.getField('(super)')) {
        final value = at.getField(name.name)?.toStringValue();
        if (value != null && value.isNotEmpty) return Values.of(value);
      }
    }
    return _element(name.element, seen);
  }

  static DartObject? _constantOf(Element? element) {
    final variable = switch (element) {
      PropertyAccessorElement(:final variable) => variable,
      VariableElement() => element,
      _ => null,
    };
    return variable != null && variable.isConst
        ? variable.computeConstantValue()
        : null;
  }

  Values _element(Element? element, Set<String> seen) {
    if (element == null) return Values.unknown;
    if (_constantOf(element)?.toStringValue() case final value?) {
      // An empty one is a `String.fromEnvironment` that is not set here.
      return value.isEmpty ? Values.unknown : Values.of(value);
    }
    return _key(_keyOf(element), seen);
  }

  Values _key(String key, Set<String> seen) {
    final sources = _sources[key];
    // What leads back to itself adds nothing.
    if (seen.contains(key)) return const Values({}, isComplete: true);
    if (sources == null) return Values.unknown;
    final through = {...seen, key};
    return sources
        .map(
          (source) => source is String
              ? _key(source, through)
              : _of(source as Expression, through),
        )
        .fold(const Values({}, isComplete: true), (all, one) => all | one);
  }

  /// A channel of Realtime built with the `Channel` of the SDK, as the
  /// string it is.
  Values? _channel(MethodInvocation call, Set<String> seen) {
    // Most of its methods are in extensions.
    final owner = switch (call.methodName.element?.enclosingElement) {
      ExtensionElement(:final extendedType) => extendedType.element,
      final other => other,
    };
    if (owner?.name != 'Channel') return null;
    final name = call.methodName.name;
    final target = switch (call.target) {
      final MethodInvocation target => _channel(target, seen),
      _ => null,
    };
    final arguments = call.argumentList.arguments;
    final segment = const {
      'database': 'databases',
      'tablesdb': 'tablesdb',
      'collection': 'collections',
      'document': 'documents',
      'table': 'tables',
      'row': 'rows',
      'bucket': 'buckets',
      'file': 'files',
      'execution': 'executions',
      'function': 'functions',
      'team': 'teams',
      'membership': 'memberships',
      'presence': 'presences',
    }[name];
    final own = [
      Values.of(segment ?? name),
      if (arguments.isNotEmpty) ...[
        Values.of('.'),
        _of(arguments.first.argumentExpression, seen),
      ],
    ];
    return _join([
      if (target != null) ...[target, Values.of('.')],
      ...own,
    ]);
  }

  static Values _join(List<Values> parts) {
    var found = {''};
    var isComplete = true;
    for (final part in parts) {
      isComplete = isComplete && part.isComplete;
      final next = {...part.found, if (!part.isComplete) '*'};
      // A string of many parts that may each be many things says nothing.
      if (found.length * next.length > _most) return Values.unknown;
      found = {
        for (final start in found)
          for (final end in next) '$start$end',
      };
    }
    return Values(found, isComplete: isComplete);
  }

  static const _most = 64;
}

class _Sources extends RecursiveAstVisitor<void> {
  _Sources(this._index);

  final ValueIndex _index;

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    _index._put(node.declaredFragment?.element, node.initializer);
    super.visitVariableDeclaration(node);
  }

  @override
  void visitForEachPartsWithDeclaration(ForEachPartsWithDeclaration node) {
    final elements = switch (node.iterable) {
      ListLiteral(:final elements) => elements,
      SetOrMapLiteral(:final elements) => elements,
      _ => const <CollectionElement>[],
    };
    // All of them or none: an id that is missing has to show.
    if (elements.every((element) => element is Expression)) {
      for (final element in elements) {
        _index._put(node.loopVariable.declaredFragment?.element, element);
      }
    }
    super.visitForEachPartsWithDeclaration(node);
  }

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    final written = node.writeElement;
    if (written != null && const {'=', '??='}.contains(node.operator.lexeme)) {
      _index._put(written, node.rightHandSide);
    }
    super.visitAssignmentExpression(node);
  }

  @override
  void visitConstructorFieldInitializer(ConstructorFieldInitializer node) {
    _index._put(node.fieldName.element, node.expression);
    super.visitConstructorFieldInitializer(node);
  }

  @override
  void visitFormalParameterList(FormalParameterList node) {
    for (final parameter in node.parameters) {
      final element = parameter.declaredFragment?.element;
      if (element == null) continue;
      if (element is FieldFormalParameterElement && element.field != null) {
        _index._put(element.field, ValueIndex._keyOf(element));
      }
      if (element is SuperFormalParameterElement) {
        _index._put(
          element.superConstructorParameter,
          ValueIndex._keyOf(element),
        );
      }
      if (parameter.defaultClause?.value case final value?
          when value is! NullLiteral) {
        _index._put(element, value);
      }
    }
    super.visitFormalParameterList(node);
  }

  @override
  void visitArgumentList(ArgumentList node) {
    for (final argument in node.arguments) {
      _index._put(
        argument.correspondingParameter,
        argument.argumentExpression,
      );
    }
    super.visitArgumentList(node);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    final element = node.declaredFragment?.element;
    _returned(element, node.body);
    if (element != null && !element.isStatic) _inherited(element);
    super.visitMethodDeclaration(node);
  }

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    _returned(node.declaredFragment?.element, node.functionExpression.body);
    super.visitFunctionDeclaration(node);
  }

  @override
  void visitFieldDeclaration(FieldDeclaration node) {
    for (final variable in node.fields.variables) {
      if (variable.declaredFragment?.element case FieldElement(
        isStatic: false,
        :final getter?,
      )) {
        _inherited(getter);
      }
    }
    super.visitFieldDeclaration(node);
  }

  void _returned(Element? element, FunctionBody body) {
    if (element == null) return;
    if (body is ExpressionFunctionBody) _index._put(element, body.expression);
    if (body is BlockFunctionBody) {
      body.accept(_Returns((value) => _index._put(element, value)));
    }
  }

  /// A getter of a subclass gives what the one it overrides is read for, and
  /// a call of a method gives its arguments to the one that overrides it.
  void _inherited(ExecutableElement element) {
    final owner = element.enclosingElement;
    final name = element.name;
    if (owner is! InterfaceElement || name == null) return;
    for (final type in owner.allSupertypes) {
      if (element is GetterElement) {
        _index._put(type.element.getGetter(name), ValueIndex._keyOf(element));
      } else if (element is MethodElement) {
        final overridden = type.element.getMethod(name);
        if (overridden == null) continue;
        _index._put(overridden, ValueIndex._keyOf(element));
        final own = element.formalParameters;
        for (final (index, parameter) in overridden.formalParameters.indexed) {
          final same = parameter.isNamed
              ? own.where((one) => one.name == parameter.name).firstOrNull
              : own.elementAtOrNull(index);
          _index._put(same, ValueIndex._keyOf(parameter));
        }
      }
    }
  }
}

/// The values a body returns, without the ones of the functions inside it.
class _Returns extends RecursiveAstVisitor<void> {
  _Returns(this._onValue);

  final void Function(Expression value) _onValue;

  @override
  void visitReturnStatement(ReturnStatement node) {
    if (node.expression case final value?) _onValue(value);
    super.visitReturnStatement(node);
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {}
}
