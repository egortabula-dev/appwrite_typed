// The values are deliberately beyond what JavaScript numbers hold exactly:
// on Flutter Web such a bigint loses precision, on mobile and desktop it
// does not.
// ignore_for_file: avoid_js_rounded_ints

import 'package:flutter_test/flutter_test.dart';
import 'package:products_client/products_client.dart';

Map<String, dynamic> _row({Object? price = 10.5, Object? stock = 3}) => {
  r'$id': 'p1',
  r'$createdAt': '2026-11-01T10:00:00.000+00:00',
  r'$updatedAt': '2026-11-01T10:00:00.000+00:00',
  'title': 'Tea',
  'sku': 'T-1',
  'price': price,
  'stock': stock,
  'kind': 'gift-card',
  'is_active': true,
  'currency': 'RUB',
};

void main() {
  group('numbers as the server may send them', () {
    test('a double column holding a whole number arrives as an int', () {
      expect(ProductDocument.fromMap(_row(price: 165)).price, 165.0);
    });

    test('an integer column beyond 32 bits keeps its value', () {
      const big = 9007199254740993; // 2^53 + 1
      expect(ProductDocument.fromMap(_row(stock: big)).stock, big);
    });

    test('an integer sent as a string of digits is read as a number', () {
      expect(
        ProductDocument.fromMap(_row(stock: '9007199254740993')).stock,
        9007199254740993,
      );
    });

    test('a fraction in an integer column is rounded, not refused', () {
      // The server cannot store a fraction in an integer column, so this
      // only documents what the mapper does with malformed input.
      expect(ProductDocument.fromMap(_row(stock: 3.5)).stock, 4);
    });
  });
}
