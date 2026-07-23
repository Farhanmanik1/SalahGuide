class CustomTasbih {
  final String id;
  final String name;
  final int target;
  final int count;

  CustomTasbih({
    required this.id,
    required this.name,
    required this.target,
    required this.count,
  });

  CustomTasbih copyWith({
    String? id,
    String? name,
    int? target,
    int? count,
  }) {
    return CustomTasbih(
      id: id ?? this.id,
      name: name ?? this.name,
      target: target ?? this.target,
      count: count ?? this.count,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'target': target,
      'count': count,
    };
  }

  factory CustomTasbih.fromJson(Map<String, dynamic> map) {
    return CustomTasbih(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      target: map['target'] ?? 33,
      count: map['count'] ?? 0,
    );
  }
}
