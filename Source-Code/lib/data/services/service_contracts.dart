import '../../models/disposal_reminder.dart';
import '../../models/family_member.dart';
import '../../models/first_aid_item.dart';
import '../../models/medicine.dart';
import 'medicine_code_parser.dart';

export 'medicine_code_parser.dart';

/// Permission status for the project's local notification system.
enum NotificationPermissionStatus {
  granted,
  denied,
  unavailable,
  unknown,
}

/// Service contract for barcode/QR camera scanning integration.
/// Wire a platform plugin such as `mobile_scanner` here when ready.
abstract interface class BarcodeScannerService {
  Future<ScanResult> scanBarcode();
}

/// Service contract for local notification scheduling and permission checks.
/// Wire a platform plugin such as `flutter_local_notifications` here when ready.
abstract interface class NotificationService {
  Future<void> initialize();
  Future<NotificationPermissionStatus> checkPermission();
  Future<NotificationPermissionStatus> requestPermission();
  Future<void> scheduleDailyReminder({
    required int hour,
    required int minute,
  });
  Future<void> scheduleExpiryAlert(Medicine medicine, {required int daysBefore});
  Future<void> scheduleDisposalReminder(DisposalReminder reminder);
  Future<void> cancelAll();
}

/// Repository interface to allow swapping in-memory state for SQLite/Drift.
abstract interface class MedCabinetRepository {
  List<FamilyMember> loadFamilyMembers();
  List<Medicine> loadMedicines();
  List<FirstAidItem> loadFirstAidItems();
  List<DisposalReminder> loadDisposalReminders();
}

/// Honest fallback scanner reporting camera unavailability until a camera plugin is configured.
class MockBarcodeScannerService implements BarcodeScannerService {
  @override
  Future<ScanResult> scanBarcode() async {
    return const ScanResult(
      status: ScanStatus.unavailable,
      errorMessage:
          'Live camera scanning is not available on this build yet. You can paste a barcode/QR value below or continue manually.',
    );
  }
}

/// Safe fallback local notification service when no native plugin is attached yet.
/// Always leaves in-app alerts available in the Alerts tab.
class NoopNotificationService implements NotificationService {
  @override
  Future<void> initialize() async {}

  @override
  Future<NotificationPermissionStatus> checkPermission() async =>
      NotificationPermissionStatus.unavailable;

  @override
  Future<NotificationPermissionStatus> requestPermission() async =>
      NotificationPermissionStatus.unavailable;

  @override
  Future<void> scheduleDailyReminder({
    required int hour,
    required int minute,
  }) async {}

  @override
  Future<void> scheduleExpiryAlert(
    Medicine medicine, {
    required int daysBefore,
  }) async {}

  @override
  Future<void> scheduleDisposalReminder(DisposalReminder reminder) async {}

  @override
  Future<void> cancelAll() async {}
}

/// General, location-neutral disposal guidance.
/// Disposal rules vary by region, so never give blanket trash or flush advice.
String recommendedDisposalMethod(Medicine medicine) {
  if (medicine.isPrescription) {
    return 'Disposal rules vary by location. Check with a local pharmacy or local medicine-waste program for prescription take-back options.';
  }
  return 'Disposal rules vary by location. Check with a local pharmacy, clinic, or local medicine-waste guidance for safe disposal.';
}
