import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:yb_staff_app/domain/entities/job.dart';
import 'package:yb_staff_app/domain/entities/job_item.dart';
import 'package:yb_staff_app/presentation/widgets/job_card.dart';

Job _buildJob({double discount = 0}) => Job(
      id: 929,
      orderCode: 'ORD-20261207-0002',
      customerName: 'Awingg',
      customerPhone: '085771457279',
      address: 'Jakarta',
      scheduledAt: DateTime(2026, 12, 7),
      status: JobStatus.assigned,
      items: const [
        JobItem(
          id: 83,
          name: 'Super King (2x2m)',
          quantity: 1,
          price: 225000,
          subtotal: 225000,
          unit: 'Item',
        ),
        JobItem(
          id: 84,
          name: 'King (1.8x2m)',
          quantity: 1,
          price: 200000,
          subtotal: 200000,
          unit: 'Item',
        ),
        JobItem(
          id: 85,
          name: 'Sofa / Sofabed Panjang 101-150cm',
          quantity: 1,
          price: 100000,
          subtotal: 100000,
          unit: 'Item',
        ),
      ],
      subtotalPrice: 525000,
      discount: discount,
      minimumPayment: 200000,
      finalTotalPrice: 525000 - discount,
    );

void main() {
  testWidgets('JobCard hides Subtotal when discount is 0 while keeping Minimum Pembayaran and Total Akhir', (tester) async {
    await initializeDateFormatting('id_ID');
    GoogleFonts.config.allowRuntimeFetching = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: JobCard(
              job: _buildJob(discount: 0),
              onStatusUpdate: (_) async {},
              onFinalItemsSubmit: (_, __, ___, ____, _____) async {},
              onDetailTap: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Subtotal'), findsNothing);
    expect(find.text('Minimum Pembayaran'), findsOneWidget);
    expect(find.text('Rp 200.000'), findsNWidgets(2));
    expect(find.text('Total Akhir'), findsOneWidget);
    expect(find.text('Rp 525.000'), findsOneWidget);
  });

  testWidgets('JobCard shows Subtotal and Diskon when discount > 0 alongside Minimum Pembayaran', (tester) async {
    await initializeDateFormatting('id_ID');
    GoogleFonts.config.allowRuntimeFetching = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: JobCard(
              job: _buildJob(discount: 25000),
              onStatusUpdate: (_) async {},
              onFinalItemsSubmit: (_, __, ___, ____, _____) async {},
              onDetailTap: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Subtotal'), findsOneWidget);
    expect(find.text('Diskon'), findsOneWidget);
    expect(find.text('Minimum Pembayaran'), findsOneWidget);
    expect(find.text('Total Akhir'), findsOneWidget);
  });

  testWidgets('JobCard displays service badges from finalItems and exact labels for Dry Wash variants', (tester) async {
    await initializeDateFormatting('id_ID');
    GoogleFonts.config.allowRuntimeFetching = false;

    final job = Job(
      id: 929,
      orderCode: 'ORD-20261207-0002',
      customerName: 'Awingg',
      customerPhone: '085771457279',
      address: 'Jakarta',
      scheduledAt: DateTime(2026, 12, 14, 9, 0),
      status: JobStatus.waitingFinalItems,
      services: const ['deep_vacuum'],
      items: const [],
      finalItems: const [
        JobItem(
          id: 2747,
          serviceType: 'deep_vacuum',
          name: 'Super King (2x2m)',
          quantity: 1,
          price: 225000,
          subtotal: 225000,
        ),
        JobItem(
          id: 2750,
          serviceType: 'leather_revive',
          name: 'Divan + Headboard King (1.8x2m)',
          quantity: 1,
          price: 200000,
          subtotal: 200000,
        ),
        JobItem(
          id: 2751,
          serviceType: 'premium_dry_wash',
          name: 'Sofa',
          quantity: 1,
          price: 300000,
          subtotal: 300000,
        ),
      ],
      subtotalPrice: 725000,
      finalTotalPrice: 725000,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: JobCard(
              job: job,
              onStatusUpdate: (_) async {},
              onFinalItemsSubmit: (_, __, ___, ____, _____) async {},
              onDetailTap: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('HydroVacuum Plus'), findsOneWidget);
    expect(find.text('Leather Revive'), findsOneWidget);
    expect(find.text('Premium Dry Wash'), findsOneWidget);
  });
}
