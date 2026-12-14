import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yb_staff_app/domain/entities/job.dart';
import 'package:yb_staff_app/domain/entities/job_item.dart';
import 'package:yb_staff_app/domain/entities/service_item.dart';
import 'package:yb_staff_app/presentation/providers/catalog_provider.dart';
import 'package:yb_staff_app/presentation/widgets/final_items_sheet.dart';

void main() {
  testWidgets('FinalItemsSheet displays downPayment (100k) separately from minimumPayment (200k)', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final job = Job(
      id: 929,
      orderCode: 'ORD-20261207-0002',
      customerName: 'Awingg',
      customerPhone: '085771457279',
      address: 'Jakarta',
      scheduledAt: DateTime(2026, 12, 7),
      status: JobStatus.inProgress,
      services: const ['deep_vacuum'],
      items: const [
        JobItem(id: 83, name: 'Super King (2x2m)', quantity: 1, price: 225000, subtotal: 225000, unit: 'item'),
        JobItem(id: 84, name: 'King (1.8x2m)', quantity: 1, price: 200000, subtotal: 200000, unit: 'item'),
        JobItem(id: 85, name: 'Sofa / Sofabed Panjang 101-150cm', quantity: 1, price: 100000, subtotal: 100000, unit: 'item'),
      ],
      subtotalPrice: 525000,
      minimumPayment: 200000,
      downPayment: 100000,
      finalTotalPrice: 525000,
      outstandingBalance: 425000,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogItemsProvider.overrideWith((ref, serviceType) async => const <ServiceItem>[]),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: FinalItemsSheet(
              job: job,
              onSubmit: (_, __, ___, ____, _____) async {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rp  100.000'), findsOneWidget);
    expect(find.text('Rp  200.000'), findsNothing);
    expect(find.text('Minimum Pembayaran'), findsOneWidget);
    expect(find.text('Rp 200.000'), findsNWidgets(2));
    expect(find.text('Rp 100.000'), findsNWidgets(2));
    expect(find.text('Rp 525.000'), findsNWidgets(2));
    expect(find.text('Rp 425.000'), findsOneWidget);
  });
}
