import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:yb_staff_app/core/utils/result.dart';
import 'package:yb_staff_app/domain/entities/job.dart';
import 'package:yb_staff_app/domain/entities/job_item.dart';
import 'package:yb_staff_app/domain/repositories/job_repository.dart';
import 'package:yb_staff_app/presentation/providers/jobs_provider.dart';
import 'package:yb_staff_app/presentation/widgets/job_detail_sheet.dart';

class _StaticRepo implements JobRepository {
  _StaticRepo(this._jobs);

  final List<Job> _jobs;

  @override
  Future<Result<List<Job>>> getJobsByDate(DateTime date) async =>
      Success(_jobs);

  @override
  Future<Result<void>> submitFinalItems(int jobId, List<Map<String, dynamic>> finalItems, {String? notes, String? discountType, double discountValue = 0, double downPayment = 0}) async =>
      const Success(null);

  @override
  Future<Result<void>> updateFinalItems(int jobId, List<Map<String, dynamic>> finalItems, {String? notes, String? discountType, double discountValue = 0, double downPayment = 0}) async =>
      const Success(null);

  @override
  Future<Result<void>> updateJobStatus(int jobId, JobStatus status) async =>
      const Success(null);

  @override
  Future<Result<void>> submitHourlyReport(int jobId, double actualDurationHours, int actualCleanerCount, {String? notes}) async =>
      const Success(null);

  @override
  Future<Result<void>> updateHourlyReport(int jobId, double actualDurationHours, int actualCleanerCount, {String? notes}) async =>
      const Success(null);
}

void main() {
  testWidgets('JobDetailSheet displays reconciled Sisa Tagihan (800k - 100k = 700k)', (tester) async {
    await initializeDateFormatting('id_ID');
    GoogleFonts.config.allowRuntimeFetching = false;
    final date = DateTime(2026, 12, 14);
    final job = Job(
      id: 99,
      customerName: 'Nanda',
      customerPhone: '08123456789',
      address: 'Jl. Kemang',
      scheduledAt: date,
      status: JobStatus.waitingFinalItems,
      items: const [],
      finalItems: const [
        JobItem(
          id: 1,
          name: 'King (1.8x2m)',
          description: 'Matras',
          serviceType: 'deep_vacuum',
          quantity: 2,
          price: 250000,
          subtotal: 500000,
          unit: 'Item',
        ),
        JobItem(
          id: 2,
          name: 'Queen (1.4x2m)',
          description: 'Matras',
          quantity: 1,
          price: 175000,
          subtotal: 175000,
          unit: 'Item',
        ),
        JobItem(
          id: 3,
          name: 'Divan + Headboard Queen',
          description: 'Headboard / Divan',
          quantity: 1,
          price: 125000,
          subtotal: 125000,
          unit: 'Item',
        ),
      ],
      subtotalPrice: 800000,
      discount: 0,
      finalTotalPrice: 800000,
      downPayment: 100000,
      outstandingBalance: 600000, // stale value from earlier estimate
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          selectedDateProvider.overrideWith((_) => date),
          jobRepositoryProvider.overrideWithValue(_StaticRepo([job])),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: JobDetailSheet(job: job),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rp 800.000'), findsAtLeastNWidgets(2));
    expect(find.text('Rp 100.000'), findsOneWidget);
    expect(find.text('Rp 700.000'), findsOneWidget);
    expect(find.text('Rp 600.000'), findsNothing);
    expect(find.text('Matras - King (1.8x2m)'), findsOneWidget);
    expect(find.text('HydroVacuum Plus - 2 Item'), findsOneWidget);
    expect(find.text('Matras - 2 Item'), findsNothing);
  });
}
