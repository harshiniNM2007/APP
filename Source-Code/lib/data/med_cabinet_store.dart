import 'package:flutter/material.dart';

import '../models/app_alert.dart';
import '../models/disposal_reminder.dart';
import '../models/enums.dart';
import '../models/family_member.dart';
import '../models/first_aid_item.dart';
import '../models/medicine.dart';
import 'services/alert_rule_engine.dart';
import 'services/backup_export_service.dart';
import 'services/service_contracts.dart';

/// View loading lifecycle for dashboard and future async repository calls.
enum LoadState { loading, ready, error }

/// Central reactive store for MedCabinet state, preferences, alerts, and disposal reminders.
class MedCabinetStore extends ChangeNotifier {
  MedCabinetStore({
    required MedCabinetRepository repository,
    BarcodeScannerService? scannerService,
    NotificationService? notificationService,
    LoadState initialLoadState = LoadState.ready,
    String? initialErrorMessage,
  })  : _repository = repository,
        _scannerService = scannerService ?? MockBarcodeScannerService(),
        _notificationService =
            notificationService ?? NoopNotificationService(),
        _loadState = initialLoadState,
        _errorMessage = initialErrorMessage,
        _familyMembers = List<FamilyMember>.from(repository.loadFamilyMembers()),
        _medicines = List<Medicine>.from(repository.loadMedicines()),
        _firstAidItems = List<FirstAidItem>.from(repository.loadFirstAidItems()),
        _disposalReminders =
            List<DisposalReminder>.from(repository.loadDisposalReminders()) {
    _syncExpiredDisposalReminders();
  }

  final MedCabinetRepository _repository;
  final BarcodeScannerService _scannerService;
  final NotificationService _notificationService;

  final List<FamilyMember> _familyMembers;
  final List<Medicine> _medicines;
  final List<FirstAidItem> _firstAidItems;
  final List<DisposalReminder> _disposalReminders;

  LoadState _loadState;
  String? _errorMessage;

  // User settings & privacy-minimal household profile
  ThemeMode _themeMode = ThemeMode.system;
  String _householdName = 'Family Medicine Cabinet';
  String _languageCode = 'en';
  int _expiryWarningDays = 30;
  int _defaultLowStockThreshold = 4;
  bool _notificationsEnabled = true;
  TimeOfDay _preferredReminderTime = const TimeOfDay(hour: 9, minute: 0);
  NotificationPermissionStatus _notificationPermission =
      NotificationPermissionStatus.unknown;
  bool _enableExpiryAlerts = true;
  bool _enableLowStockAlerts = true;
  bool _enableDisposalReminders = true;

  BarcodeScannerService get scannerService => _scannerService;
  NotificationService get notificationService => _notificationService;

  LoadState get loadState => _loadState;
  bool get isLoading => _loadState == LoadState.loading;
  bool get hasError => _loadState == LoadState.error;
  String get errorMessage =>
      _errorMessage ?? 'Something went wrong while loading your cabinet.';

  ThemeMode get themeMode => _themeMode;
  String get householdName => _householdName;
  String get languageCode => _languageCode;
  int get expiryWarningDays => _expiryWarningDays;
  int get defaultLowStockThreshold => _defaultLowStockThreshold;
  bool get notificationsEnabled => _notificationsEnabled;
  TimeOfDay get preferredReminderTime => _preferredReminderTime;
  NotificationPermissionStatus get notificationPermission =>
      _notificationPermission;
  bool get enableExpiryAlerts => _enableExpiryAlerts;
  bool get enableLowStockAlerts => _enableLowStockAlerts;
  bool get enableDisposalReminders => _enableDisposalReminders;

  int effectiveThresholdFor(Medicine medicine) =>
      medicine.effectiveThreshold(_defaultLowStockThreshold);

