import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_utils.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/med_cabinet_store.dart';
import '../../data/services/service_contracts.dart';
import '../../models/family_member.dart';
import '../../models/medicine.dart';
import '../add_medicine/medicine_form_screen.dart';
import '../alerts/disposal_reminder_sheet.dart';

/// Full details view for a single household medicine with stock and disposal controls.
class MedicineDetailsScreen extends StatelessWidget {
  const MedicineDetailsScreen({
    super.key,
    required this.medicineId,
  });

  final String medicineId;

  @override
  Widget build(BuildContext context) {
    final MedCabinetStore store = MedCabinetScope.of(context);
    final Medicine? medicine = store.findMedicine(medicineId);

    if (medicine == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Medicine Details')),
        body: EmptyStateView(
          icon: Icons.medication_outlined,
          title: 'Medicine not found',
          message: 'This medicine may have been removed from your cabinet.',
          actionLabel: 'Go Back',
          onAction: () => Navigator.of(context).pop(),
        ),
      );
    }

    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool isExpired = medicine.isExpired();
    final bool isExpiringSoon =
        medicine.isExpiringSoon(thresholdDays: store.expiryWarningDays);
    final bool isOutOfStock = medicine.isOutOfStock;
    final int threshold = store.effectiveThresholdFor(medicine);
    final bool isLowStock =
        medicine.isLowStockWithDefault(store.defaultLowStockThreshold);
    final bool isDisposed = medicine.disposedAt != null;
    final bool needsDisposal = medicine.markedForDisposal && !isDisposed;
    final FamilyMember? member = store.findMember(medicine.assignedMemberId);

