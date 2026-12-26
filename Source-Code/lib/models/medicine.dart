import '../core/utils/date_utils.dart';
import 'enums.dart';

/// Core medicine inventory record with derived expiry and stock helpers.
class Medicine {
  const Medicine({
    required this.id,
    required this.name,
    required this.category,
    required this.form,
    required this.quantity,
    required this.unit,
    required this.minStockThreshold,
    required this.expiryDate,
    this.useDefaultThreshold = false,
    this.genericName,
    this.strength,
    this.openedDate,
    this.storageLocation = 'Main Cabinet',
    this.assignedMemberId,
    this.barcode,
    this.batchNumber,
    this.notes,
    this.isPrescription = false,
    this.markedForDisposal = false,
    this.disposedAt,
  });

  final String id;
  final String name;
  final String? genericName;
  final MedicineCategory category;
  final MedicineForm form;
  final String? strength;
  final int quantity;
  final String unit;
  final int minStockThreshold;
  final bool useDefaultThreshold;
  final DateTime expiryDate;
  final DateTime? openedDate;
  final String storageLocation;
  final String? assignedMemberId;
  final String? barcode;
  final String? batchNumber;
  final String? notes;
  final bool isPrescription;
  final bool markedForDisposal;
  final DateTime? disposedAt;

  bool needsDisposal({DateTime? now}) =>
      disposedAt == null && (markedForDisposal || isExpired(now: now));

  /// Number of calendar days until expiry (negative if already expired).
  int daysUntilExpiry({DateTime? now}) =>
      AppDateUtils.daysUntil(expiryDate, reference: now);

  bool isExpired({DateTime? now}) =>
      disposedAt == null && daysUntilExpiry(now: now) < 0;

  bool isExpiringSoon({int thresholdDays = 30, DateTime? now}) {
    if (disposedAt != null) return false;
    final int days = daysUntilExpiry(now: now);
    return days >= 0 && days <= thresholdDays;
  }

  int effectiveThreshold(int defaultThreshold) =>
      useDefaultThreshold ? defaultThreshold : minStockThreshold;

  bool get isOutOfStock => disposedAt == null && quantity <= 0;

  bool get isLowStock =>
      disposedAt == null && quantity > 0 && quantity <= minStockThreshold;

  bool isLowStockWithDefault(int defaultThreshold) =>
      disposedAt == null &&
      quantity > 0 &&
      quantity <= effectiveThreshold(defaultThreshold);

  /// Highest-priority status for badges and filtering.
  MedicineStatus status({
    int expiringSoonDays = 30,
    int? defaultLowStockThreshold,
    DateTime? now,
  }) {
    if (disposedAt != null) return MedicineStatus.disposed;
    if (isExpired(now: now)) return MedicineStatus.expired;
    if (isOutOfStock) return MedicineStatus.outOfStock;
    if (isExpiringSoon(thresholdDays: expiringSoonDays, now: now)) {
      return MedicineStatus.expiringSoon;
    }
    final bool low = defaultLowStockThreshold != null
        ? isLowStockWithDefault(defaultLowStockThreshold)
        : isLowStock;
    if (low) return MedicineStatus.lowStock;
    return MedicineStatus.healthy;
  }

  Medicine copyWith({
    String? id,
    String? name,
    String? genericName,
    MedicineCategory? category,
    MedicineForm? form,
    String? strength,
    int? quantity,
    String? unit,
    int? minStockThreshold,
    bool? useDefaultThreshold,
    DateTime? expiryDate,
    DateTime? openedDate,
    String? storageLocation,
    String? assignedMemberId,
    String? barcode,
    String? batchNumber,
    String? notes,
    bool? isPrescription,
    bool? markedForDisposal,
    DateTime? disposedAt,
    bool clearDisposedAt = false,
  }) {
    return Medicine(
      id: id ?? this.id,
      name: name ?? this.name,
      genericName: genericName ?? this.genericName,
      category: category ?? this.category,
      form: form ?? this.form,
      strength: strength ?? this.strength,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      minStockThreshold: minStockThreshold ?? this.minStockThreshold,
      useDefaultThreshold: useDefaultThreshold ?? this.useDefaultThreshold,
      expiryDate: expiryDate ?? this.expiryDate,
      openedDate: openedDate ?? this.openedDate,
      storageLocation: storageLocation ?? this.storageLocation,
      assignedMemberId: assignedMemberId ?? this.assignedMemberId,
      barcode: barcode ?? this.barcode,
      batchNumber: batchNumber ?? this.batchNumber,
      notes: notes ?? this.notes,
      isPrescription: isPrescription ?? this.isPrescription,
      markedForDisposal: markedForDisposal ?? this.markedForDisposal,
      disposedAt: clearDisposedAt ? null : (disposedAt ?? this.disposedAt),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'genericName': genericName,
        'category': category.name,
        'form': form.name,
        'strength': strength,
        'quantity': quantity,
        'unit': unit,
        'minStockThreshold': minStockThreshold,
        'useDefaultThreshold': useDefaultThreshold,
        'expiryDate': expiryDate.toIso8601String(),
        'openedDate': openedDate?.toIso8601String(),
        'storageLocation': storageLocation,
        'assignedMemberId': assignedMemberId,
        'barcode': barcode,
        'batchNumber': batchNumber,
        'notes': notes,
        'isPrescription': isPrescription,
        'markedForDisposal': markedForDisposal,
        'disposedAt': disposedAt?.toIso8601String(),
      };

  factory Medicine.fromJson(Map<String, dynamic> json) => Medicine(
        id: json['id'] as String,
        name: json['name'] as String,
        genericName: json['genericName'] as String?,
        category: MedicineCategory.values.byName(json['category'] as String),
        form: MedicineForm.values.byName(json['form'] as String),
        strength: json['strength'] as String?,
        quantity: json['quantity'] as int,
        unit: json['unit'] as String,
        minStockThreshold: json['minStockThreshold'] as int,
        useDefaultThreshold: json['useDefaultThreshold'] as bool? ?? false,
        expiryDate: DateTime.parse(json['expiryDate'] as String),
        openedDate: json['openedDate'] != null
            ? DateTime.parse(json['openedDate'] as String)
            : null,
        storageLocation: json['storageLocation'] as String? ?? 'Main Cabinet',
        assignedMemberId: json['assignedMemberId'] as String?,
        barcode: json['barcode'] as String?,
        batchNumber: json['batchNumber'] as String?,
        notes: json['notes'] as String?,
        isPrescription: json['isPrescription'] as bool? ?? false,
        markedForDisposal: json['markedForDisposal'] as bool? ?? false,
        disposedAt: json['disposedAt'] != null
            ? DateTime.parse(json['disposedAt'] as String)
            : null,
      );
}