  List<FamilyMember> get familyMembers =>
      List<FamilyMember>.unmodifiable(_familyMembers);
  List<Medicine> get medicines => List<Medicine>.unmodifiable(_medicines);
  List<Medicine> get activeMedicines => _medicines
      .where((Medicine m) => m.disposedAt == null)
      .toList(growable: false);
  List<FirstAidItem> get firstAidItems =>
      List<FirstAidItem>.unmodifiable(_firstAidItems);
  List<DisposalReminder> get disposalReminders =>
      List<DisposalReminder>.unmodifiable(_disposalReminders);

  bool get isCabinetEmpty => activeMedicines.isEmpty;

  // Summary counts for dashboard cards and navigation badges
  int get totalActiveMedicines => activeMedicines.length;

  int get expiredCount =>
      activeMedicines.where((Medicine m) => m.isExpired()).length;

  int get expiringSoonCount => activeMedicines
      .where((Medicine m) => m.isExpiringSoon(thresholdDays: _expiryWarningDays))
      .length;

  int get lowStockCount => activeMedicines
      .where((Medicine m) =>
          m.isOutOfStock ||
          m.isLowStockWithDefault(_defaultLowStockThreshold))
      .length;

  int get pendingDisposalCount =>
      _disposalReminders.where((DisposalReminder r) => !r.isCompleted).length;

  int get firstAidReadyCount =>
      _firstAidItems.where((FirstAidItem item) => item.isReady()).length;

  int get firstAidExpiredCount =>
      _firstAidItems.where((FirstAidItem item) => item.isExpired()).length;

  int get firstAidUnderstockedCount => _firstAidItems
      .where((FirstAidItem item) => item.isMissing || item.isUnderstocked)
      .length;

  int get firstAidInStockCount =>
      _firstAidItems.where((FirstAidItem item) => item.isInStock()).length;

  int get firstAidNeededCount =>
      _firstAidItems.where((FirstAidItem item) => item.isNeeded()).length;

  List<FirstAidItem> get firstAidMissingOrLowItems => _firstAidItems
      .where((FirstAidItem item) => item.isNeeded())
      .toList(growable: false);

  double get firstAidReadiness {
    if (_firstAidItems.isEmpty) return 0;
    return firstAidReadyCount / _firstAidItems.length;
  }

  /// Dynamically derives deduplicated expiry, low-stock, disposal, and first-aid alerts.
  List<AppAlert> get alerts => AlertRuleEngine.evaluate(
        activeMedicines: activeMedicines,
        firstAidItems: _firstAidItems,
        disposalReminders: _disposalReminders,
        expiryWarningDays: _expiryWarningDays,
        defaultLowStockThreshold: _defaultLowStockThreshold,
        enableExpiryAlerts: _enableExpiryAlerts,
        enableLowStockAlerts: _enableLowStockAlerts,
        enableDisposalReminders: _enableDisposalReminders,
      );

  int get urgentAlertCount => alerts
      .where((AppAlert a) =>
          a.severity == AlertSeverity.critical ||
          a.severity == AlertSeverity.warning)
      .length;

  FamilyMember? findMember(String? id) {
    if (id == null) return null;
    for (final FamilyMember member in _familyMembers) {
      if (member.id == id) return member;
    }
    return null;
  }

  Medicine? findMedicine(String id) {
    for (final Medicine med in _medicines) {
      if (med.id == id) return med;
    }
    return null;
  }

  DisposalReminder? findDisposalReminderForMedicine(String medicineId) {
    for (final DisposalReminder r in _disposalReminders) {
      if (r.medicineId == medicineId) return r;
    }
    return null;
  }

