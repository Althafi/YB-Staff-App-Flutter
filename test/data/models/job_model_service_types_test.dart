import 'package:flutter_test/flutter_test.dart';
import 'package:yb_staff_app/data/models/job_model.dart';

void main() {
  test('JobModel.fromJson collects distinct service types from service_types, service_type, estimated_items, and final_items', () {
    final model = JobModel.fromJson({
      'id': 929,
      'order_code': 'ORD-20261207-0002',
      'status': 'waiting_final_items',
      'schedule_at': '2026-12-14T09:00:00Z',
      'customer': {
        'name': 'Awingg',
        'phone': '085771457279',
        'address': 'Jl. Murdai 1',
      },
      'service_type': 'deep_vacuum',
      'service_types': ['deep_vacuum'],
      'estimated_items': [
        {
          'id': 83,
          'service_item_id': 1,
          'service_type': 'deep_vacuum',
          'item_name': 'Super King (2x2m)',
          'quantity': 1,
          'unit_price': 225000,
          'subtotal': 225000,
        },
      ],
      'final_items': [
        {
          'id': 2747,
          'service_item_id': 1,
          'service_type': 'deep_vacuum',
          'item_name': 'Super King (2x2m)',
          'quantity': 1,
          'unit_price': 225000,
          'total_price': 225000,
        },
        {
          'id': 2750,
          'service_item_id': 10,
          'service_type': 'leather_revive',
          'item_name': 'Divan + Headboard King (1.8x2m)',
          'quantity': 1,
          'unit_price': 200000,
          'total_price': 200000,
        },
      ],
    });

    expect(model.services, ['deep_vacuum', 'leather_revive']);
  });
}
