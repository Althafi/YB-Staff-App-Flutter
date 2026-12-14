import 'dart:math' as math;

import 'package:yb_staff_app/domain/entities/job.dart';

class JobPricing {
  const JobPricing({
    required this.subtotal,
    required this.discount,
    required this.minimumPayment,
    required this.total,
    required this.downPayment,
    required this.outstanding,
  });

  final double subtotal;
  final double discount;
  final double? minimumPayment;
  final double total;
  final double downPayment;
  final double outstanding;
}

/// Computes consistent order pricing matching backend `OrderService::refreshOrderPricing`
/// and web `calculateOrderSummary`, keeping `minimumPayment` (floor total)
/// distinct from `downPayment` (DP) and reconciling `outstanding`.
JobPricing computeJobPricing(Job job, {bool useFinalItems = true}) {
  final sourceItems =
      useFinalItems && job.finalItems.isNotEmpty ? job.finalItems : job.items;
  final itemsSum = sourceItems.fold(0.0, (sum, item) => sum + item.subtotal);

  final subtotal = job.subtotalPrice > 0 ? job.subtotalPrice : itemsSum;
  final discount = job.discount.clamp(0.0, subtotal).toDouble();
  final minPay = (job.minimumPayment != null && job.minimumPayment! > 0)
      ? job.minimumPayment!
      : null;

  final payableBeforeMin =
      (subtotal - discount).clamp(0.0, double.infinity).toDouble();
  final rawTotal = (job.subtotalPrice > 0 || job.finalTotalPrice > 0)
      ? job.finalTotalPrice.clamp(0.0, double.infinity).toDouble()
      : payableBeforeMin;
  final total = minPay != null ? math.max(rawTotal, minPay) : rawTotal;

  final downPayment = job.downPayment.clamp(0.0, double.infinity).toDouble();
  final isPaid = job.invoiceSummary?.isPaid ?? false;
  final outstanding =
      isPaid ? 0.0 : (total - downPayment).clamp(0.0, double.infinity).toDouble();

  return JobPricing(
    subtotal: subtotal,
    discount: discount,
    minimumPayment: minPay,
    total: total,
    downPayment: downPayment,
    outstanding: outstanding,
  );
}
