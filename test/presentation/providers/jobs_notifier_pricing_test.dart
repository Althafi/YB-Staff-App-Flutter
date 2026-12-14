import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yb_staff_app/core/utils/result.dart';
import 'package:yb_staff_app/domain/entities/job.dart';
import 'package:yb_staff_app/domain/entities/job_item.dart';
import 'package:yb_staff_app/domain/repositories/job_repository.dart';
import 'package:yb_staff_app/presentation/providers/jobs_provider.dart';

class _FakeJobRepository implements JobRepository {
  _FakeJobRepository(this.jobs);

  List<Job> jobs;
  bool shouldReturnSameBeforeRefresh = true;

  @override
  Future<Result<List<Job>>> getJobsByDate(DateTime date) async =>
      Success(jobs);

  @override
  Future<Result<void>> submitFinalItems(
    int jobId,
    List<Map<String, dynamic>> finalItems, {
    String? notes,
    String? discountType,
    double discountValue = 0,
    double downPayment = 0,
  }) async =>
      const Success(null);

  @override
  Future<Result<void>> updateFinalItems(
    int jobId,
    List<Map<String, dynamic>> finalItems, {
    String? notes,
    String? discountType,
    double discountValue = 0,
    double downPayment = 0,
  }) async =>
      const Success(null);

  @override
  Future<Result<void>> updateJobStatus(int jobId, JobStatus status) async =>
      const Success(null);

  @override
  Future<Result<void>> submitHourlyReport(
    int jobId,
    double actualDurationHours,
    int actualCleanerCount, {
    String? notes,
  }) async =>
      const Success(null);

  @override
  Future<Result<void>> updateHourlyReport(
    int jobId,
    double actualDurationHours,
    int actualCleanerCount, {
    String? notes,
  }) async =>
      const Success(null);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('submitFinalItems syncs discount, downPayment, outstandingBalance, and grandTotal in state', () async {
    final date = DateTime(2026, 12, 14);
    final initialJob = Job(
      id: 42,
      customerName: 'Nanda',
      customerPhone: '08123456789',
      address: 'Jl. Kemang',
      scheduledAt: date,
      status: JobStatus.inProgress,
      items: const [
        JobItem(
          id: 1,
          name: 'Matras King',
          quantity: 2,
          price: 250000,
          subtotal: 500000,
        ),
        JobItem(
          id: 2,
          name: 'Matras Queen',
          quantity: 1,
          price: 200000,
          subtotal: 200000,
        ),
      ],
      subtotalPrice: 700000,
      discount: 50000,
      discountType: 'nominal',
      discountValue: 50000,
      finalTotalPrice: 650000,
      downPayment: 100000,
      outstandingBalance: 550000,
      grandTotal: 650000,
    );

    final repo = _FakeJobRepository([initialJob]);
    final container = ProviderContainer(
      overrides: [
        jobRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);

    // Hold listener so autoDispose provider stays alive while inspecting optimistic state.
    final sub = container.listen(jobsByDateProvider(date), (_, __) {});
    addTearDown(sub.close);

    await container.read(jobsByDateProvider(date).future);

    // Simulate slow/deferred refresh by capturing optimistic state immediately
    // after submitFinalItems completes.
    final notifier = container.read(jobsByDateProvider(date).notifier);

    Job? optimisticJob;
    container.listen<AsyncValue<List<Job>>>(
      jobsByDateProvider(date),
      (_, next) {
        final list = next.valueOrNull;
        if (list != null &&
            list.isNotEmpty &&
            list.first.status == JobStatus.waitingFinalItems) {
          optimisticJob = list.first;
        }
      },
    );

    await notifier.submitFinalItems(
      42,
      [
        {
          'item_name': 'King (1.8x2m)',
          'unit': 'item',
          'unit_price': 250000,
          'quantity': 2,
          'subtotal': 500000,
        },
        {
          'item_name': 'Queen (1.4x2m)',
          'unit': 'item',
          'unit_price': 175000,
          'quantity': 1,
          'subtotal': 175000,
        },
        {
          'item_name': 'Divan + Headboard Queen',
          'unit': 'item',
          'unit_price': 125000,
          'quantity': 1,
          'subtotal': 125000,
        },
      ],
      discountType: null,
      discountValue: 0,
      downPayment: 100000,
    );

    expect(optimisticJob, isNotNull);
    expect(optimisticJob!.subtotalPrice, 800000);
    expect(optimisticJob!.discount, 0);
    expect(optimisticJob!.discountType, isNull);
    expect(optimisticJob!.discountValue, 0);
    expect(optimisticJob!.finalTotalPrice, 800000);
    expect(optimisticJob!.grandTotal, 800000);
    expect(optimisticJob!.downPayment, 100000);
    expect(optimisticJob!.outstandingBalance, 700000);
  });
}
