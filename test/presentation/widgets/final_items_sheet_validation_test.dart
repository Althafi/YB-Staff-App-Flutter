import 'package:flutter_test/flutter_test.dart';
import 'package:yb_staff_app/presentation/widgets/final_items_sheet.dart';

void main() {
  group('validateFinalItemsBeforeSubmit', () {
    test('returns error when quantities list is empty', () {
      final err = validateFinalItemsBeforeSubmit(
        quantities: const [],
        subtotal: 0,
        discountAmount: 0,
        downPayment: 0,
      );
      expect(err, 'Minimal satu item akhir harus dipilih.');
    });

    test('returns error when any quantity is zero or negative', () {
      final err = validateFinalItemsBeforeSubmit(
        quantities: const [2, 0],
        subtotal: 200000,
        discountAmount: 0,
        downPayment: 0,
      );
      expect(err, 'Jumlah atau ukuran setiap item harus lebih dari 0.');
    });

    test('returns error when discount exceeds subtotal', () {
      final err = validateFinalItemsBeforeSubmit(
        quantities: const [1],
        subtotal: 100000,
        discountAmount: 150000,
        downPayment: 0,
      );
      expect(err, 'Diskon tidak boleh melebihi subtotal.');
    });

    test('returns error when downPayment exceeds final total', () {
      final err = validateFinalItemsBeforeSubmit(
        quantities: const [1],
        subtotal: 200000,
        discountAmount: 50000,
        downPayment: 200000,
      );
      expect(err, 'Uang muka (DP) tidak boleh melebihi total akhir.');
    });

    test('returns null for valid inputs', () {
      final err = validateFinalItemsBeforeSubmit(
        quantities: const [2, 1.5],
        subtotal: 300000,
        discountAmount: 50000,
        downPayment: 100000,
      );
      expect(err, isNull);
    });
  });
}
