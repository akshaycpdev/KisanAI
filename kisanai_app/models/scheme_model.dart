/// Mirrors an entry in backend/data/schemes.json, as returned by
/// GET /schemes and GET /schemes?search=...
class SchemeModel {
  final int? id;
  final String name;
  final String category;
  final List<String> crop;
  final List<String> state;
  final String description;
  final String eligibility;
  final String benefits;
  final String website;

  /// Only present on the /schemes/recommend endpoint, which returns a
  /// slightly different (trimmed) shape than /schemes.
  final String? reason;

  SchemeModel({
    this.id,
    required this.name,
    required this.category,
    required this.crop,
    required this.state,
    required this.description,
    required this.eligibility,
    required this.benefits,
    required this.website,
    this.reason,
  });

  factory SchemeModel.fromJson(Map<String, dynamic> json) {
    List<String> toList(dynamic v) {
      if (v == null) return const [];
      if (v is List) return v.map((e) => e.toString()).toList();
      return [v.toString()];
    }

    return SchemeModel(
      id: json['id'] as int?,
      name: json['name']?.toString() ?? '',
      category: json['category']?.toString() ?? 'General',
      crop: toList(json['crop']),
      state: toList(json['state']),
      description: json['description']?.toString() ?? '',
      eligibility: json['eligibility']?.toString() ?? '',
      benefits: json['benefits']?.toString() ?? '',
      website: json['website']?.toString() ?? '',
      reason: json['reason'] as String?,
    );
  }
}
