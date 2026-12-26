import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medcabinet/core/utils/date_utils.dart';
import 'package:medcabinet/data/med_cabinet_store.dart';
import 'package:medcabinet/data/seed_data.dart';
import 'package:medcabinet/data/services/alert_rule_engine.dart';
import 'package:medcabinet/data/services/medicine_code_parser.dart';
import 'package:medcabinet/data/services/service_contracts.dart';
import 'package:medcabinet/models/enums.dart';
import 'package:medcabinet/models/first_aid_item.dart';
import 'package:medcabinet/models/medicine.dart';

void main() {
  final DateTime today = DateTime(2026, 12, 26);

  group('Medicine status calculations', () {
    Medicine buildMed({
      required int qty,
      required int minStock,
      required DateTime expiry,
      DateTime? disposedAt,
    }) {
      return Medicine(
        id: 'test',
        name: 'Test Med',
        category: MedicineCategory.painRelief,
        form: MedicineForm.tablet,
        quantity: qty,
        unit: 'tablets',
        minStockThreshold: minStock,
        expiryDate: expiry,
        disposedAt: disposedAt,
      );
    }

    test('detects expired medicine', () {
      final Medicine med = buildMed(
        qty: 10,
        minStock: 2,
        expiry: today.subtract(const Duration(days: 1)),
      );
      expect(med.isExpired(now: today), isTrue);
      expect(med.status(now: today), MedicineStatus.expired);
    });

    test('detects expiring soon within 30 days', () {
      final Medicine med = buildMed(
        qty: 10,
        minStock: 2,
        expiry: today.add(const Duration(days: 10)),
      );
      expect(med.isExpiringSoon(now: today), isTrue);
      expect(med.status(now: today), MedicineStatus.expiringSoon);
    });

    test('detects low stock and out of stock', () {
      final Medicine low = buildMed(
        qty: 2,
        minStock: 4,
        expiry: today.add(const Duration(days: 90)),
      );
      final Medicine empty = buildMed(
        qty: 0,
        minStock: 4,
        expiry: today.add(const Duration(days: 90)),
      );
      expect(low.status(now: today), MedicineStatus.lowStock);
      expect(empty.status(now: today), MedicineStatus.outOfStock);
    });

    test('disposed overrides expiry and stock', () {
      final Medicine med = buildMed(
        qty: 0,
        minStock: 5,
        expiry: today.subtract(const Duration(days: 20)),
        disposedAt: today,
      );
      expect(med.status(now: today), MedicineStatus.disposed);
    });
  });

  group('MedCabinetStore', () {
    test('loads seed data and creates alerts', () {
      final MedCabinetStore store = MedCabinetStore(
        repository: SeedMedCabinetRepository(referenceDate: today),
      );
      expect(store.totalActiveMedicines, 6);
      expect(store.expiredCount, 1);
      expect(store.pendingDisposalCount, 1);
      expect(store.alerts, isNotEmpty);
    });

    test('settings toggles and theme mode update state', () {
      final MedCabinetStore store = MedCabinetStore(
        repository: SeedMedCabinetRepository(referenceDate: today),
      );
      store.setThemeMode(ThemeMode.dark);
      expect(store.themeMode, ThemeMode.dark);

      store.setExpiryWarningDays(7);
      expect(store.expiryWarningDays, 7);

      store.setEnableLowStockAlerts(false);
      expect(
        store.alerts.where((a) => a.type == AlertType.lowStock),
        isEmpty,
      );
    });

    test('completing disposal marks medicine as disposed', () {
      final MedCabinetStore store = MedCabinetStore(
        repository: SeedMedCabinetRepository(referenceDate: today),
      );
      final String reminderId = store.disposalReminders.first.id;
      store.completeDisposalReminder(reminderId);
      expect(store.expiredCount, 0);
      expect(store.pendingDisposalCount, 0);
    });

    test('toggling first-aid item updates readiness', () {
      final MedCabinetStore store = MedCabinetStore(
        repository: SeedMedCabinetRepository(referenceDate: today),
      );
      final double before = store.firstAidReadiness;
      store.toggleFirstAidItem('fa1');
      expect(store.firstAidReadiness, lessThan(before));
    });

    test('clear and restore manage empty state', () {
      final MedCabinetStore store = MedCabinetStore(
        repository: SeedMedCabinetRepository(referenceDate: today),
      );
      store.clearAllMedicinesForPreview();
      expect(store.isCabinetEmpty, isTrue);
      store.restoreSampleData();
      expect(store.isCabinetEmpty, isFalse);
      expect(store.totalActiveMedicines, 6);
    });

    test('findMedicine and deleteMedicine remove record and reminders', () {
      final MedCabinetStore store = MedCabinetStore(
        repository: SeedMedCabinetRepository(referenceDate: today),
      );
      expect(store.findMedicine('med3'), isNotNull);
      store.deleteMedicine('med3');
      expect(store.findMedicine('med3'), isNull);
      expect(
        store.disposalReminders.where((r) => r.medicineId == 'med3'),
        isEmpty,
      );
    });

    test('updateMedicine modifies record and syncs disposal reminder', () {
      final MedCabinetStore store = MedCabinetStore(
        repository: SeedMedCabinetRepository(referenceDate: today),
      );
      final Medicine expired = store.findMedicine('med3')!;
      final Medicine updated = expired.copyWith(
        name: 'Amoxicillin Fresh',
        quantity: 2,
        expiryDate: today.add(const Duration(days: 120)),
      );
      store.updateMedicine(updated);
      expect(store.findMedicine('med3')?.name, 'Amoxicillin Fresh');
      expect(store.findMedicine('med3')?.quantity, 2);
      expect(
        store.disposalReminders.where((r) => r.medicineId == 'med3'),
        isEmpty,
      );
    });
  });

  group('MedicineCodeParser', () {
    test('plain EAN-13 barcode never invents missing fields', () {
      final ScanResult result = MedicineCodeParser.parse('8901234567890');
      expect(result.isSuccess, isTrue);
      expect(result.format, 'EAN-13');
      expect(result.barcode, '8901234567890');
      expect(result.name, isNull);
      expect(result.strength, isNull);
      expect(result.batchNumber, isNull);
      expect(result.expiryDate, isNull);
    });

    test('parses GS1 parenthesized payload strictly', () {
      final ScanResult result = MedicineCodeParser.parse(
        '(01)08901234567890(17)270630(10)LOT42',
      );
      expect(result.isSuccess, isTrue);
      expect(result.barcode, '08901234567890');
      expect(result.expiryDate, DateTime(2027, 6, 30));
      expect(result.batchNumber, 'LOT42');
      expect(result.name, isNull);
      expect(result.strength, isNull);
    });

    test('parses JSON QR payload and leaves omitted fields null', () {
      final ScanResult result = MedicineCodeParser.parse(
        '{"name":"Cetirizine","strength":"10 mg","expiry":"2028-03-15"}',
      );
      expect(result.isSuccess, isTrue);
      expect(result.name, 'Cetirizine');
      expect(result.strength, '10 mg');
      expect(result.expiryDate, DateTime(2028, 3, 15));
      expect(result.barcode, isNull);
      expect(result.batchNumber, isNull);
    });

    test('empty payload returns error', () {
      final ScanResult result = MedicineCodeParser.parse('   ');
      expect(result.status, ScanStatus.error);
    });
  });

  group('AlertRuleEngine', () {
    test('deduplicates duplicate medicines and enforces mutually exclusive rules', () {
      final Medicine duplicateExpired = Medicine(
        id: 'dup1',
        name: 'Old Syrup',
        category: MedicineCategory.coldAndFlu,
        form: MedicineForm.syrup,
        quantity: 0,
        unit: 'bottle',
        minStockThreshold: 2,
        expiryDate: today.subtract(const Duration(days: 5)),
      );

      final alerts = AlertRuleEngine.evaluate(
        activeMedicines: <Medicine>[duplicateExpired, duplicateExpired],
        firstAidItems: const [],
        disposalReminders: const [],
        expiryWarningDays: 30,
        defaultLowStockThreshold: 4,
        enableExpiryAlerts: true,
        enableLowStockAlerts: true,
        enableDisposalReminders: true,
        now: today,
      );

      // Only 1 expiry alert + 1 stock alert despite duplicate medicine entries
      expect(alerts.length, 2);
      expect(alerts.map((a) => a.id).toSet().length, 2);
      expect(alerts.where((a) => a.reason == 'Expired').length, 1);
      expect(alerts.where((a) => a.reason == 'Out of Stock').length, 1);
    });

    test('applies default threshold when useDefaultThreshold is true', () {
      final Medicine usesDefault = Medicine(
        id: 'def1',
        name: 'Vitamin D',
        category: MedicineCategory.supplements,
        form: MedicineForm.tablet,
        quantity: 5,
        unit: 'tablets',
        minStockThreshold: 1,
        useDefaultThreshold: true,
        expiryDate: today.add(const Duration(days: 120)),
      );

      final lowDefault = AlertRuleEngine.evaluate(
        activeMedicines: <Medicine>[usesDefault],
        firstAidItems: const [],
        disposalReminders: const [],
        expiryWarningDays: 30,
        defaultLowStockThreshold: 3,
        enableExpiryAlerts: true,
        enableLowStockAlerts: true,
        enableDisposalReminders: true,
        now: today,
      );
      expect(lowDefault, isEmpty);

      final highDefault = AlertRuleEngine.evaluate(
        activeMedicines: <Medicine>[usesDefault],
        firstAidItems: const [],
        disposalReminders: const [],
        expiryWarningDays: 30,
        defaultLowStockThreshold: 6,
        enableExpiryAlerts: true,
        enableLowStockAlerts: true,
        enableDisposalReminders: true,
        now: today,
      );
      expect(highDefault.single.reason, 'Low Stock');
      expect(highDefault.single.medicineName, 'Vitamin D');
    });
  });

  group('First-Aid checklist CRUD', () {
    test('add, edit, adjust quantity, mark checked, and delete supply', () {
      final MedCabinetStore store = MedCabinetStore(
        repository: SeedMedCabinetRepository(referenceDate: today),
      );
      final int initialCount = store.firstAidItems.length;

      store.addFirstAidItem(
        const FirstAidItem(
          id: 'fa_new',
          name: 'Elastic Bandage Roll',
          category: FirstAidCategory.woundCare,
          quantity: 0,
          targetQuantity: 2,
          unit: 'rolls',
        ),
      );
      expect(store.firstAidItems.length, initialCount + 1);
      expect(
        store.firstAidMissingOrLowItems.any((i) => i.id == 'fa_new'),
        isTrue,
      );

      store.adjustFirstAidQuantity('fa_new', 2);
      final FirstAidItem updated =
          store.firstAidItems.firstWhere((i) => i.id == 'fa_new');
      expect(updated.quantity, 2);
      expect(updated.isInStock(), isTrue);
      expect(updated.lastCheckedAt, isNotNull);

      store.deleteFirstAidItem('fa_new');
      expect(store.firstAidItems.length, initialCount);
    });
  });

  group('Disposal reminder flow', () {
    test('mark Needs disposal with date and note, then mark Disposed', () {
      final MedCabinetStore store = MedCabinetStore(
        repository: SeedMedCabinetRepository(referenceDate: today),
      );
      final DateTime reminderDate = DateTime(2027, 1, 10);

      store.markMedicineNeedsDisposal(
        'med1',
        reminderDate: reminderDate,
        note: 'Ask local pharmacy about drop-off',
      );
      expect(store.findMedicine('med1')?.markedForDisposal, isTrue);
      final reminder = store.findDisposalReminderForMedicine('med1')!;
      expect(reminder.scheduledDate, reminderDate);
      expect(reminder.notes, 'Ask local pharmacy about drop-off');
      expect(reminder.statusLabel, 'Needs disposal');

      store.completeDisposalReminder(reminder.id, note: 'Dropped at pharmacy');
      expect(store.findMedicine('med1')?.disposedAt, isNotNull);
      expect(
        store.findDisposalReminderForMedicine('med1')?.statusLabel,
        'Disposed',
      );
      expect(
        store.findDisposalReminderForMedicine('med1')?.notes,
        'Dropped at pharmacy',
      );

      // Reopen reverts back to Needs disposal
      store.reopenDisposalReminder(reminder.id);
      expect(
        store.findDisposalReminderForMedicine('med1')?.statusLabel,
        'Needs disposal',
      );
    });

    test('guidance is location-neutral with no blanket trash or flush advice', () {
      final Medicine sample = Medicine(
        id: 'g1',
        name: 'Sample',
        category: MedicineCategory.painRelief,
        form: MedicineForm.tablet,
        quantity: 1,
        unit: 'tablet',
        minStockThreshold: 1,
        expiryDate: today,
      );
      final String guidance = recommendedDisposalMethod(sample).toLowerCase();
      expect(guidance.contains('pharmacy'), isTrue);
      expect(guidance.contains('vary by location'), isTrue);
      expect(guidance.contains('trash'), isFalse);
      expect(guidance.contains('flush'), isFalse);
      expect(guidance.contains('coffee grounds'), isFalse);
    });
  });

  group('Settings, notifications, and backup', () {
    test('denied notification permission keeps in-app alerts accessible', () async {
      final MedCabinetStore store = MedCabinetStore(
        repository: SeedMedCabinetRepository(referenceDate: today),
        notificationService: _DeniedNotificationService(),
      );
      final NotificationPermissionStatus status =
          await store.setNotificationsEnabled(true);
      expect(status, NotificationPermissionStatus.denied);
      expect(store.notificationsEnabled, isFalse);
      expect(store.alerts, isNotEmpty);
    });

    test('JSON backup exports and restores household data', () {
      final MedCabinetStore store = MedCabinetStore(
        repository: SeedMedCabinetRepository(referenceDate: today),
      );
      store.setHouseholdName('Priya Home');
      store.setLanguageCode('ta');
      store.setExpiryWarningDays(14);
      store.setDefaultLowStockThreshold(6);

      final String backup = store.exportBackupJson();
      store.clearAllMedicinesForPreview();
      expect(store.isCabinetEmpty, isTrue);

      store.importBackupJson(backup);
      expect(store.householdName, 'Priya Home');
      expect(store.languageCode, 'ta');
      expect(store.expiryWarningDays, 14);
      expect(store.defaultLowStockThreshold, 6);
      expect(store.totalActiveMedicines, 6);
      expect(store.firstAidItems.length, 7);
    });

    test('invalid backup JSON throws FormatException', () {
      final MedCabinetStore store = MedCabinetStore(
        repository: SeedMedCabinetRepository(referenceDate: today),
      );
      expect(
        () => store.importBackupJson('{"app":"OtherApp"}'),
        throwsFormatException,
      );
    });
  });

  group('AppDateUtils DST safety', () {
    test('daysUntil counts exact calendar days across DST boundaries', () {
      expect(
        AppDateUtils.daysUntil(
          DateTime(2026, 3, 9),
          reference: DateTime(2026, 3, 8),
        ),
        1,
      );
      expect(
        AppDateUtils.daysUntil(
          DateTime(2026, 11, 2),
          reference: DateTime(2026, 11, 1),
        ),
        1,
      );
    });
  });
}

class _DeniedNotificationService extends NoopNotificationService {
  @override
  Future<NotificationPermissionStatus> requestPermission() async =>
      NotificationPermissionStatus.denied;
}
