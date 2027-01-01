import 'package:darkgpt/core/calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Calculator safe parser', () {
    test('precedence: multiplication before addition', () {
      expect(Calculator.evaluate('2 + 3 * 4'), 14);
    });
    test('parentheses override precedence', () {
      expect(Calculator.evaluate('(2 + 3) * 4'), 20);
    });
    test('division and modulo', () {
      expect(Calculator.evaluate('10 / 4'), 2.5);
      expect(Calculator.evaluate('10 % 3'), 1);
    });
    test('power, right associative', () {
      expect(Calculator.evaluate('2^3'), 8);
      expect(Calculator.evaluate('2^3^2'), 512);
    });
    test('unary minus and decimals', () {
      expect(Calculator.evaluate('-5 + 2.5'), -2.5);
      expect(Calculator.evaluate('0.1 + 0.2'), closeTo(0.3, 1e-9));
    });
    test('safe functions and constants', () {
      expect(Calculator.evaluate('sqrt(16)'), 4);
      expect(Calculator.evaluate('abs(-7)'), 7);
      expect(Calculator.evaluate('pi'), closeTo(3.14159265, 1e-7));
      expect(Calculator.format(Calculator.evaluate('pi')), '3.14159265');
    });
    test('division by zero is rejected', () {
      expect(() => Calculator.evaluate('1/0'), throwsA(isA<CalcException>()));
    });
    test('unknown names and code-like input are rejected', () {
      expect(() => Calculator.evaluate('foo(1)'), throwsA(isA<CalcException>()));
      expect(() => Calculator.evaluate('1; drop table'), throwsA(isA<CalcException>()));
      expect(() => Calculator.evaluate('System.exit()'), throwsA(isA<CalcException>()));
    });
    test('malformed expressions are rejected', () {
      expect(() => Calculator.evaluate('2 +'), throwsA(isA<CalcException>()));
      expect(() => Calculator.evaluate('(3'), throwsA(isA<CalcException>()));
      expect(() => Calculator.evaluate(''), throwsA(isA<CalcException>()));
    });
    test('findExpression extracts arithmetic from a question', () {
      expect(Calculator.findExpression('what is 12 + 8 * 3?'), contains('12'));
      expect(Calculator.findExpression('calculate 100 / 4 please'), contains('100'));
      expect(Calculator.findExpression('tell me a story about a cat'), isNull);
    });
    test('format trims integers and trailing zeros', () {
      expect(Calculator.format(42.0), '42');
      expect(Calculator.format(2.50), '2.5');
    });
  });
}