    final double stockRatio = threshold <= 0
        ? (medicine.quantity > 0 ? 1.0 : 0.0)
        : (medicine.quantity / (threshold * 2)).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Medicine Details'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Edit medicine',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _openEdit(context, medicine),
          ),
          IconButton(
            tooltip: 'Delete medicine',
            icon: const Icon(Icons.delete_forever_outlined),
            onPressed: () => _confirmDelete(context, store, medicine),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xxl,
          ),
          children: <Widget>[
            // Header Card
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    medicine.name,
                    style: textTheme.headlineSmall,
                  ),
                  if (medicine.genericName != null &&
                      medicine.genericName!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        medicine.genericName!,
                        style: textTheme.bodyMedium,
                      ),
                    ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    medicine.strength == null || medicine.strength!.isEmpty
                        ? '${medicine.form.label} · ${medicine.category.label}'
                        : '${medicine.strength} · ${medicine.form.label} · ${medicine.category.label}',
                    style: textTheme.bodyLarge,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: <Widget>[
                      if (isDisposed)
                        const StatusBadge(
                          label: 'Disposed',
                          icon: Icons.delete_outline,
                          tone: BadgeTone.neutral,
                        ),
                      if (needsDisposal)
                        const StatusBadge(
                          label: 'Needs disposal',
                          icon: Icons.schedule,
                          tone: BadgeTone.danger,
                        ),
                      if (isExpired)
                        const StatusBadge(
                          label: 'Expired',
                          icon: Icons.error_outline,
                          tone: BadgeTone.danger,
                        ),
                      if (isExpiringSoon)
                        StatusBadge(
                          label: 'Expiring Soon',
                          icon: Icons.schedule,
                          tone: BadgeTone.warning,
                          semanticLabel:
                              'Expiring within ${store.expiryWarningDays} days',
                        ),
                      if (isOutOfStock)
                        const StatusBadge(
                          label: 'Out of Stock',
                          icon: Icons.inventory_2_outlined,
                          tone: BadgeTone.danger,
                        ),
                      if (isLowStock)
                        const StatusBadge(
                          label: 'Low Stock',
                          icon: Icons.trending_down,
                          tone: BadgeTone.info,
                        ),
                      if (!isDisposed &&
                          !isExpired &&
                          !isExpiringSoon &&
                          !isOutOfStock &&
                          !isLowStock)
                        const StatusBadge(
                          label: 'In Stock & Safe',
                          icon: Icons.check_circle_outline,
                          tone: BadgeTone.success,
                        ),
                      if (medicine.isPrescription)
                        const StatusBadge(
                          label: 'Prescription',
                          icon: Icons.assignment_outlined,
                          tone: BadgeTone.neutral,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Stock & Quantity Card
            const SectionHeader(title: 'Quantity & Stock'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        '${medicine.quantity} ${medicine.unit}',
                        style: textTheme.headlineSmall,
                      ),
                      Text(
                        'Min alert: $threshold ${medicine.unit}${medicine.useDefaultThreshold ? ' (default)' : ''}',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Semantics(
                    label:
                        'Stock level: ${medicine.quantity} ${medicine.unit}, minimum threshold $threshold ${medicine.unit}',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: stockRatio,
                        minHeight: 8,
                        color: isOutOfStock
                            ? AppColors.danger
                            : (isLowStock ? AppColors.warning : AppColors.success),
                      ),
                    ),
                  ),
                  if (!isDisposed) ...<Widget>[
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: <Widget>[
                        OutlinedButton.icon(
                          onPressed: medicine.quantity > 0
                              ? () => store.adjustMedicineQuantity(medicine.id, -1)
                              : null,
                          icon: const Icon(Icons.remove),
                          label: const Text('Use 1'),
                        ),
                        FilledButton.icon(
                          onPressed: () =>
                              store.adjustMedicineQuantity(medicine.id, 1),
                          icon: const Icon(Icons.add),
                          label: const Text('Add 1'),
                        ),
                        OutlinedButton(
                          onPressed: () =>
                              store.adjustMedicineQuantity(medicine.id, 5),
                          child: const Text('+5'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Expiry & Safe Disposal
            const SectionHeader(title: 'Expiry & Safety'),
            AppCard(
              borderColor: isExpired
                  ? AppColors.danger.withAlpha(110)
                  : (isExpiringSoon ? AppColors.warning.withAlpha(110) : null),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _DetailRow(
                    icon: Icons.event_outlined,
                    label: 'Expiry date',
                    value: AppDateUtils.formatShort(medicine.expiryDate),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _DetailRow(
                    icon: Icons.timelapse_outlined,
                    label: 'Status',
                    value: isDisposed
                        ? 'Disposed on ${AppDateUtils.formatShort(medicine.disposedAt!)}'
                        : AppDateUtils.formatExpiryCountdown(medicine.expiryDate),
                  ),
                  if (medicine.openedDate != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.sm),
                    _DetailRow(
                      icon: Icons.lock_open_outlined,
                      label: 'Opened on',
                      value: AppDateUtils.formatShort(medicine.openedDate!),
                    ),
                  ],
                  if (isExpired || isExpiringSoon) ...<Widget>[
                    const Divider(height: AppSpacing.xl),
                    Text(
                      'Safe Disposal Guidance',
                      style: textTheme.labelLarge,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      recommendedDisposalMethod(medicine),
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Storage & Record Metadata
            const SectionHeader(title: 'Storage & Details'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _DetailRow(
                    icon: Icons.place_outlined,
                    label: 'Storage location',
                    value: medicine.storageLocation,
                  ),
                  if (member != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.sm),
                    _DetailRow(
                      icon: Icons.person_outline,
                      label: 'Assigned to',
                      value: member.allergies.isEmpty
                          ? '${member.name} (${member.role})'
                          : '${member.name} (${member.role}) · Allergies: ${member.allergies.join(', ')}',
                    ),
                  ],
                  if (medicine.batchNumber != null &&
                      medicine.batchNumber!.isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppSpacing.sm),
                    _DetailRow(
                      icon: Icons.confirmation_number_outlined,
                      label: 'Batch number',
                      value: medicine.batchNumber!,
                    ),
                  ],
                  if (medicine.barcode != null &&
                      medicine.barcode!.isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppSpacing.sm),
                    _DetailRow(
                      icon: Icons.qr_code_2_outlined,
                      label: 'Barcode',
                      value: medicine.barcode!,
                    ),
                  ],
                  if (medicine.notes != null && medicine.notes!.isNotEmpty) ...<Widget>[
                    const Divider(height: AppSpacing.xl),
                    Text('Notes', style: textTheme.labelLarge),
                    const SizedBox(height: AppSpacing.xs),
                    Text(medicine.notes!, style: textTheme.bodyMedium),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Actions
            OutlinedButton.icon(
              onPressed: () => _openEdit(context, medicine),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit Medicine'),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (!isDisposed) ...<Widget>[
              FilledButton.icon(
                onPressed: () => _openDisposalSheet(
                  context,
                  store,
                  medicine,
                  initialDisposed: false,
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: (isExpired || needsDisposal)
                      ? AppColors.danger
                      : Theme.of(context).colorScheme.primary,
                ),
                icon: const Icon(Icons.delete_outline),
                label: Text(
                  needsDisposal
                      ? 'Update Disposal Reminder'
                      : 'Mark Needs Disposal / Disposed',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ] else ...<Widget>[
              OutlinedButton.icon(
                onPressed: () => _openDisposalSheet(
                  context,
                  store,
                  medicine,
                  initialDisposed: true,
                ),
                icon: const Icon(Icons.restore_from_trash_outlined),
                label: const Text('Update Disposal Status'),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            OutlinedButton.icon(
              onPressed: () => _confirmDelete(context, store, medicine),
              icon: const Icon(Icons.delete_forever_outlined),
              label: const Text('Delete Medicine'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openEdit(BuildContext context, Medicine medicine) async {
    final MedicineFormResult? result =
        await Navigator.of(context).push<MedicineFormResult>(
      MaterialPageRoute<MedicineFormResult>(
        builder: (BuildContext routeContext) => MedicineFormScreen(
          existingMedicine: medicine,
        ),
      ),
    );
    if (result == MedicineFormResult.deleted && context.mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _openDisposalSheet(
    BuildContext context,
    MedCabinetStore store,
    Medicine medicine, {
    required bool initialDisposed,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (BuildContext sheetContext) => DisposalReminderSheet(
        medicineId: medicine.id,
        medicineName: medicine.name,
        existingReminder: store.findDisposalReminderForMedicine(medicine.id),
        initialDisposed: initialDisposed,
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    MedCabinetStore store,
    Medicine medicine,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Delete medicine?'),
        content: Text(
          'Remove ${medicine.name} from your family medicine cabinet permanently?',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      store.deleteMedicine(medicine.id);
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted ${medicine.name}.')),
      );
    }
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 18, color: textTheme.bodyMedium?.color),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(label, style: textTheme.bodyMedium),
              Text(value, style: textTheme.bodyLarge),
            ],
          ),
        ),
      ],
    );
  }
}
