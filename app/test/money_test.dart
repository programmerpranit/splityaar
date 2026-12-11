import 'package:flutter_test/flutter_test.dart';
import 'package:splityaar/core/money.dart';

void main() {
  group('formatPaise', () {
    test('uses Indian grouping and drops whole-rupee decimals', () {
      expect(formatPaise(4115000), '₹41,150');
      expect(formatPaise(1234567800), '₹1,23,45,678');
      expect(formatPaise(99), '₹0.99');
      expect(formatPaise(218050), '₹2,180.50');
      expect(formatPaise(-50000), '-₹500');
      expect(formatPaise(50000, showPlus: true), '+₹500');
    });
  });

  test('plainAmount is ready to paste into a UPI app', () {
    expect(plainAmount(218000), '2180');
    expect(plainAmount(218005), '2180.05');
  });

  group('parseToPaise', () {
    test('reads what people type', () {
      expect(parseToPaise('2,180'), 218000);
      expect(parseToPaise('2180.5'), 218050);
      expect(parseToPaise('₹ 99'), 9900);
      expect(parseToPaise('0.01'), 1);
    });
    test('rejects junk, zero and three decimals', () {
      expect(parseToPaise(''), isNull);
      expect(parseToPaise('abc'), isNull);
      expect(parseToPaise('0'), isNull);
      expect(parseToPaise('1.234'), isNull);
      expect(parseToPaise('-5'), isNull);
    });
  });

  group('splitting always adds up', () {
    test('equal split gives leftover paise to the first people', () {
      final parts = splitEqually(10000, ['a', 'b', 'c']);
      expect(parts, {'a': 3334, 'b': 3333, 'c': 3333});
      expect(parts.values.reduce((x, y) => x + y), 10000);
    });
    test('weights use the largest remainder', () {
      final parts = splitByWeights(10000, {'a': 1, 'b': 1, 'c': 1});
      expect(parts.values.reduce((x, y) => x + y), 10000);
      expect(splitByWeights(9000, {'a': 2, 'b': 1}), {'a': 6000, 'b': 3000});
      expect(splitByWeights(100, {'a': 0, 'b': 5}), {'b': 100});
    });
    test('percent as basis points', () {
      final parts = splitByWeights(99999, {'a': 3333, 'b': 3333, 'c': 3334});
      expect(parts.values.reduce((x, y) => x + y), 99999);
    });
    test('random totals never drift', () {
      for (var total = 1; total < 5000; total += 37) {
        final w = {'a': 7, 'b': 3, 'c': 11, 'd': 1};
        expect(splitByWeights(total, w).values.reduce((x, y) => x + y), total);
        expect(splitEqually(total, ['a', 'b', 'c']).values.reduce((x, y) => x + y),
            total);
      }
    });
  });

  test('foreign currency converts to rupee paise', () {
    expect(convertToInrPaise(1000, 83.25), 83250); // $10.00 -> ₹832.50
  });

  test('UPI QR text', () {
    expect(
        upiQrPayload(upiId: ' rahul@okaxis ', name: 'Rahul S', amountPaise: 218050),
        'upi://pay?pa=rahul@okaxis&pn=Rahul%20S&am=2180.50&cu=INR&tn=SplitYaar');
    expect(upiQrPayload(upiId: 'a@b', name: 'A', amountPaise: 500),
        contains('am=5.00'));
  });
}
