class PlantSummary {
  final String slug;
  final String commonName;
  final String scientificName;
  final String category;
  final String season;
  final List<String> aliases;
  final bool isFallback;

  const PlantSummary({
    required this.slug,
    required this.commonName,
    required this.scientificName,
    required this.category,
    required this.season,
    required this.aliases,
    this.isFallback = false,
  });

  factory PlantSummary.fromJson(Map<String, dynamic> json) {
    return PlantSummary(
      slug: json['slug']?.toString() ?? '',
      commonName: json['commonName']?.toString() ?? 'Tanaman tanpa nama',
      scientificName: json['scientificName']?.toString() ?? '-',
      category: json['category']?.toString() ?? 'unknown',
      season: json['season']?.toString() ?? 'unknown',
      aliases: _stringList(json['aliases']),
    );
  }

  static List<String> _stringList(dynamic value) {
    if (value is! List) return const [];
    return value.map((item) => item.toString()).toList();
  }
}

class PlantDetails {
  final String slug;
  final String commonName;
  final String scientificName;
  final String category;
  final String season;
  final String growingContext;
  final int? daysToHarvestMin;
  final int? daysToHarvestMax;
  final double? minSoilTempF;
  final String notes;
  final List<String> aliases;
  final List<PlantRelationship> companions;
  final List<PlantRelationship> antagonists;
  final String sourceLabel;
  final bool isFallback;

  const PlantDetails({
    required this.slug,
    required this.commonName,
    required this.scientificName,
    required this.category,
    required this.season,
    required this.growingContext,
    required this.daysToHarvestMin,
    required this.daysToHarvestMax,
    required this.minSoilTempF,
    required this.notes,
    required this.aliases,
    required this.companions,
    required this.antagonists,
    required this.sourceLabel,
    this.isFallback = false,
  });

  factory PlantDetails.fromCropGraph(Map<String, dynamic> json) {
    final crop = Map<String, dynamic>.from(
      json['crop'] as Map? ?? <String, dynamic>{},
    );
    final harvest = crop['daysToHarvest'];
    final companions = json['companions'];
    final antagonists = json['antagonists'];

    return PlantDetails(
      slug: crop['slug']?.toString() ?? '',
      commonName: crop['commonName']?.toString() ?? 'Tanaman tanpa nama',
      scientificName: crop['scientificName']?.toString() ?? '-',
      category: crop['category']?.toString() ?? 'unknown',
      season: crop['season']?.toString() ?? 'unknown',
      growingContext: crop['growingContext']?.toString() ?? 'unknown',
      daysToHarvestMin: harvest is Map
          ? (harvest['min'] as num?)?.toInt()
          : null,
      daysToHarvestMax: harvest is Map
          ? (harvest['max'] as num?)?.toInt()
          : null,
      minSoilTempF: (crop['minSoilTempF'] as num?)?.toDouble(),
      notes: crop['notes']?.toString() ?? '',
      aliases: _stringList(crop['aliases']),
      companions: _relationships(companions),
      antagonists: _relationships(antagonists),
      sourceLabel: 'CropGraph API',
    );
  }

  double? get minSoilTempC =>
      minSoilTempF == null ? null : (minSoilTempF! - 32) * 5 / 9;

  String get harvestLabel {
    if (daysToHarvestMin == null && daysToHarvestMax == null) {
      return 'Tidak tersedia';
    }

    if (daysToHarvestMin == daysToHarvestMax || daysToHarvestMax == null) {
      return '${daysToHarvestMin ?? daysToHarvestMax} hari';
    }

    return '${daysToHarvestMin ?? '?'}–${daysToHarvestMax ?? '?'} hari';
  }

  static List<String> _stringList(dynamic value) {
    if (value is! List) return const [];
    return value.map((item) => item.toString()).toList();
  }

  static List<PlantRelationship> _relationships(dynamic value) {
    if (value is! List) return const [];

    return value
        .whereType<Map>()
        .map(
          (item) => PlantRelationship.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }
}

class PlantRelationship {
  final String companion;
  final String mechanism;
  final String strength;

  const PlantRelationship({
    required this.companion,
    required this.mechanism,
    required this.strength,
  });

  factory PlantRelationship.fromJson(Map<String, dynamic> json) {
    return PlantRelationship(
      companion: json['companion']?.toString() ?? '-',
      mechanism: json['mechanism']?.toString() ?? '-',
      strength: json['strength']?.toString() ?? '-',
    );
  }
}
