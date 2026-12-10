import 'package:flutter_test/flutter_test.dart';
import 'package:smart_calc/engine.dart';

void main() {
  test('precedence', () => expect(Engine.eval('2+3×4'), 14));
  test('division', () => expect(Engine.eval('10÷4'), 2.5));
  test('percent', () => expect(Engine.eval('50%'), 0.5));
  test('factorial', () => expect(Engine.eval('5!'), 120));
  test('unary minus power', () => expect(Engine.eval('-2^2'), -4));
  test('auto-close brackets', () => expect(Engine.eval('(2+3'), 5));
  test('sin degrees', () => expect(Engine.fmt(Engine.eval('sin(30)')), '0.5'));
  test('divide by zero', () => expect(() => Engine.eval('1÷0'), throwsA(isA<CalcError>())));
}
