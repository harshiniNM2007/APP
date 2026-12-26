import '../core/utils/date_utils.dart';
import 'enums.dart';

/// Inventory checklist item inside the household first-aid kit.
/// Tracks stock status and check dates only — no treatment instructions.
class FirstAidItem {
  const FirstAidItem({
    required this.id,
    required this.name,
    required this.category,
    required this.quantity,
    required this.targetQuantity,
    this.unit = 'pcs',
    this.expiryDate,
    this.lastCheckedAt,
    this.isChecked = false,
    this.notes,
  });

  final String id;
  final String name;
  final FirstAidCategory category;
  final int quantity;
  final int targetQuantity;
  final String unit;
  final DateTime? expiryDate;
  final DateTime? lastCheckedAt;
  final bool isChecked;
  final String? notes;

  bool isExpired({DateTime? now}) =>
      expiryDate != null &&
      AppDateUtils.daysUntil(expiryDate!, reference: now) < 0;

  bool get isMissing => quantity <= 0;

  bool get isUnderstocked => quantity > 0 && quantity < targetQuantity;

  /// True when the supply needs to be bought or replaced.
  bool isNeeded({DateTime? now}) =>
      isMissing || isUnderstocked || isExpired(now: now);

  /// True when quantity meets target and item is not expired.
  bool isInStock({DateTime? now}) => !isNeeded(now: now);

  bool isReady({DateTime? now}) => isChecked && isInStock(now: now);

  FirstAidItem copyWith({
    String? id,
    String? name,
    FirstAidCategory? category,
    int? quantity,
    int? targetQuantity,
    String? unit,
    DateTime? expiryDate,
    bool clearExpiryDate = false,
    DateTime? lastCheckedAt,
    bool? isChecked,
    String? notes,
  }) {
    return FirstAidItem(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      quantity: quantity ?? this.quantity,
      targetQuantity: targetQuantity ?? this.targetQuantity,
      unit: unit ?? this.unit,
      expiryDate: clearExpiryDate ? null : (expiryDate ?? this.expiryDate),
      lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
      isChecked: isChecked ?? this.isChecked,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'category': category.name,
        'quantity': quantity,
        'targetQuantity': targetQuantity,
        'unit': unit,
        'expiryDate': expiryDate?.toIso8601String(),
        'lastCheckedAt': lastCheckedAt?.toIso8601String(),
        'isChecked': isChecked,
        'notes': notes,
      };

  factory FirstAidItem.fromJson(Map<String, dynamic> json) => FirstAidItem(
        id: json['id'] as String,
        name: json['name'] as String,
        category: FirstAidCategory.values.byName(json['category'] as String),
        quantity: json['quantity'] as int,
        targetQuantity: json['targetQuantity'] as int,
        unit: json['unit'] as String? ?? 'pcs',
        expiryDate: json['expiryDate'] != null
            ? DateTime.parse(json['expiryDate'] as String)
            : null,
        lastCheckedAt: json['lastCheckedAt'] != null
            ? DateTime.parse(json['lastCheckedAt'] as String)
            : null,
        isChecked: json['isChecked'] as bool? ?? false,
        notes: json['notes'] as String?,
      );
}
