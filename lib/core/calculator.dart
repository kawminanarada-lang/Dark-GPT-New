import 'dart:math' as math;

/// Safe arithmetic parser: tokenizes and evaluates with a recursive-descent
/// parser. No eval, no code execution — only numbers, + - * / % ^,
/// parentheses, unary minus, a few constants and safe functions.
class CalcException implements Exception {
  final String message;
  const CalcException(this.message);
  @override
  String toString() => message;
}

class Calculator {
  final List<String> _tokens;
  int _pos = 0;
  Calculator._(this._tokens);

  static double evaluate(String expression) {
    final tokens = _tokenize(expression);
    if (tokens.isEmpty) throw const CalcException('Empty expression');
    final parser = Calculator._(tokens);
    final value = parser._parseExpression();
    if (parser._pos != tokens.length) {
      throw const CalcException('Unexpected trailing input');
    }
    if (value.isNaN || value.isInfinite) {
      throw const CalcException('Result is not a finite number');
    }
    return value;
  }

  /// Finds a plausible arithmetic expression inside a natural question,
  /// e.g. "what is 12 + 8 * 3?" → "12 + 8 * 3". Returns null if none.
  static String? findExpression(String text) {
    // Prefer an explicit "calculate ..." / "compute ..." segment.
    final lower = text.toLowerCase();
    var start = 0;
    for (final kw in ['calculate', 'compute', 'eval', 'how much is', 'what is']) {
      final i = lower.indexOf(kw);
      if (i >= 0) {
        start = i + kw.length;
        break;
      }
    }
    final segment = text.substring(start);
    final match = RegExp(r'(\d[\d\s\.\,\+\-\*/\(\)\%\^x×÷]*\d|\d+\s*[\+\-\*/\%\^]\s*\d+)')
        .firstMatch(segment);
    if (match == null) return null;
    var expr = match.group(0)!.trim();
    expr = expr.replaceAll('×', '*').replaceAll('÷', '/').replaceAll('x', '*');
    // Trim trailing operators/spaces.
    while (expr.isNotEmpty && '+-*/%^('.contains(expr[expr.length - 1])) {
      expr = expr.substring(0, expr.length - 1).trim();
    }
    // Must contain an operator or a function to be worth running.
    final hasOp = RegExp(r'[\+\-\*/\%\^]').hasMatch(expr) &&
        RegExp(r'\d\s*[\+\-\*/\%\^]\s*\d').hasMatch(expr);
    if (!hasOp || expr.length < 3) return null;
    return expr;
  }

  static List<String> _tokenize(String input) {
    final tokens = <String>[];
    var i = 0;
    while (i < input.length) {
      final c = input[i];
      if (c == ' ' || c == '\t' || c == ',') {
        i++;
        continue;
      }
      if (RegExp(r'[0-9.]').hasMatch(c)) {
        var j = i;
        var dots = 0;
        while (j < input.length && RegExp(r'[0-9.]').hasMatch(input[j])) {
          if (input[j] == '.') dots++;
          j++;
        }
        if (dots > 1) throw const CalcException('Malformed number');
        tokens.add(input.substring(i, j));
        i = j;
        continue;
      }
      if (RegExp(r'[a-zA-Z]').hasMatch(c)) {
        var j = i;
        while (j < input.length && RegExp(r'[a-zA-Z]').hasMatch(input[j])) {
          j++;
        }
        final word = input.substring(i, j).toLowerCase();
        const allowed = {'sqrt', 'abs', 'ceil', 'floor', 'round', 'pi', 'e'};
        if (!allowed.contains(word)) {
          throw CalcException('Unknown name: $word');
        }
        tokens.add(word);
        i = j;
        continue;
      }
      if ('+-*/%^()'.contains(c)) {
        tokens.add(c);
        i++;
        continue;
      }
      throw CalcException('Unsupported character: $c');
    }
    return tokens;
  }

  String _peek() => _pos < _tokens.length ? _tokens[_pos] : '';
  String _next() => _pos < _tokens.length ? _tokens[_pos++] : '';

  double _parseExpression() {
    var value = _parseTerm();
    while (_peek() == '+' || _peek() == '-') {
      final op = _next();
      final rhs = _parseTerm();
      value = op == '+' ? value + rhs : value - rhs;
    }
    return value;
  }

  double _parseTerm() {
    var value = _parseFactor();
    while (_peek() == '*' || _peek() == '/' || _peek() == '%') {
      final op = _next();
      final rhs = _parseFactor();
      if (op == '*') {
        value = value * rhs;
      } else if (op == '/') {
        if (rhs == 0) throw const CalcException('Division by zero');
        value = value / rhs;
      } else {
        if (rhs == 0) throw const CalcException('Modulo by zero');
        value = value % rhs;
      }
    }
    return value;
  }

  double _parseFactor() {
    var value = _parseUnary();
    if (_peek() == '^') {
      _next();
      final exponent = _parseFactor(); // right-associative
      value = math.pow(value, exponent).toDouble();
    }
    return value;
  }

  double _parseUnary() {
    if (_peek() == '-') {
      _next();
      return -_parseUnary();
    }
    if (_peek() == '+') {
      _next();
      return _parseUnary();
    }
    return _parsePrimary();
  }

  double _parsePrimary() {
    final tok = _next();
    if (tok.isEmpty) throw const CalcException('Unexpected end of expression');
    if (tok == '(') {
      final value = _parseExpression();
      if (_next() != ')') throw const CalcException('Missing closing parenthesis');
      return value;
    }
    if (tok == 'pi') return math.pi;
    if (tok == 'e') return math.e;
    if (['sqrt', 'abs', 'ceil', 'floor', 'round'].contains(tok)) {
      if (_next() != '(') throw CalcException('Function $tok needs parentheses');
      final arg = _parseExpression();
      if (_next() != ')') throw const CalcException('Missing closing parenthesis');
      return switch (tok) {
        'sqrt' => _sqrt(arg),
        'abs' => arg.abs(),
        'ceil' => arg.ceilToDouble(),
        'floor' => arg.floorToDouble(),
        _ => arg.roundToDouble(),
      };
    }
    final number = double.tryParse(tok);
    if (number == null) throw CalcException('Unexpected token: $tok');
    return number;
  }

  double _sqrt(double v) {
    if (v < 0) throw const CalcException('Square root of a negative number');
    return math.sqrt(v);
  }

  /// Pretty formatting: integers without ".0", otherwise trimmed decimals.
  static String format(double value) {
    if (value == value.roundToDouble() && value.abs() < 1e15) {
      return value.toInt().toString();
    }
    var s = value.toStringAsFixed(8);
    while (s.contains('.') && s.endsWith('0')) {
      s = s.substring(0, s.length - 1);
    }
    if (s.endsWith('.')) s = s.substring(0, s.length - 1);
    return s;
  }
}
