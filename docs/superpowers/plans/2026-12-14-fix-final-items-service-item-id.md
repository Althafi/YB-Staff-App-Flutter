# Final Items `service_item_id`, Pricing Consistency & Release Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fix both (1) the `"The items.0.service_item_id field must be an integer."` validation error on final item submission and (2) the stale `Sisa Tagihan` calculation bug (`Rp 800.000 - Rp 100.000 = Rp 600.000` in `Detail Pekerjaan` / `JobCard`), add pre-submit client validation, and ship a cleanly versioned release APK.

**Architecture:** Apply Defense in Depth across Laravel BE and Flutter FE: (1) on the Laravel backend (`C:\laragon\www\yukbersihin\backend`), allow `nullable` on `service_item_id` with Indonesian validation messages so existing APKs stop failing immediately on deploy; (2) on the Flutter client (`YB-Staff-App-Flutter`), extract pure helpers for payload serialization (`serializeFinalItemPayload`), pre-submit validation (`validateFinalItemsBeforeSubmit`), and pricing calculation (`computeJobPricing`), sync all pricing fields (`discount`, `discountType`, `downPayment`, `outstandingBalance`, `grandTotal`) in `JobsNotifier.submitFinalItems()`, and make `JobDetailSheet` watch live provider state so `Detail Pekerjaan` never displays stale `outstandingBalance`.

**Tech Stack:** Flutter 3.50 / Dart 3.14 (Riverpod), Laravel 11 / PHP (FormRequest, PHPUnit feature tests).

**Spec:** Root cause & requirements derived from two live bug reports (`items.0.service_item_id` and `800.000 - 100.000 = 600.000` in `Detail Pekerjaan`) and cross-repo inspection of `YB-Staff-App-Flutter` and `C:\laragon\www\yukbersihin\backend`.

## Global Constraints

- Maintain backward compatibility for existing installed APK (`1.0.0+1`): backend MUST accept `"service_item_id": null` without rejecting the request.
- Keep all financial displays mathematically consistent (`Total Akhir - Uang Muka (DP) = Sisa Tagihan`, or `0 / Lunas` when `invoiceSummary.isPaid == true`) across `FinalItemsSheet`, `JobCard`, and `JobDetailSheet`.
- Keep user-facing error messages in Bahasa Indonesia (`StoreFinalItemsRequest::messages()` and Flutter `AppToast`).
- Keep changes minimal and idiomatic to existing codebase conventions (no unnecessary abstraction layers or new dependencies).
- All unit/feature tests must pass on both Flutter (`flutter test`) and Laravel (`php artisan test`) before building the next release APK.

## Review Focus

- Manual/custom estimated item pre-filled from backend (`service_item_id: null`) submitted as final item without adding catalog items → `service_item_id` omitted by Flutter, and `null` accepted by backend as manual final snapshot.
- Catalog item (`service_item_id > 0`) vs corrupted/zero ID (`service_item_id == 0`) → positive ID sent as `int`, `0` or non-numeric ID omitted so `exists:service_items,id` never rejects valid manual items.
- Fractional quantity (`0.5` via stepper decrement or `1.5` typed on decimal keyboard) on non-area item → preserved as `double` instead of truncated to `0` or `1` via `.toInt()`.
- Submitting final items whose total differs from the earlier estimate (e.g., estimate `700.000` → final `800.000`, DP `100.000`) → `JobsNotifier` optimistic state and `JobDetailSheet` / `JobCard` display `Sisa Tagihan = Rp 700.000` (never stale `Rp 600.000`), and clearing an existing discount resets `discount`, `discountType`, and `discountValue` cleanly both locally and on backend.
- Paid invoice (`invoiceSummary?.isPaid == true`) with `downPayment < total` → `Sisa Tagihan` displays `0` (`Lunas`), while unpaid orders always display `max(0, total - downPayment)`.

---

### Task 1: Allow `nullable` `service_item_id` & Indonesian validation messages on Laravel Backend

**Files:**
- Modify: `C:\laragon\www\yukbersihin\backend\app\Http\Requests\StoreFinalItemsRequest.php:32,135-152`
- Modify: `C:\laragon\www\yukbersihin\backend\app\Http\Requests\StoreOrderRequest.php:118`
- Modify: `C:\laragon\www\yukbersihin\backend\app\Http\Requests\UpdateOrderRequest.php:109`
- Test: `C:\laragon\www\yukbersihin\backend\tests\Feature\PrdBackendRevisionTest.php`

