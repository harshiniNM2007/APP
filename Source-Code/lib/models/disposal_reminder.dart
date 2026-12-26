import 'enums.dart';

/// Tracks disposal reminders for expired medicines or items marked "Needs disposal".
class DisposalReminder {
  const DisposalReminder({
    required this.id,
    required this.medicineId,
    required this.medicineName,
    required this.expiryDate,
    required this.scheduledDate,
    required this.disposalMethod,
    this.status = DisposalStatus.pending,
    this.completedAt,
    this.notes,
  });

  final String id;
  final String medicineId;
  final String medicineName;
  final DateTime expiryDate;
  final DateTime scheduledDate;
  final String disposalMethod;
  final DisposalStatus status;
  final DateTime? completedAt;
  final String? notes;

  bool get isCompleted => status == DisposalStatus.completed;

  String get statusLabel => isCompleted ? 'Disposed' : 'Needs disposal';

  DisposalReminder copyWith({
    String? id,
    String? medicineId,
    String? medicineName,
    DateTime? expiryDate,
    DateTime? scheduledDate,
    String? disposalMethod,
    DisposalStatus? status,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    String? notes,
  }) {
    return DisposalReminder(
      id: id ?? this.id,
      medicineId: medicineId ?? this.medicineId,
      medicineName: medicineName ?? this.medicineName,
      expiryDate: expiryDate ?? this.expiryDate,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      disposalMethod: disposalMethod ?? this.disposalMethod,
      status: status ?? this.status,
      completedAt:
          clearCompletedAt ? null : (completedAt ?? this.completedAt),
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'medicineId': medicineId,
        'medicineName': medicineName,
        'expiryDate': expiryDate.toIso8601String(),
        'scheduledDate': scheduledDate.toIso8601String(),
        'disposalMethod': disposalMethod,
        'status': status.name,
        'completedAt': completedAt?.toIso8601String(),
        'notes': notes,
      };

  factory DisposalReminder.fromJson(Map<String, dynamic> json) =>
      DisposalReminder(
        id: json['id'] as String,
        medicineId: json['medicineId'] as String,
        medicineName: json['medicineName'] as String,
        expiryDate: DateTime.parse(json['expiryDate'] as String),
        scheduledDate: DateTime.parse(json['scheduledDate'] as String),
        disposalMethod: json['disposalMethod'] as String,
        status: DisposalStatus.values.byName(json['status'] as String),
        completedAt: json['completedAt'] != null
            ? DateTime.parse(json['completedAt'] as String)
            : null,
        notes: json['notes'] as String?,
      );
}
