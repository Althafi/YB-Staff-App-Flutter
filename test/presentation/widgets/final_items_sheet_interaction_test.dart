import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yb_staff_app/domain/entities/job.dart';
import 'package:yb_staff_app/domain/entities/job_item.dart';
import 'package:yb_staff_app/domain/entities/service_item.dart';
import 'package:yb_staff_app/presentation/providers/catalog_provider.dart';
import 'package:yb_staff_app/presentation/widgets/final_items_sheet.dart';

Job _buildJob() => Job(
      id: 929,
      orderCode: 'ORD-20261207-0002',
      customerName: 'Awingg',
      customerPhone: '085771457279',
      address: 'Jakarta',
      scheduledAt: DateTime(2026, 12, 7),
      status: JobStatus.inProgress,
      services: const ['deep_vacuum'],
      items: const [
        JobItem(
          id: 84,
          serviceItemId: '2',
          serviceType: 'deep_vacuum',
          name: 'King (1.8x2m)',
          description: 'Matras',
          quantity: 1,
          price: 200000,
          subtotal: 200000,
          unit: 'item',
        ),
      ],
      subtotalPrice: 200000,
      finalTotalPrice: 200000,
    );

void main() {
  testWidgets('qty +/- stepper increments and decrements by 0.5 starting from 1', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogItemsProvider.overrideWith((ref, _) async => const <ServiceItem>[]),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: FinalItemsSheet(
              job: _buildJob(),
              onSubmit: (_, __, ___, ____, _____) async {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1'), findsOneWidget);
    expect(find.text('Rp 200.000'), findsNWidgets(3)); // item + subtotal + total

    // +1 step -> 1.5
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('1.5'), findsOneWidget);
    expect(find.text('Rp 300.000'), findsNWidgets(3));

    // +1 step -> 2
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Rp 400.000'), findsNWidgets(3));

    // -1 step -> 1.5
    await tester.tap(find.byIcon(Icons.remove_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('1.5'), findsOneWidget);

    // -1 step -> 1
    await tester.tap(find.byIcon(Icons.remove_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);

    // -1 step -> 0.5 (half price)
    await tester.tap(find.byIcon(Icons.remove_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('0.5'), findsOneWidget);
    expect(find.text('Rp 100.000'), findsNWidgets(3));

    // Clamped at 0.5
    await tester.tap(find.byIcon(Icons.remove_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('0.5'), findsOneWidget);
  });

  testWidgets('catalog selection is scoped per service_type so same item in another service is not pre-checked', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogItemsProvider.overrideWith((ref, serviceType) async {
            if (serviceType == 'deep_vacuum') {
              return const [
                ServiceItem(
                  id: 2,
                  name: 'King (1.8x2m)',
                  category: 'Matras',
                  price: 200000,
                  unit: 'item',
                ),
              ];
            }
            if (serviceType == 'premium_dry_wash') {
              return const [
                ServiceItem(
                  id: 2,
                  name: 'King (1.8x2m)',
                  category: 'Matras',
                  price: 600000,
                  unit: 'item',
                ),
              ];
            }
            return const <ServiceItem>[];
          }),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: FinalItemsSheet(
              job: _buildJob(),
              onSubmit: (_, __, ___, ____, _____) async {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Open catalog accordion
    await tester.tap(find.text('Tambah / Ubah Item dari Layanan'));
    await tester.pumpAndSettle();

    // Under HydroVacuum Plus (deep_vacuum), item id=2 IS selected
    expect(find.byKey(const ValueKey('check')), findsOneWidget);

    // Switch tab to Premium Dry Wash -> item id=2 MUST NOT be pre-checked
    await tester.tap(find.text('Premium Dry Wash'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('check')), findsNothing);
    expect(find.text('Rp 600.000'), findsOneWidget);

    // Tap the catalog tile to add King (1.8x2m) under Premium Dry Wash
    await tester.ensureVisible(find.text('Rp 600.000'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rp 600.000'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya, Sesuai'));
    await tester.pumpAndSettle();

    // Now checked in Premium Dry Wash, and total becomes 200k + 600k = 800k
    expect(find.byKey(const ValueKey('check')), findsOneWidget);
    expect(find.text('Rp 800.000'), findsNWidgets(2));

    // Drain AppToast auto-dismiss timer cleanly.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });
}