**Interfaces:**
- Consumes: `OrderService::submitFinalItems()` and `OrderService::updateFinalItems()` (already branch on `! empty($item['service_item_id'])` to route `null` to `buildManualFinalSnapshot()`).
- Produces: `POST /api/my-jobs/{order}/final-items`, `PUT /api/my-jobs/{order}/final-items`, `POST /api/orders`, `PUT /api/orders/{order}` accepting `service_item_id: null`.

- [ ] **Step 1: Write failing feature test for `service_item_id: null` in `POST` and `PUT /api/my-jobs/{order}/final-items`**

Add a test method `test_staff_can_submit_and_update_manual_final_item_with_null_service_item_id` in `C:\laragon\www\yukbersihin\backend\tests\Feature\PrdBackendRevisionTest.php` that creates/assigns a `started` order, sends `POST /api/my-jobs/{$order->id}/final-items` with `items[0]['service_item_id'] => null` (matching existing Flutter APK payload), asserts `200`, then sends `PUT /api/my-jobs/{$order->id}/final-items` with `items[0]['service_item_id'] => null` and asserts `200`, updated `final_total_price`, `outstanding_balance = final_total - down_payment`, and DB row in `final_order_items` with `service_item_id = null`.

- [ ] **Step 2: Run backend test to verify it fails with `items.0.service_item_id`**

Run: `php artisan test --filter=test_staff_can_submit_and_update_manual_final_item_with_null_service_item_id` (in `C:\laragon\www\yukbersihin\backend`)
Expected: FAIL with 422 validation error on `items.0.service_item_id`.

- [ ] **Step 3: Update validation rules & Indonesian messages in `StoreFinalItemsRequest`, `StoreOrderRequest`, and `UpdateOrderRequest`**

- In `StoreFinalItemsRequest.php:32`, change `'items.*.service_item_id' => 'sometimes|integer|exists:service_items,id'` to `'items.*.service_item_id' => 'sometimes|nullable|integer|exists:service_items,id'`.
- In `StoreFinalItemsRequest.php:135-152`, add `'items.*.service_item_id.integer' => 'ID item layanan tidak valid'` and `'items.*.service_item_id.exists' => 'Item layanan tidak ditemukan di katalog'`.
- In `StoreOrderRequest.php:118` and `UpdateOrderRequest.php:109`, change `'estimated_items.*.service_item_id' => 'sometimes|integer|exists:service_items,id'` to `'sometimes|nullable|integer|exists:service_items,id'`.

- [ ] **Step 4: Run backend test suite to verify pass**

Run: `php artisan test tests/Feature/PrdBackendRevisionTest.php tests/Feature/ServiceItemEstimationTest.php` (in `C:\laragon\www\yukbersihin\backend`)
Expected: PASS (all tests green).

- [ ] **Step 5: Commit backend changes**

```bash
git -C C:\laragon\www\yukbersihin add backend/app/Http/Requests/StoreFinalItemsRequest.php backend/app/Http/Requests/StoreOrderRequest.php backend/app/Http/Requests/UpdateOrderRequest.php backend/tests/Feature/PrdBackendRevisionTest.php
git -C C:\laragon\www\yukbersihin commit -m "fix(api): allow nullable service_item_id on final and estimated item requests"
```

---

### Task 2: Fix Final Items Payload Serialization & Discount Reset in Flutter

**Files:**
- Modify: `lib/presentation/widgets/final_items_sheet.dart:373-430,1693-1757`
- Modify: `lib/data/datasources/job_remote_datasource.dart:65-77,89-101`
- Create: `test/presentation/widgets/final_items_payload_test.dart`

**Interfaces:**
- Consumes: `JobItem` / `_ItemEntry` fields and `Job.services`.
- Produces: Top-level `@visibleForTesting` helper `Map<String, dynamic> serializeFinalItemPayload({required int? catalogId, required int? serviceItemId, required String? serviceType, required List<String> fallbackServices, required String name, String? subItemName, String? itemDescription, String? unit, required double unitPrice, required double quantity, double? areaSize, required double subtotal, String? notes})`. Keep `jobs_provider.dart:142` (`map['service_item_id'] as int? ?? 0`) compatible (`int?` when present, omitted when null/invalid).

