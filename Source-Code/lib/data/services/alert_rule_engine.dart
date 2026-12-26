import '../../core/utils/date_utils.dart';
import '../../models/app_alert.dart';
import '../../models/disposal_reminder.dart';
import '../../models/enums.dart';
import '../../models/first_aid_item.dart';
import '../../models/medicine.dart';

/// Pure-Dart rule engine that evaluates expiry, low-stock, disposal, and first-aid
/// alerts while strictly preventing duplicate entries.
abstract final class AlertRuleEngine {
  static List<AppAlert> evaluate({
    required List<Medicine> activeMedicines,
    required List<FirstAidItem> firstAidItems,
    required List<DisposalReminder> disposalReminders,
    required int expiryWarningDays,
    required int defaultLowStockThreshold,
    required bool enableExpiryAlerts,
    required bool enableLowStockAlerts,
    required bool enableDisposalReminders,
    DateTime? now,
  }) {
    final DateTime reference = now ?? DateTime.now();
    final List<AppAlert> results = <AppAlert>[];
    final Set<String> seenKeys = <String>{};

    void addUnique(AppAlert alert) {
      if (seenKeys.add(alert.id)) {
        results.add(alert);
      }
    }

    for (final Medicine med in activeMedicines) {
      final int threshold = med.effectiveThreshold(defaultLowStockThreshold);

      // 1. Expiry rules (mutually exclusive: expired vs expiring soon)
      if (enableExpiryAlerts) {
        if (med.isExpired(now: reference)) {
          addUnique(
            AppAlert(
              id: 'expiry_${med.id}',
              type: AlertType.expiry,
              severity: AlertSeverity.critical,
              reason: 'Expired',
              medicineName: med.name,
              relevantDate: med.expiryDate,
              actionLabel: 'Dispose Safely',
              title: '${med.name} is expired',
              message:
                  '${AppDateUtils.formatExpiryCountdown(med.expiryDate, now: reference)}. Remove from active use and dispose safely.',
              medicineId: med.id,
              createdAt: reference,
            ),
          );
        } else if (med.isExpiringSoon(
          thresholdDays: expiryWarningDays,
          now: reference,
        )) {
          addUnique(
            AppAlert(
              id: 'expiry_${med.id}',
              type: AlertType.expiry,
              severity: AlertSeverity.warning,
              reason: 'Expiring Soon',
              medicineName: med.name,
              relevantDate: med.expiryDate,
              actionLabel: 'Open Details',
              title: '${med.name} expires soon',
              message:
                  '${AppDateUtils.formatExpiryCountdown(med.expiryDate, now: reference)} (warning window: $expiryWarningDays days).',
              medicineId: med.id,
              createdAt: reference,
            ),
          );
        }
      }

      // 2. Stock rules (mutually exclusive: out of stock vs low stock)
      if (enableLowStockAlerts) {
        if (med.isOutOfStock) {
          addUnique(
            AppAlert(
              id: 'stock_${med.id}',
              type: AlertType.lowStock,
              severity: AlertSeverity.critical,
              reason: 'Out of Stock',
              medicineName: med.name,
              relevantDate: reference,
              actionLabel: 'Restock',
              title: '${med.name} is out of stock',
              message:
                  '0 ${med.unit} remaining (threshold: $threshold ${med.unit}).',
              medicineId: med.id,
              createdAt: reference,
            ),
          );
        } else if (med.quantity <= threshold) {
          addUnique(
            AppAlert(
              id: 'stock_${med.id}',
              type: AlertType.lowStock,
              severity: AlertSeverity.warning,
              reason: 'Low Stock',
              medicineName: med.name,
              relevantDate: reference,
              actionLabel: 'Restock',
              title: '${med.name} is running low',
              message:
                  '${med.quantity} ${med.unit} left (threshold: $threshold ${med.unit}${med.useDefaultThreshold ? ', default' : ''}).',
              medicineId: med.id,
              createdAt: reference,
            ),
          );
        }
      }
    }

    // 3. Pending safe disposal summary (one deduplicated reminder alert)
    if (enableDisposalReminders) {
      final List<DisposalReminder> pending = disposalReminders
          .where((DisposalReminder r) => !r.isCompleted)
          .toList();
      if (pending.isNotEmpty) {
        pending.sort((DisposalReminder a, DisposalReminder b) =>
            a.scheduledDate.compareTo(b.scheduledDate));
        addUnique(
          AppAlert(
            id: 'disposal_summary',
            type: AlertType.disposal,
            severity: AlertSeverity.warning,
            reason: 'Safe Disposal',
            medicineName: pending.length == 1
                ? pending.first.medicineName
                : '${pending.length} expired medicines',
            relevantDate: pending.first.scheduledDate,
            actionLabel: 'View Disposal',
            title: pending.length == 1
                ? 'Disposal reminder pending'
                : '${pending.length} disposal reminders pending',
            message:
                'Next safe drop-off target: ${AppDateUtils.formatShort(pending.first.scheduledDate)}.',
            medicineId: pending.length == 1 ? pending.first.medicineId : null,
            createdAt: reference,
          ),
        );
      }
    }

    // 4. First-aid expired items
    for (final FirstAidItem item in firstAidItems) {
      if (item.isExpired(now: reference)) {
        addUnique(
          AppAlert(
            id: 'fa_expiry_${item.id}',
            type: AlertType.firstAid,
            severity: AlertSeverity.warning,
            reason: 'First-Aid Expired',
            medicineName: item.name,
            relevantDate: item.expiryDate,
            actionLabel: 'Open First Aid',
            title: 'First-aid: ${item.name} expired',
            message: 'Replace this item to keep your family kit ready.',
            createdAt: reference,
          ),
        );
      }
    }

    results.sort((AppAlert a, AppAlert b) {
      final int severityCompare = b.severity.index.compareTo(a.severity.index);
      if (severityCompare != 0) return severityCompare;
      final DateTime ad = a.relevantDate ?? a.createdAt;
      final DateTime bd = b.relevantDate ?? b.createdAt;
      return ad.compareTo(bd);
    });

    return results;
  }
}
