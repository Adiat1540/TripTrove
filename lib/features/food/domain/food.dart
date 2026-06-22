class Food {
  const Food({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.originCountry,
    required this.tags,
  });

  final String id;
  final String name;
  final String description;
  final String imageUrl;
  final String originCountry;
  final List<String> tags;

  factory Food.fromMap(String id, Map<String, dynamic> map) {
    return Food(
      id: id,
      name: (map['name'] as String?)?.trim() ?? '',
      description: (map['description'] as String?)?.trim() ?? '',
      imageUrl: (map['imageUrl'] as String?)?.trim() ?? '',
      originCountry: (map['originCountry'] as String?)?.trim() ?? '',
      tags: ((map['tags'] as List?) ?? const <dynamic>[])
          .whereType<String>()
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'imageUrl': imageUrl,
      'originCountry': originCountry,
      'tags': tags,
      'nameLower': name.trim().toLowerCase(),
    };
  }
}