- [ ] **Step 1: Write failing unit tests in `test/presentation/widgets/final_items_payload_test.dart`**

Write tests covering:
1. Manual item with `serviceItemId == null` and `catalogId == null` omits `service_item_id` key (`containsKey('service_item_id') == false`).
2. Catalog item with positive ID (`10`) includes `'service_item_id': 10` as `int`.
3. Item with `0` or negative `service_item_id` omits `service_item_id` key.
4. Non-area item preserves fractional quantity (`0.5` stays `0.5`, `2.0` serializes as `2`).
5. Area item sends `area_size` and omits `quantity`.
6. Empty `service_type` and empty `fallbackServices` omits `service_type` key.

- [ ] **Step 2: Run Flutter test to verify it fails**

Run: `flutter test test/presentation/widgets/final_items_payload_test.dart`
Expected: FAIL (`serializeFinalItemPayload` not defined).

- [ ] **Step 3: Implement `serializeFinalItemPayload` and fix discount clearing in `JobRemoteDataSource`**

- In `lib/presentation/widgets/final_items_sheet.dart`:
  - Implement `serializeFinalItemPayload(...)` omitting `service_item_id` when `<= 0` or `null`, omitting `service_type` when empty, and preserving fractional `quantity` (`quantity % 1 == 0 ? quantity.toInt() : quantity`).
  - Wire `_FinalItemsSheetState._submit()` to call `serializeFinalItemPayload(...)`.
- In `lib/data/datasources/job_remote_datasource.dart` (`submitFinalItems` & `updateFinalItems`):
  - Always include `'discount_type': discountType` (even when `null`) and `'discount_value': discountValue` (preserving decimal percentages, `0` when cleared) so clearing a discount on `PUT /final-items` actually resets it on the backend instead of keeping the prior discount.

- [ ] **Step 4: Run Flutter unit tests & static analysis**

Run: `flutter test test/presentation/widgets/final_items_payload_test.dart && flutter analyze`
Expected: PASS, 0 analyzer errors/warnings on modified files.

- [ ] **Step 5: Commit Flutter payload fix**

```bash
git add lib/presentation/widgets/final_items_sheet.dart lib/data/datasources/job_remote_datasource.dart test/presentation/widgets/final_items_payload_test.dart
git commit -m "fix(final-items): omit null service_item_id, preserve fractional qty, and allow clearing discount"
```

---

### Task 3: Add Pre-Submit Client Validation & User-Friendly Feedback in `FinalItemsSheet`

**Files:**
- Modify: `lib/presentation/widgets/final_items_sheet.dart:236-245,373-380`
- Create: `test/presentation/widgets/final_items_sheet_validation_test.dart`

**Interfaces:**
- Consumes: `_items`, `_discountAmount`, `_subtotal`, `_dpAmount`, `AppToast.show`.
- Produces: Pure validation helper `String? validateFinalItemsBeforeSubmit({required List<double> quantities, required double subtotal, required double discountAmount, required double downPayment})`.

- [ ] **Step 1: Write failing unit tests in `test/presentation/widgets/final_items_sheet_validation_test.dart`**

Test assertions:
1. Empty quantities list returns `'Minimal satu item akhir harus dipilih.'`.
2. Any item quantity `<= 0` returns `'Jumlah atau ukuran setiap item harus lebih dari 0.'`.
3. `discountAmount > subtotal` returns `'Diskon tidak boleh melebihi subtotal.'`.
4. `downPayment > (subtotal - discountAmount)` returns `'Uang muka (DP) tidak boleh melebihi total akhir.'`.
5. Valid inputs return `null`.

- [ ] **Step 2: Run Flutter test to verify it fails**

Run: `flutter test test/presentation/widgets/final_items_sheet_validation_test.dart`
Expected: FAIL (`validateFinalItemsBeforeSubmit` not defined).

- [ ] **Step 3: Implement `validateFinalItemsBeforeSubmit` and wire into `_showSubmitConfirmation()` and `_submit()`**

Call `validateFinalItemsBeforeSubmit(...)` at the top of `_showSubmitConfirmation()` (before `showDialog`) and `_submit()`. If non-null, show `AppToast.show(context, errorMsg, type: ToastType.error)` and return early.

