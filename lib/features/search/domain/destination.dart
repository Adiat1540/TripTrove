class Destination {
  const Destination({
    required this.id,
    required this.name,
    required this.country,
    required this.description,
    required this.imageUrl,
    required this.popularity,
    required this.tags,
    this.categoryId,
    this.subcategoryId,
    this.geoLat,
    this.geoLng,
    this.ratingAvg,
    this.ratingCount,
  });

  final String id;
  final String name;
  final String country;
  final String description;
  final String imageUrl;
  final int popularity;
  final List<String> tags;
  final String? categoryId;
  final String? subcategoryId;
  final double? geoLat;
  final double? geoLng;
  final double? ratingAvg;
  final int? ratingCount;

  factory Destination.fromMap(String id, Map<String, dynamic> map) {
    final geo = map['geo'];
    double? lat;
    double? lng;
    if (geo is Map) {
      final latRaw = geo['lat'];
      final lngRaw = geo['lng'];
      if (latRaw is num) lat = latRaw.toDouble();
      if (lngRaw is num) lng = lngRaw.toDouble();
    }

    String extractImageUrl(Map<String, dynamic> m) {
      final candidates = <String?>[
        m['imageUrl'] as String?,
        m['image_url'] as String?,
        m['image'] as String?,
        m['photoUrl'] as String?,
        m['photo_url'] as String?,
      ];
      String url = '';
      for (final c in candidates) {
        final v = c?.trim() ?? '';
        if (v.isNotEmpty) {
          url = v;
          break;
        }
      }
      if (url.startsWith('http://')) {
        url = url.replaceFirst('http://', 'https://');
      }
      return url;
    }

    return Destination(
      id: id,
      name: (map['name'] as String?)?.trim() ?? '',
      country: (map['country'] as String?)?.trim() ?? '',
      description: (map['description'] as String?)?.trim() ?? '',
      imageUrl: extractImageUrl(map),
      popularity: (map['popularity'] as num?)?.toInt() ?? 0,
      tags: ((map['tags'] as List?) ?? const <dynamic>[])
          .whereType<String>()
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList(growable: false),
      categoryId: (map['categoryId'] as String?)?.trim(),
      subcategoryId: (map['subcategoryId'] as String?)?.trim(),
      geoLat: lat,
      geoLng: lng,
      ratingAvg: (map['ratingAvg'] as num?)?.toDouble(),
      ratingCount: (map['ratingCount'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'country': country,
      'description': description,
      'imageUrl': imageUrl,
      'popularity': popularity,
      'tags': tags,
      if (categoryId != null) 'categoryId': categoryId,
      if (subcategoryId != null) 'subcategoryId': subcategoryId,
      if (geoLat != null && geoLng != null)
        'geo': {'lat': geoLat, 'lng': geoLng},
      if (ratingAvg != null) 'ratingAvg': ratingAvg,
      if (ratingCount != null) 'ratingCount': ratingCount,
    };
  }
}