  // Lifecycle & state helpers
  Future<void> refresh({Duration delay = const Duration(milliseconds: 500)}) async {
    _loadState = LoadState.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      await Future<void>.delayed(delay);
      _loadState = LoadState.ready;
      _errorMessage = null;
    } catch (error) {
      _loadState = LoadState.error;
      _errorMessage = error.toString();
    }
    notifyListeners();
  }

  void setLoadState(LoadState state, {String? errorMessage}) {
    _loadState = state;
    _errorMessage = errorMessage;
    notifyListeners();
  }

  void simulateError([
    String message = 'Could not sync your local medicine records. Please try again.',
  ]) {
    _loadState = LoadState.error;
    _errorMessage = message;
    notifyListeners();
  }

  void clearErrorAndRetry() {
    _errorMessage = null;
    _loadState = LoadState.ready;
    notifyListeners();
  }

  void clearAllMedicinesForPreview() {
    _medicines.clear();
    _disposalReminders.clear();
    _loadState = LoadState.ready;
    _errorMessage = null;
    notifyListeners();
  }

  void restoreSampleData() {
    _familyMembers
      ..clear()
      ..addAll(_repository.loadFamilyMembers());
    _medicines
      ..clear()
      ..addAll(_repository.loadMedicines());
    _firstAidItems
      ..clear()
      ..addAll(_repository.loadFirstAidItems());
    _disposalReminders
      ..clear()
      ..addAll(_repository.loadDisposalReminders());
    _syncExpiredDisposalReminders();
    _loadState = LoadState.ready;
    _errorMessage = null;
    notifyListeners();
  }

  // Preferences setters
  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
  }

  void setExpiryWarningDays(int days) {
    if (_expiryWarningDays == days) return;
    _expiryWarningDays = days;
    notifyListeners();
  }

  void setDefaultLowStockThreshold(int threshold) {
    final int clamped = threshold.clamp(0, 999);
    if (_defaultLowStockThreshold == clamped) return;
    _defaultLowStockThreshold = clamped;
    notifyListeners();
  }

  void setHouseholdName(String name) {
    final String trimmed = name.trim();
    if (trimmed.isEmpty || trimmed == _householdName) return;
    _householdName = trimmed;
    notifyListeners();
  }

  void setLanguageCode(String code) {
    if (_languageCode == code) return;
    _languageCode = code;
    notifyListeners();
  }

  Future<NotificationPermissionStatus> setNotificationsEnabled(
    bool enabled,
  ) async {
    if (!enabled) {
      _notificationsEnabled = false;
      await _notificationService.cancelAll();
      notifyListeners();
      return _notificationPermission;
    }

    final NotificationPermissionStatus status =
        await _notificationService.requestPermission();
    _notificationPermission = status;
    if (status == NotificationPermissionStatus.granted) {
      _notificationsEnabled = true;
      await _notificationService.scheduleDailyReminder(
        hour: _preferredReminderTime.hour,
        minute: _preferredReminderTime.minute,
      );
    } else {
      // Keep in-app alerts accessible even when OS notifications are denied/unavailable.
      _notificationsEnabled = false;
    }
    notifyListeners();
    return status;
  }

  Future<void> setPreferredReminderTime(TimeOfDay time) async {
    _preferredReminderTime = time;
    if (_notificationsEnabled &&
        _notificationPermission == NotificationPermissionStatus.granted) {
      await _notificationService.scheduleDailyReminder(
        hour: time.hour,
        minute: time.minute,
      );
    }
    notifyListeners();
  }

  String exportBackupJson() => BackupExportService.exportJson(
        householdName: _householdName,
        expiryWarningDays: _expiryWarningDays,
        defaultLowStockThreshold: _defaultLowStockThreshold,
        languageCode: _languageCode,
        reminderHour: _preferredReminderTime.hour,
        reminderMinute: _preferredReminderTime.minute,
        medicines: _medicines,
        firstAidItems: _firstAidItems,
        disposalReminders: _disposalReminders,
        familyMembers: _familyMembers,
      );

  void importBackupJson(String rawJson) {
    final BackupPayload payload = BackupExportService.importJson(rawJson);
    _householdName = payload.householdName;
    if (payload.expiryWarningDays != null) {
      _expiryWarningDays = payload.expiryWarningDays!.clamp(1, 365);
    }
    if (payload.defaultLowStockThreshold != null) {
      _defaultLowStockThreshold =
          payload.defaultLowStockThreshold!.clamp(0, 999);
    }
    if (payload.languageCode != null && payload.languageCode!.isNotEmpty) {
      _languageCode = payload.languageCode!;
    }
    if (payload.reminderHour != null && payload.reminderMinute != null) {
      _preferredReminderTime = TimeOfDay(
        hour: payload.reminderHour!.clamp(0, 23),
        minute: payload.reminderMinute!.clamp(0, 59),
      );
    }
    _familyMembers
      ..clear()
      ..addAll(payload.familyMembers);
    _medicines
      ..clear()
      ..addAll(payload.medicines);
    _firstAidItems
      ..clear()
      ..addAll(payload.firstAidItems);
    _disposalReminders
      ..clear()
      ..addAll(payload.disposalReminders);
    _loadState = LoadState.ready;
    _errorMessage = null;
    notifyListeners();
  }

  void setEnableExpiryAlerts(bool value) {
    if (_enableExpiryAlerts == value) return;
    _enableExpiryAlerts = value;
    notifyListeners();
  }

  void setEnableLowStockAlerts(bool value) {
    if (_enableLowStockAlerts == value) return;
    _enableLowStockAlerts = value;
    notifyListeners();
  }

  void setEnableDisposalReminders(bool value) {
    if (_enableDisposalReminders == value) return;
    _enableDisposalReminders = value;
    notifyListeners();
  }

  // Domain mutations
  void addMedicine(Medicine medicine) {
    _medicines.insert(0, medicine);
    _syncExpiredDisposalReminders();
    if (_loadState != LoadState.ready) {
      _loadState = LoadState.ready;
      _errorMessage = null;
    }
    notifyListeners();
  }

  void updateMedicine(Medicine updated) {
    final int index = _medicines.indexWhere((Medicine m) => m.id == updated.id);
    if (index == -1) return;
    _medicines[index] = updated;

    // Keep disposal reminders aligned if name, expiry, or disposal flag changed.
    final bool needsDisp = updated.needsDisposal();
    final int reminderIndex = _disposalReminders
        .indexWhere((DisposalReminder r) => r.medicineId == updated.id);
    if (!needsDisp &&
        reminderIndex != -1 &&
        !_disposalReminders[reminderIndex].isCompleted) {
      _disposalReminders.removeAt(reminderIndex);
    } else if (needsDisp && reminderIndex != -1) {
      _disposalReminders[reminderIndex] =
          _disposalReminders[reminderIndex].copyWith(
        medicineName: updated.strength != null && updated.strength!.isNotEmpty
            ? '${updated.name} (${updated.strength})'
            : updated.name,
        expiryDate: updated.expiryDate,
        disposalMethod: recommendedDisposalMethod(updated),
      );
    }

    _syncExpiredDisposalReminders();
    notifyListeners();
  }

  void adjustMedicineQuantity(String id, int delta) {
    final int index = _medicines.indexWhere((Medicine m) => m.id == id);
    if (index == -1) return;
    final Medicine current = _medicines[index];
    final int nextQuantity = (current.quantity + delta).clamp(0, 10000);
    _medicines[index] = current.copyWith(quantity: nextQuantity);
    notifyListeners();
  }

  void markMedicineNeedsDisposal(
    String id, {
    DateTime? reminderDate,
    String? note,
  }) {
    final int index = _medicines.indexWhere((Medicine m) => m.id == id);
    if (index == -1) return;
    final DateTime now = DateTime.now();
    final Medicine med = _medicines[index].copyWith(
      markedForDisposal: true,
      clearDisposedAt: true,
    );
    _medicines[index] = med;

    final DateTime targetDate = reminderDate ??
        DateTime(now.year, now.month, now.day).add(const Duration(days: 3));
    final String displayName = med.strength != null && med.strength!.isNotEmpty
        ? '${med.name} (${med.strength})'
        : med.name;

    final int rIndex = _disposalReminders
        .indexWhere((DisposalReminder r) => r.medicineId == id);
    if (rIndex != -1) {
      _disposalReminders[rIndex] = _disposalReminders[rIndex].copyWith(
        medicineName: displayName,
        expiryDate: med.expiryDate,
        scheduledDate: targetDate,
        status: reminderDate != null
            ? DisposalStatus.scheduled
            : DisposalStatus.pending,
        clearCompletedAt: true,
        notes: note ?? _disposalReminders[rIndex].notes,
        disposalMethod: recommendedDisposalMethod(med),
      );
    } else {
      _disposalReminders.insert(
        0,
        DisposalReminder(
          id: 'dr_${med.id}',
          medicineId: med.id,
          medicineName: displayName,
          expiryDate: med.expiryDate,
          scheduledDate: targetDate,
          disposalMethod: recommendedDisposalMethod(med),
          status: reminderDate != null
              ? DisposalStatus.scheduled
              : DisposalStatus.pending,
          notes: note,
        ),
      );
    }
    notifyListeners();
  }

  void updateDisposalReminder(
    String reminderId, {
    required DateTime scheduledDate,
    String? notes,
  }) {
    final int index =
        _disposalReminders.indexWhere((DisposalReminder r) => r.id == reminderId);
    if (index == -1) return;
    _disposalReminders[index] = _disposalReminders[index].copyWith(
      scheduledDate: scheduledDate,
      status: _disposalReminders[index].isCompleted
          ? DisposalStatus.completed
          : DisposalStatus.scheduled,
      notes: notes,
    );
    notifyListeners();
  }

  void markMedicineDisposed(String id, {String? note}) {
    final int index = _medicines.indexWhere((Medicine m) => m.id == id);
    if (index == -1) return;
    final DateTime now = DateTime.now();
    final Medicine updated = _medicines[index].copyWith(
      quantity: 0,
      markedForDisposal: false,
      disposedAt: now,
    );
    _medicines[index] = updated;

    final int rIndex = _disposalReminders
        .indexWhere((DisposalReminder r) => r.medicineId == id);
    if (rIndex != -1) {
      _disposalReminders[rIndex] = _disposalReminders[rIndex].copyWith(
        status: DisposalStatus.completed,
        completedAt: now,
        notes: note ?? _disposalReminders[rIndex].notes,
      );
    } else {
      _disposalReminders.insert(
        0,
        DisposalReminder(
          id: 'dr_${updated.id}',
          medicineId: updated.id,
          medicineName:
              updated.strength != null && updated.strength!.isNotEmpty
                  ? '${updated.name} (${updated.strength})'
                  : updated.name,
          expiryDate: updated.expiryDate,
          scheduledDate: DateTime(now.year, now.month, now.day),
          disposalMethod: recommendedDisposalMethod(updated),
          status: DisposalStatus.completed,
          completedAt: now,
          notes: note,
        ),
      );
    }
    notifyListeners();
  }

  void reopenDisposalReminder(String reminderId) {
    final int index =
        _disposalReminders.indexWhere((DisposalReminder r) => r.id == reminderId);
    if (index == -1) return;
    final DisposalReminder reminder = _disposalReminders[index];
    _disposalReminders[index] = reminder.copyWith(
      status: DisposalStatus.pending,
      clearCompletedAt: true,
    );
    final int medIndex =
        _medicines.indexWhere((Medicine m) => m.id == reminder.medicineId);
    if (medIndex != -1) {
      _medicines[medIndex] = _medicines[medIndex].copyWith(
        markedForDisposal: true,
        clearDisposedAt: true,
      );
    }
    notifyListeners();
  }

  void deleteMedicine(String id) {
    _medicines.removeWhere((Medicine m) => m.id == id);
    _disposalReminders.removeWhere((DisposalReminder r) => r.medicineId == id);
    notifyListeners();
  }

  void toggleFirstAidItem(String id) {
    final int index = _firstAidItems.indexWhere((FirstAidItem i) => i.id == id);
    if (index == -1) return;
    final FirstAidItem item = _firstAidItems[index];
    final bool nextChecked = !item.isChecked;
    _firstAidItems[index] = item.copyWith(
      isChecked: nextChecked,
      lastCheckedAt: nextChecked ? DateTime.now() : item.lastCheckedAt,
    );
    notifyListeners();
  }

  void addFirstAidItem(FirstAidItem item) {
    _firstAidItems.add(item);
    notifyListeners();
  }

  void updateFirstAidItem(FirstAidItem updated) {
    final int index =
        _firstAidItems.indexWhere((FirstAidItem i) => i.id == updated.id);
    if (index == -1) return;
    _firstAidItems[index] = updated;
    notifyListeners();
  }

  void deleteFirstAidItem(String id) {
    _firstAidItems.removeWhere((FirstAidItem i) => i.id == id);
    notifyListeners();
  }

  void adjustFirstAidQuantity(String id, int delta) {
    final int index = _firstAidItems.indexWhere((FirstAidItem i) => i.id == id);
    if (index == -1) return;
    final FirstAidItem item = _firstAidItems[index];
    final int nextQuantity = (item.quantity + delta).clamp(0, 999);
    _firstAidItems[index] = item.copyWith(
      quantity: nextQuantity,
      lastCheckedAt: DateTime.now(),
    );
    notifyListeners();
  }

  void markAllFirstAidChecked() {
    final DateTime now = DateTime.now();
    for (int i = 0; i < _firstAidItems.length; i++) {
      _firstAidItems[i] = _firstAidItems[i].copyWith(
        isChecked: true,
        lastCheckedAt: now,
      );
    }
    notifyListeners();
  }

  void completeDisposalReminder(String reminderId, {String? note}) {
    final int index =
        _disposalReminders.indexWhere((DisposalReminder r) => r.id == reminderId);
    if (index == -1) return;
    final DisposalReminder reminder = _disposalReminders[index];
    final DateTime now = DateTime.now();
    _disposalReminders[index] = reminder.copyWith(
      status: DisposalStatus.completed,
      completedAt: now,
      notes: note ?? reminder.notes,
    );
    final int medIndex =
        _medicines.indexWhere((Medicine m) => m.id == reminder.medicineId);
    if (medIndex != -1 && _medicines[medIndex].disposedAt == null) {
      _medicines[medIndex] = _medicines[medIndex].copyWith(
        quantity: 0,
        markedForDisposal: false,
        disposedAt: now,
      );
    }
    notifyListeners();
  }

  void _syncExpiredDisposalReminders() {
    final DateTime now = DateTime.now();
    for (final Medicine med in activeMedicines) {
      if (!med.needsDisposal(now: now)) continue;
      final bool exists = _disposalReminders
          .any((DisposalReminder r) => r.medicineId == med.id);
      if (!exists) {
        _disposalReminders.add(
          DisposalReminder(
            id: 'dr_${med.id}',
            medicineId: med.id,
            medicineName: med.strength != null
                ? '${med.name} (${med.strength})'
                : med.name,
            expiryDate: med.expiryDate,
            scheduledDate: DateTime(now.year, now.month, now.day)
                .add(const Duration(days: 3)),
            disposalMethod: recommendedDisposalMethod(med),
          ),
        );
      }
    }
  }
}

/// InheritedNotifier scope giving every screen reactive access to [MedCabinetStore].
class MedCabinetScope extends InheritedNotifier<MedCabinetStore> {
  const MedCabinetScope({
    super.key,
    required MedCabinetStore store,
    required super.child,
  }) : super(notifier: store);

  static MedCabinetStore of(BuildContext context) {
    final MedCabinetScope? scope =
        context.dependOnInheritedWidgetOfExactType<MedCabinetScope>();
    assert(scope != null, 'No MedCabinetScope found in widget tree.');
    return scope!.notifier!;
  }
}