- [ ] **Step 4: Run Flutter tests and analyzer**

Run: `flutter test && flutter analyze`
Expected: PASS.

- [ ] **Step 5: Commit client validation**

```bash
git add lib/presentation/widgets/final_items_sheet.dart test/presentation/widgets/final_items_sheet_validation_test.dart
git commit -m "feat(final-items): validate quantities, discount, and DP before submit"
```

---

### Task 4: Fix `Sisa Tagihan` (`800 - 100 = 600`) via Shared Pricing Helper & Complete Optimistic State Sync

**Root cause:** In `lib/presentation/providers/jobs_provider.dart:168-182`, `JobsNotifier.submitFinalItems()` updates `finalItems`, `subtotalPrice`, and `finalTotalPrice`, but omits `discount`, `downPayment`, `outstandingBalance`, and `grandTotal` in `j.copyWith(...)` (and uses `discountType ?? j.discountType` which retains old discount type when cleared). Consequently, `Job.outstandingBalance` retains the pre-submit estimate's balance (e.g., `700.000 - 100.000 = 600.000`) while `subtotalPrice` / `finalTotalPrice` become `800.000`. Additionally, `JobDetailSheet` (`StatefulWidget`) holds a static `widget.job` snapshot and both `JobDetailSheet._buildPricingSection()` (`L331-339`) and `JobCard._ItemsSection` (`L285-287, L916-918`) read `job.outstandingBalance` blindly instead of reconciling it against `total - downPayment`.

**Files:**
- Create: `lib/core/utils/job_pricing.dart`
- Modify: `lib/domain/entities/job.dart:146-229`
- Modify: `lib/presentation/providers/jobs_provider.dart:157-184`
- Modify: `lib/presentation/widgets/job_detail_sheet.dart:1-55,323-342`
- Modify: `lib/presentation/widgets/job_card.dart:280-290,914-920`
- Create: `test/core/utils/job_pricing_test.dart`
- Create: `test/presentation/providers/jobs_notifier_pricing_test.dart`

**Interfaces:**
- Consumes: `Job`, `JobItem`, `InvoiceSummary`, `jobsByDateProvider`, `selectedDateProvider`.
- Produces:
  - `class JobPricing { final double subtotal, discount, total, downPayment, outstanding; const JobPricing(...); }`
  - `JobPricing computeJobPricing(Job job, {bool useFinalItems = true})`
  - `Job.copyWith(..., bool clearDiscountType = false)` so cleared discounts reset `discountType` to `null`.

- [ ] **Step 1: Write failing unit tests in `test/core/utils/job_pricing_test.dart` and `test/presentation/providers/jobs_notifier_pricing_test.dart`**

1. In `job_pricing_test.dart`:
   - `reconciles outstanding balance when job.outstandingBalance is stale (800k total, 100k DP, stale 600k -> returns 700k)`
   - `returns 0 outstanding when invoiceSummary.isPaid is true`
   - `clamps outstanding to 0 when downPayment exceeds total`
   - `handles 100% discount (finalTotalPrice == 0, subtotal > 0) without falling back to subtotal`
2. In `jobs_notifier_pricing_test.dart`:
   - `submitFinalItems updates subtotalPrice, finalTotalPrice, discount, downPayment, outstandingBalance, and grandTotal in state (700k est / 100k DP / 600k bal -> 800k final / 100k DP -> 700k bal)`
   - `submitFinalItems clears discount, discountType, and discountValue when discountType is null`

- [ ] **Step 2: Run Flutter tests to verify they fail**

Run: `flutter test test/core/utils/job_pricing_test.dart test/presentation/providers/jobs_notifier_pricing_test.dart`
Expected: FAIL (`job_pricing.dart` and updated `copyWith` behavior not yet implemented).

- [ ] **Step 3: Implement `computeJobPricing`, fix `Job.copyWith` & `JobsNotifier.submitFinalItems`, and wire `JobDetailSheet` & `JobCard`**

