import 'package:flutter_test/flutter_test.dart';
import 'package:yb_staff_app/presentation/widgets/final_items_sheet.dart';

void main() {
  group('serializeFinalItemPayload', () {
    test('omits service_item_id when both catalogId and serviceItemId are null', () {
      final map = serializeFinalItemPayload(
        catalogId: null,
        serviceItemId: null,
        serviceType: 'deep_vacuum',
        fallbackServices: const ['deep_vacuum'],
        name: 'Kasur Manual',
        unit: 'item',
        unitPrice: 250000,
        quantity: 1,
        subtotal: 250000,
      );

      expect(map.containsKey('service_item_id'), isFalse);
      expect(map['item_name'], 'Kasur Manual');
      expect(map['quantity'], 1);
    });

    test('includes positive integer service_item_id from catalogId or serviceItemId', () {
      final map = serializeFinalItemPayload(
        catalogId: 10,
        serviceItemId: null,
        serviceType: 'leather_revive',
        fallbackServices: const [],
        name: 'Divan + Headboard',
        unit: 'item',
        unitPrice: 250000,
        quantity: 2,
        subtotal: 500000,
      );

      expect(map['service_item_id'], 10);
      expect(map['service_item_id'], isA<int>());
      expect(map['quantity'], 2);
    });

    test('omits service_item_id when zero or negative', () {
      final zeroMap = serializeFinalItemPayload(
        catalogId: 0,
        serviceItemId: 0,
        serviceType: 'deep_vacuum',
        fallbackServices: const [],
        name: 'Item Zero',
        unit: 'item',
        unitPrice: 100000,
        quantity: 1,
        subtotal: 100000,
      );
      final negativeMap = serializeFinalItemPayload(
        catalogId: null,
        serviceItemId: -3,
        serviceType: 'deep_vacuum',
        fallbackServices: const [],
        name: 'Item Neg',
        unit: 'item',
        unitPrice: 100000,
        quantity: 1,
        subtotal: 100000,
      );

      expect(zeroMap.containsKey('service_item_id'), isFalse);
      expect(negativeMap.containsKey('service_item_id'), isFalse);
    });

    test('preserves fractional quantity and uses int for whole numbers', () {
      final half = serializeFinalItemPayload(
        catalogId: 5,
        serviceItemId: 5,
        serviceType: 'deep_vacuum',
        fallbackServices: const [],
        name: 'Bantal',
        unit: 'item',
        unitPrice: 50000,
        quantity: 0.5,
        subtotal: 25000,
      );
      final oneAndHalf = serializeFinalItemPayload(
        catalogId: 5,
        serviceItemId: 5,
        serviceType: 'deep_vacuum',
        fallbackServices: const [],
        name: 'Bantal',
        unit: 'item',
        unitPrice: 50000,
        quantity: 1.5,
        subtotal: 75000,
      );

      expect(half['quantity'], 0.5);
      expect(oneAndHalf['quantity'], 1.5);
    });

    test('sends area_size and omits quantity for area items', () {
      final area = serializeFinalItemPayload(
        catalogId: 8,
        serviceItemId: 8,
        serviceType: 'deep_vacuum',
        fallbackServices: const [],
        name: 'Karpet',
        unit: 'm²',
        unitPrice: 40000,
        quantity: 12.5,
        areaSize: 12.5,
        subtotal: 500000,
      );

      expect(area['area_size'], 12.5);
      expect(area.containsKey('quantity'), isFalse);
    });

    test('omits service_type when both item serviceType and fallbackServices are empty', () {
      final map = serializeFinalItemPayload(
        catalogId: null,
        serviceItemId: null,
        serviceType: null,
        fallbackServices: const [],
        name: 'Custom Item',
        unit: 'item',
        unitPrice: 100000,
        quantity: 1,
        subtotal: 100000,
      );

      expect(map.containsKey('service_type'), isFalse);
    });
  });
}
