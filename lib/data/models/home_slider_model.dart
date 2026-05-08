/// One item from getHomeSliders API: id, title, intro, release, year, runtime, genres, dynamicbg, is_membership, permalink.
class HomeSliderModel {
  const HomeSliderModel({
    this.id,
    required this.title,
    required this.dynamicbg,
    this.permalink,
    this.intro,
    this.release,
    this.year,
    this.genres,
    this.runtime,
    this.isMembership,
  });

  final int? id;
  final String title;
  final String dynamicbg;
  final String? permalink;
  final String? intro;
  final String? release;
  final String? year;
  final String? genres;
  final String? runtime;
  final bool? isMembership;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'dynamicbg': dynamicbg,
        'permalink': permalink,
        'intro': intro,
        'release': release,
        'year': year,
        'genres': genres,
        'runtime': runtime,
        'is_membership': isMembership,
      };

  factory HomeSliderModel.fromJson(Map<String, dynamic> json) {
    return HomeSliderModel(
      id: _intFromJson(json['id']),
      title: _stringFromJson(json['title']) ?? '',
      dynamicbg: _stringFromJson(json['dynamicbg']) ?? '',
      permalink: _stringFromJson(json['permalink']),
      intro: _stringFromJson(json['intro']),
      release: _stringFromJson(json['release']),
      year: _stringFromJson(json['year']),
      genres: _genresFromJson(json['genres']),
      runtime: _runtimeFromJson(json['runtime']),
      isMembership: _boolFromJson(json['is_membership']),
    );
  }

  static String? _stringFromJson(dynamic value) {
    if (value == null) return null;
    if (value is String) return value.isEmpty ? null : value;
    return value.toString();
  }

  static int? _intFromJson(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is String) return int.tryParse(value);
    return null;
  }

  static bool? _boolFromJson(dynamic value) {
    if (value == null) return null;
    if (value is bool) return value;
    if (value is int) return value == 1;
    if (value is String) return value.toLowerCase() == 'true' || value == '1';
    return null;
  }

  /// runtime from API: { "hours": 1, "minutes": 34 } -> "1h 34m"
  static String? _runtimeFromJson(dynamic value) {
    if (value == null) return null;
    if (value is String) return value.isEmpty ? null : value;
    if (value is Map) {
      final hours = _intFromJson(value['hours']) ?? 0;
      final minutes = _intFromJson(value['minutes']) ?? 0;
      if (hours == 0 && minutes == 0) return null;
      if (hours == 0) return '${minutes}m';
      if (minutes == 0) return '${hours}h';
      return '${hours}h ${minutes}m';
    }
    return value.toString();
  }

  /// genres from API: string or array of strings -> single string (comma-separated if array)
  static String? _genresFromJson(dynamic value) {
    if (value == null) return null;
    if (value is String) return value.isEmpty ? null : value;
    if (value is List) {
      final parts = value
          .map((e) => _stringFromJson(e))
          .whereType<String>()
          .where((s) => s.isNotEmpty)
          .toList();
      return parts.isEmpty ? null : parts.join(', ');
    }
    return value.toString();
  }
}