- Create `lib/core/utils/job_pricing.dart` with `JobPricing` and `computeJobPricing(Job job, {bool useFinalItems = true})`:
  - `subtotal`: `job.subtotalPrice > 0 ? job.subtotalPrice : items.fold(0.0, (s, i) => s + i.subtotal)`
  - `discount`: `job.discount.clamp(0.0, subtotal)`
  - `total`: if `job.subtotalPrice > 0 || job.finalTotalPrice > 0`, use `job.finalTotalPrice.clamp(0.0, double.infinity)`, else `(subtotal - discount).clamp(0.0, double.infinity)`
  - `downPayment`: `job.downPayment`
  - `outstanding`: `(job.invoiceSummary?.isPaid ?? false) ? 0.0 : (total - downPayment).clamp(0.0, double.infinity)`
- In `lib/domain/entities/job.dart`: add `bool clearDiscountType = false` to `copyWith(...)` so `discountType: clearDiscountType ? null : (discountType ?? this.discountType)`.
- In `lib/presentation/providers/jobs_provider.dart:157-184`: compute `discountAmount` (`percentage` or `nominal`, clamped `0..subtotalPrice`), `finalTotalPrice = (subtotalPrice - discountAmount).clamp(0.0, double.infinity)`, `effectiveDownPayment = downPayment > 0 ? downPayment : j.downPayment`, `outstandingBalance = (j.invoiceSummary?.isPaid ?? false) ? 0.0 : (finalTotalPrice - effectiveDownPayment).clamp(0.0, double.infinity)`, and update all of `discount`, `discountType`, `clearDiscountType: discountType == null`, `discountValue`, `downPayment`, `outstandingBalance`, and `grandTotal` in `copyWith(...)`.
- In `lib/presentation/widgets/job_detail_sheet.dart`:
  - Convert `JobDetailSheet` to `ConsumerStatefulWidget` and resolve `final job = ref.watch(jobsByDateProvider(ref.watch(selectedDateProvider))).valueOrNull?.where((j) => j.id == widget.job.id).firstOrNull ?? widget.job;` in `build()` so open sheets reflect refreshed API state immediately.
  - Replace inline math in `_buildPricingSection()` with `computeJobPricing(job, useFinalItems: hasFinalItems)`.
- In `lib/presentation/widgets/job_card.dart`: pass `pricing.total` / `pricing.outstanding` from `computeJobPricing(job, useFinalItems: showFinal)` into `_ItemsSection` so card summary and detail sheet can never disagree.

- [ ] **Step 4: Run full Flutter test suite & analyzer**

Run: `flutter test && flutter analyze`
Expected: PASS (all unit & widget tests pass, 0 analyzer errors).

- [ ] **Step 5: Commit pricing consistency fix**

```bash
git add lib/core/utils/job_pricing.dart lib/domain/entities/job.dart lib/presentation/providers/jobs_provider.dart lib/presentation/widgets/job_detail_sheet.dart lib/presentation/widgets/job_card.dart test/core/utils/job_pricing_test.dart test/presentation/providers/jobs_notifier_pricing_test.dart
git commit -m "fix(pricing): reconcile outstanding balance in JobsNotifier, JobDetailSheet, and JobCard"
```

---

### Task 5: Bump Version & Build Production Release APK with Standardized Naming

**Files:**
- Modify: `pubspec.yaml:4`

**Interfaces:**
- Consumes: Existing `version: 1.0.0+1` in `pubspec.yaml` and `Env.baseUrl` via `--dart-define=API_BASE_URL=...`.
- Produces: Version `1.0.1+2` release APK renamed cleanly for distribution (`yb-staff-v1.0.1-b2-prod-20261214.apk`).

- [ ] **Step 1: Bump `version` in `pubspec.yaml`**

Update line 4 from `version: 1.0.0+1` to `version: 1.0.1+2` (`versionCode` MUST increment `1 -> 2` so Android allows in-place upgrade over existing `1.0.0+1`).

- [ ] **Step 2: Build release APK using matching signing config & production API URL**

Run:
`flutter build apk --release --dart-define=API_BASE_URL=https://api.bersihinac.com`
Expected: `build/app/outputs/flutter-apk/app-release.apk` created with exit code 0.

- [ ] **Step 3: Copy & rename APK for distribution and commit `pubspec.yaml`**

Copy `build/app/outputs/flutter-apk/app-release.apk` to `yb-staff-v1.0.1-b2-prod-20261214.apk` (avoid spaces and `+` in filenames when sharing via WhatsApp/Drive).
```bash
git add pubspec.yaml
git commit -m "chore(release): bump version to 1.0.1+2"
```
