/// Represents a member of the household using the shared medicine cabinet.
class FamilyMember {
  const FamilyMember({
    required this.id,
    required this.name,
    required this.role,
    this.allergies = const <String>[],
    this.notes,
  });

  final String id;
  final String name;
  final String role;
  final List<String> allergies;
  final String? notes;

  FamilyMember copyWith({
    String? id,
    String? name,
    String? role,
    List<String>? allergies,
    String? notes,
  }) {
    return FamilyMember(
      id: id ?? this.id,
      name: name ?? this.name,
      role: role ?? this.role,
      allergies: allergies ?? this.allergies,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'role': role,
        'allergies': allergies,
        'notes': notes,
      };

  factory FamilyMember.fromJson(Map<String, dynamic> json) => FamilyMember(
        id: json['id'] as String,
        name: json['name'] as String,
        role: json['role'] as String,
        allergies: (json['allergies'] as List<dynamic>? ?? const <dynamic>[])
            .cast<String>(),
        notes: json['notes'] as String?,
      );
}
