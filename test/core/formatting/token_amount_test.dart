import 'package:flutter_test/flutter_test.dart';
import 'package:gisava/core/formatting/token_amount.dart';

void main() {
  group('TokenAmount', () {
    test('parses 6-decimal USDC amounts exactly without floating point', () {
      expect(TokenAmount.tryParse('1', decimals: 6), BigInt.from(1000000));
      expect(
        TokenAmount.tryParse('12.345678', decimals: 6),
        BigInt.from(12345678),
      );
      expect(TokenAmount.tryParse('0.01', decimals: 6), BigInt.from(10000));
      expect(TokenAmount.tryParse('0', decimals: 6), BigInt.zero);
    });

    test('parses 18-decimal ETH amounts exactly', () {
      expect(
        TokenAmount.tryParse('1.25', decimals: 18),
        BigInt.parse('1250000000000000000'),
      );
      expect(
        TokenAmount.tryParse('0.000000000000000001', decimals: 18),
        BigInt.one,
      );
    });

    test('rejects negative, empty, malformed, or over-precision inputs', () {
      expect(TokenAmount.tryParse('', decimals: 6), isNull);
      expect(TokenAmount.tryParse('-5', decimals: 6), isNull);
      expect(TokenAmount.tryParse('1.2.3', decimals: 6), isNull);
      expect(TokenAmount.tryParse('abc', decimals: 6), isNull);
      expect(TokenAmount.tryParse('1.1234567', decimals: 6), isNull);
    });

    test('formats base units with grouping and trimmed trailing zeros', () {
      expect(
        TokenAmount.format(BigInt.from(1234560000), decimals: 6),
        '1,234.56',
      );
      expect(TokenAmount.format(BigInt.from(5000000), decimals: 6), '5');
      expect(
        TokenAmount.formatForInput(BigInt.from(1234560000), decimals: 6),
        '1234.56',
      );
    });

    test('shortens hex strings cleanly', () {
      expect(
        TokenAmount.shortenHex('0x1234567890abcdef1234567890abcdef12345678'),
        '0x1234...5678',
      );
    });
  });
}
