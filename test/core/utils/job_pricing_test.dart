import 'package:flutter_test/flutter_test.dart';
import 'package:yb_staff_app/core/utils/job_pricing.dart';
import 'package:yb_staff_app/domain/entities/invoice_summary.dart';
import 'package:yb_staff_app/domain/entities/job.dart';
import 'package:yb_staff_app/domain/entities/job_item.dart';

Job _makeJob({
  double subtotalPrice = 0,
  double discount = 0,
  double? minimumPayment,
  double finalTotalPrice = 0,
  double downPayment = 0,
  double outstandingBalance = 0,
  List<JobItem> finalItems = const [],
  List<JobItem> items = const [],
  InvoiceSummary? invoiceSummary,
}) {
  return Job(
    id: 1,
    customerName: 'Test Customer',
    customerPhone: '08123456789',
    address: 'Jl. Test',
    scheduledAt: DateTime(2026, 12, 14),
    status: JobStatus.waitingFinalItems,
    items: items,
    finalItems: finalItems,
    subtotalPrice: subtotalPrice,
    discount: discount,
    minimumPayment: minimumPayment,
    finalTotalPrice: finalTotalPrice,
    downPayment: downPayment,
    outstandingBalance: outstandingBalance,
    invoiceSummary: invoiceSummary,
  );
}

void main() {
  group('computeJobPricing', () {
    test('reconciles outstanding balance when job.outstandingBalance is stale (800k - 100k = 700k, not 600k)', () {
      final job = _makeJob(
        subtotalPrice: 800000,
        discount: 0,
        finalTotalPrice: 800000,
        downPayment: 100000,
        outstandingBalance: 600000,
      );

      final pricing = computeJobPricing(job);

      expect(pricing.subtotal, 800000);
      expect(pricing.discount, 0);
      expect(pricing.total, 800000);
      expect(pricing.downPayment, 100000);
      expect(pricing.outstanding, 700000);
    });

    test('returns 0 outstanding when invoiceSummary.isPaid is true', () {
      final job = _makeJob(
        subtotalPrice: 800000,
        discount: 0,
        finalTotalPrice: 800000,
        downPayment: 100000,
        outstandingBalance: 700000,
        invoiceSummary: const InvoiceSummary(
          grandTotal: 800000,
          downPayment: 100000,
          isPaid: true,
          outstandingBalance: 0,
        ),
      );

      final pricing = computeJobPricing(job);

      expect(pricing.outstanding, 0);
    });

    test('clamps outstanding to 0 when downPayment exceeds total', () {
      final job = _makeJob(
        subtotalPrice: 100000,
        discount: 0,
        finalTotalPrice: 100000,
        downPayment: 150000,
      );

      final pricing = computeJobPricing(job);

      expect(pricing.outstanding, 0);
    });

    test('handles 100% discount without falling back to subtotal', () {
      final job = _makeJob(
        subtotalPrice: 500000,
        discount: 500000,
        finalTotalPrice: 0,
        downPayment: 0,
        outstandingBalance: 500000,
      );

      final pricing = computeJobPricing(job);

      expect(pricing.total, 0);
      expect(pricing.outstanding, 0);
    });

    test('applies minimumPayment floor without replacing downPayment (ORD-20261207-0002)', () {
      final aboveFloor = _makeJob(
        items: const [
          JobItem(id: 1, name: 'Super King', quantity: 1, price: 225000, subtotal: 225000),
          JobItem(id: 2, name: 'King', quantity: 1, price: 200000, subtotal: 200000),
          JobItem(id: 3, name: 'Sofa', quantity: 1, price: 100000, subtotal: 100000),
        ],
        minimumPayment: 200000,
        downPayment: 100000,
      );
      final above = computeJobPricing(aboveFloor, useFinalItems: false);
      expect(above.subtotal, 525000);
      expect(above.minimumPayment, 200000);
      expect(above.total, 525000);
      expect(above.downPayment, 100000);
      expect(above.outstanding, 425000);

      final belowFloor = _makeJob(
        items: const [
          JobItem(id: 1, name: 'Sofa', quantity: 1, price: 150000, subtotal: 150000),
        ],
        minimumPayment: 200000,
        downPayment: 100000,
      );
      final below = computeJobPricing(belowFloor, useFinalItems: false);
      expect(below.subtotal, 150000);
      expect(below.total, 200000);
      expect(below.downPayment, 100000);
      expect(below.outstanding, 100000);
    });
  });
}
