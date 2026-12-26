import 'dart:convert';

import '../../models/disposal_reminder.dart';
import '../../models/family_member.dart';
import '../../models/first_aid_item.dart';
import '../../models/medicine.dart';

/// Parsed, validated MedCabinet backup payload.
class BackupPayload {
  const BackupPayload({
    required this.householdName,
    required this.medicines,
    required this.firstAidItems,
    required this.disposalReminders,
    required this.familyMembers,
    this.expiryWarningDays,
    this.defaultLowStockThreshold,
    this.languageCode,
    this.reminderHour,
    this.reminderMinute,
  });

  final String householdName;
  final List<Medicine> medicines;
  final List<FirstAidItem> firstAidItems;
  final List<DisposalReminder> disposalReminders;
  final List<FamilyMember> familyMembers;
  final int? expiryWarningDays;
  final int? defaultLowStockThreshold;
  final String? languageCode;
  final int? reminderHour;
  final int? reminderMinute;
}

/// Pure-Dart JSON backup export and import validator.
abstract final class BackupExportService {
  static const int schemaVersion = 1;

  static String exportJson({
    required String householdName,
    required int expiryWarningDays,
    required int defaultLowStockThreshold,
    required String languageCode,
    required int reminderHour,
    required int reminderMinute,
    required List<Medicine> medicines,
    required List<FirstAidItem> firstAidItems,
    required List<DisposalReminder> disposalReminders,
    required List<FamilyMember> familyMembers,
  }) {
    final Map<String, dynamic> payload = <String, dynamic>{
      'app': 'MedCabinet',
      'schemaVersion': schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'householdName': householdName,
      'settings': <String, dynamic>{
        'expiryWarningDays': expiryWarningDays,
        'defaultLowStockThreshold': defaultLowStockThreshold,
        'languageCode': languageCode,
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
      },
      'familyMembers':
          familyMembers.map((FamilyMember m) => m.toJson()).toList(),
      'medicines': medicines.map((Medicine m) => m.toJson()).toList(),
      'firstAidItems':
          firstAidItems.map((FirstAidItem i) => i.toJson()).toList(),
      'disposalReminders':
          disposalReminders.map((DisposalReminder r) => r.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Validates and parses a JSON backup string. Throws [FormatException] on invalid input.
  static BackupPayload importJson(String rawJson) {
    final dynamic decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup file must be a JSON object.');
    }
    if (decoded['app'] != 'MedCabinet') {
      throw const FormatException('Not a valid MedCabinet backup JSON.');
    }

    final Map<String, dynamic> settings =
        (decoded['settings'] as Map<String, dynamic>?) ?? <String, dynamic>{};

    List<T> parseList<T>(
      String key,
      T Function(Map<String, dynamic> item) fromJson,
    ) {
      final dynamic raw = decoded[key];
      if (raw == null) return <T>[];
      if (raw is! List<dynamic>) {
        throw FormatException('Invalid "$key" list in backup.');
      }
      return raw
          .map((dynamic entry) => fromJson(entry as Map<String, dynamic>))
          .toList();
    }

    return BackupPayload(
      householdName: (decoded['householdName'] as String?)?.trim().isNotEmpty == true
          ? (decoded['householdName'] as String).trim()
          : 'My Household',
      medicines: parseList('medicines', Medicine.fromJson),
      firstAidItems: parseList('firstAidItems', FirstAidItem.fromJson),
      disposalReminders:
          parseList('disposalReminders', DisposalReminder.fromJson),
      familyMembers: parseList('familyMembers', FamilyMember.fromJson),
      expiryWarningDays: settings['expiryWarningDays'] as int?,
      defaultLowStockThreshold: settings['defaultLowStockThreshold'] as int?,
      languageCode: settings['languageCode'] as String?,
      reminderHour: settings['reminderHour'] as int?,
      reminderMinute: settings['reminderMinute'] as int?,
    );
  }
}
