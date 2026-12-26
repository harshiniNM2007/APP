import 'enums.dart';

/// Actionable, deduplicated alert surfaced on Home and Alerts screens.
class AppAlert {
  const AppAlert({
    required this.id,
    required this.type,
    required this.severity,
    required this.title,
    required this.message,
    required this.createdAt,
    this.reason = 'Alert',
    this.medicineName,
    this.relevantDate,
    this.actionLabel = 'View',
    this.medicineId,
    this.isRead = false,
  });

  final String id;
  final AlertType type;
  final AlertSeverity severity;
  final String title;
  final String message;
  final DateTime createdAt;
  final String reason;
  final String? medicineName;
  final DateTime? relevantDate;
  final String actionLabel;
  final String? medicineId;
  final bool isRead;

  AppAlert copyWith({bool? isRead}) => AppAlert(
        id: id,
        type: type,
        severity: severity,
        title: title,
        message: message,
        createdAt: createdAt,
        reason: reason,
        medicineName: medicineName,
        relevantDate: relevantDate,
        actionLabel: actionLabel,
        medicineId: medicineId,
        isRead: isRead ?? this.isRead,
      );
}
