import 'dart:math' as math;

class CalcError implements Exception {}

/// Recursive-descent expression evaluator.
/// Supports + - × ÷ ^ % ! ( ), sin cos tan ln log √, π, e, implicit multiply.
class Engine {
  Engine._(String src, this.deg)
      : s = src
            .replaceAll('×', '*')
            .replaceAll('÷', '/')
            .replaceAll('−', '-')
            .replaceAll('π', 'pi')
            .replaceAll('√', 'sqrt')
            .replaceAll(' ', '');

  final String s;
  final bool deg;
  int p = 0;

  static const _names = ['sqrt', 'sin', 'cos', 'tan', 'log', 'ln', 'pi', 'e'];

  static double eval(String src, {bool deg = true}) {
    var open = 0;
    for (final c in src.split('')) {
      if (c == '(') open++;
      if (c == ')') open--;
    }
    final closed = open > 0 ? src + (')' * open) : src;
    final e = Engine._(closed, deg);
    final v = e._expr();
    if (e.p != e.s.length || v.isNaN || v.isInfinite) throw CalcError();
    return v;
  }

  static String fmt(double v) {
    if (v.abs() < 1e-12) return '0';
    if (v == v.roundToDouble() && v.abs() < 1e15) return v.toInt().toString();
    final parts = v.toStringAsPrecision(12).split('e');
    var m = parts[0];
    if (m.contains('.')) m = m.replaceFirst(RegExp(r'\.?0+$'), '');
    return parts.length > 1 ? '${m}e${parts[1]}' : m;
  }

  bool _isDigit(String c) => c == '.' || (c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57);
  bool _isLetter(String c) => RegExp(r'[a-z]').hasMatch(c);

  void _expect(String ch) {
    if (p < s.length && s[p] == ch) {
      p++;
    } else {
      throw CalcError();
    }
  }

  double _expr() {
    var v = _term();
    while (p < s.length && (s[p] == '+' || s[p] == '-')) {
      final op = s[p++];
      final r = _term();
      v = op == '+' ? v + r : v - r;
    }
    return v;
  }

  double _term() {
    var v = _unary();
    while (p < s.length) {
      final c = s[p];
      if (c == '*' || c == '/') {
        p++;
        final r = _unary();
        if (c == '/' && r == 0) throw CalcError();
        v = c == '*' ? v * r : v / r;
      } else if (c == '(' || _isLetter(c)) {
        v *= _unary(); // implicit multiplication: 2π, 3(4+1)
      } else {
        break;
      }
    }
    return v;
  }

  double _unary() {
    if (p < s.length && s[p] == '-') {
      p++;
      return -_unary();
    }
    if (p < s.length && s[p] == '+') {
      p++;
      return _unary();
    }
    return _power();
  }

  double _power() {
    final b = _postfix();
    if (p < s.length && s[p] == '^') {
      p++;
      return math.pow(b, _unary()).toDouble();
    }
    return b;
  }

  double _postfix() {
    var v = _primary();
    while (p < s.length) {
      if (s[p] == '%') {
        p++;
        v /= 100;
      } else if (s[p] == '!') {
        p++;
        v = _fact(v);
      } else {
        break;
      }
    }
    return v;
  }

  double _primary() {
    if (p >= s.length) throw CalcError();
    final c = s[p];
    if (_isDigit(c)) {
      final start = p;
      while (p < s.length && _isDigit(s[p])) {
        p++;
      }
      final n = double.tryParse(s.substring(start, p));
      if (n == null) throw CalcError();
      return n;
    }
    if (c == '(') {
      p++;
      final v = _expr();
      _expect(')');
      return v;
    }
    for (final n in _names) {
      if (s.startsWith(n, p)) {
        p += n.length;
        if (n == 'pi') return math.pi;
        if (n == 'e') return math.e;
        _expect('(');
        final a = _expr();
        _expect(')');
        return _fn(n, a);
      }
    }
    throw CalcError();
  }

  double _rad(double a) => deg ? a * math.pi / 180 : a;

  double _fn(String n, double a) {
    switch (n) {
      case 'sin':
        return math.sin(_rad(a));
      case 'cos':
        return math.cos(_rad(a));
      case 'tan':
        return math.tan(_rad(a));
      case 'ln':
        return math.log(a);
      case 'log':
        return math.log(a) / math.ln10;
      case 'sqrt':
        return math.sqrt(a);
    }
    throw CalcError();
  }

  double _fact(double v) {
    if (v < 0 || v != v.floorToDouble() || v > 170) throw CalcError();
    var r = 1.0;
    for (var i = 2; i <= v.toInt(); i++) {
      r *= i;
    }
    return r;
  }
}
