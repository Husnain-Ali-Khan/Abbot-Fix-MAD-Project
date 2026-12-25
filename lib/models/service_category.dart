/// Firestore collection: `services`
/// Managed by Admin. Adding a document here makes the category appear
/// in every user's app without an app update.
class ServiceCategory {
  const ServiceCategory({
    required this.id,
    required this.name,
    this.description = '',
    this.iconName = 'build',
    this.isActive = true,
  });

  final String id; // e.g. "barber", "plumber"
  final String name; // e.g. "Barber"
  final String description;

  /// Material icon name chosen by Admin, mapped to an IconData in the UI.
  final String iconName;
  final bool isActive;

  Map<String, dynamic> toMap() => {
    'name': name,
    'description': description,
    'iconName': iconName,
    'isActive': isActive,
  };

  factory ServiceCategory.fromMap(String id, Map<String, dynamic> map) =>
      ServiceCategory(
        id: id,
        name: map['name'] as String? ?? id,
        description: map['description'] as String? ?? '',
        iconName: map['iconName'] as String? ?? 'build',
        isActive: map['isActive'] as bool? ?? true,
      );

  ServiceCategory copyWith({String? name, bool? isActive}) => ServiceCategory(
    id: id,
    name: name ?? this.name,
    description: description,
    iconName: iconName,
    isActive: isActive ?? this.isActive,
  );
}
