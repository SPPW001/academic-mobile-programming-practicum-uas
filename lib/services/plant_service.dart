import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/plant_model.dart';

class PlantService {
  static const String _host = 'api.cropgraph.com';

  // Reuse details during the same session to avoid excessive API requests.
  static final Map<String, (DateTime, PlantDetails)> _detailCache = {};

  List<PlantDetails> localRecommendationCandidates() => _fallbackPlants
      .where((plant) => plant.slug != 'local-chili')
      .map((plant) => _fallbackDetails(plant.slug)!)
      .toList();

  Future<List<PlantDetails>> recommendationCandidates() async {
    final results = <PlantDetails>[];
    // Request in small batches to respect the API's rate limit.
    final candidates = _fallbackPlants
        .where((p) => p.slug != 'local-chili')
        .toList();
    for (var i = 0; i < candidates.length; i += 4) {
      final batch = candidates.skip(i).take(4);
      final details = await Future.wait(
        batch.map((plant) async {
          try {
            return await fetchPlantDetails(plant.slug);
          } catch (_) {
            return _fallbackDetails(plant.slug);
          }
        }),
      );
      results.addAll(details.whereType<PlantDetails>());
    }
    return results;
  }

  Future<List<PlantSummary>> searchPlants(String keyword) async {
    final original = keyword.trim();
    final normalized = _normalizeKeyword(original);

    try {
      final uri = Uri.https(_host, '/api/search', {
        'q': normalized,
        'limit': '20',
      });

      final response = await http.get(uri).timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) {
        throw Exception(
          'CropGraph mengembalikan status ${response.statusCode}.',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Format respons CropGraph tidak sesuai.');
      }

      final results = decoded['results'];
      if (results is! List) {
        return _searchFallback(original);
      }

      final plants = results
          .whereType<Map>()
          .map((item) => PlantSummary.fromJson(Map<String, dynamic>.from(item)))
          .where((plant) => plant.slug.isNotEmpty)
          .toList();

      if (plants.isNotEmpty) return plants;
      return _searchFallback(original);
    } catch (_) {
      return _searchFallback(original);
    }
  }

  Future<PlantDetails> fetchPlantDetails(String slug) async {
    if (slug == 'local-chili') return _fallbackDetails(slug)!;
    final cached = _detailCache[slug];
    if (cached != null &&
        DateTime.now().difference(cached.$1) < const Duration(minutes: 10)) {
      return cached.$2;
    }
    try {
      final uri = Uri.https(_host, '/api/crop/$slug');

      final response = await http.get(uri).timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) {
        throw Exception(
          'CropGraph mengembalikan status ${response.statusCode}.',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Format detail CropGraph tidak sesuai.');
      }

      final details = PlantDetails.fromCropGraph(decoded);
      if (details.slug != slug) {
        throw const FormatException('Identitas tanaman dari API tidak cocok.');
      }
      _detailCache[slug] = (DateTime.now(), details);
      return details;
    } catch (_) {
      final fallback = _fallbackDetails(slug);
      if (fallback != null) return fallback;

      throw Exception(
        'Detail tanaman tidak dapat dimuat dari CropGraph dan '
        'belum tersedia pada data cadangan lokal.',
      );
    }
  }

  String _normalizeKeyword(String keyword) {
    final value = keyword.trim().toLowerCase();

    const translations = <String, String>{
      'cabai': 'pepper',
      'cabe': 'pepper',
      'tomat': 'tomato',
      'jagung': 'sweet corn',
      'kentang': 'potato',
      'padi': 'rice',
      'beras': 'rice',
      'bawang': 'onion',
      'wortel': 'carrot',
      'stroberi': 'strawberry',
      'kopi': 'coffee',
      'kedelai': 'soybean',
      'kacang': 'bean',
    };

    return translations[value] ?? keyword.trim();
  }

  List<PlantSummary> _searchFallback(String keyword) {
    final query = keyword.trim().toLowerCase();
    final normalized = _normalizeKeyword(keyword).toLowerCase();

    return _fallbackPlants.where((plant) {
      final haystack = <String>[
        plant.slug,
        plant.commonName,
        plant.scientificName,
        plant.category,
        plant.season,
        ...plant.aliases,
      ].join(' ').toLowerCase();

      return haystack.contains(query) || haystack.contains(normalized);
    }).toList();
  }

  PlantDetails? _fallbackDetails(String slug) {
    PlantSummary? summary;

    for (final plant in _fallbackPlants) {
      if (plant.slug == slug) {
        summary = plant;
        break;
      }
    }

    if (summary == null) return null;

    return PlantDetails(
      slug: summary.slug,
      commonName: summary.commonName,
      scientificName: summary.scientificName,
      category: summary.category,
      season: summary.season,
      growingContext: 'outdoor',
      daysToHarvestMin: null,
      daysToHarvestMax: null,
      minSoilTempF: null,
      notes:
          'Data cadangan lokal TaniAir digunakan karena CropGraph sedang '
          'tidak dapat diakses. Informasi detail dibatasi agar tidak '
          'menggantikan data API dengan perkiraan yang tidak terverifikasi.',
      aliases: summary.aliases,
      companions: const [],
      antagonists: const [],
      sourceLabel: 'Data cadangan lokal',
      isFallback: true,
    );
  }

  static const List<PlantSummary> _fallbackPlants = [
    PlantSummary(
      slug: 'local-chili',
      commonName: 'Cabai',
      scientificName: 'Capsicum spp.',
      category: 'vegetable',
      season: 'warm',
      aliases: ['cabai', 'cabe', 'chili', 'hot pepper'],
      isFallback: true,
    ),
    PlantSummary(
      slug: 'tomato',
      commonName: 'Tomato',
      scientificName: 'Solanum lycopersicum',
      category: 'vegetable',
      season: 'warm',
      aliases: ['tomat', 'tomate'],
      isFallback: true,
    ),
    PlantSummary(
      slug: 'pepper-sweet',
      commonName: 'Sweet Pepper',
      scientificName: 'Capsicum annuum',
      category: 'vegetable',
      season: 'warm',
      aliases: ['paprika', 'sweet pepper'],
      isFallback: true,
    ),
    PlantSummary(
      slug: 'sweet-corn',
      commonName: 'Sweet Corn',
      scientificName: 'Zea mays',
      category: 'grain',
      season: 'warm',
      aliases: ['jagung', 'corn', 'maize'],
      isFallback: true,
    ),
    PlantSummary(
      slug: 'potato',
      commonName: 'Potato',
      scientificName: 'Solanum tuberosum',
      category: 'vegetable',
      season: 'cool',
      aliases: ['kentang', 'potato'],
      isFallback: true,
    ),
    PlantSummary(
      slug: 'rice-upland',
      commonName: 'Upland Rice',
      scientificName: 'Oryza sativa',
      category: 'grain',
      season: 'warm',
      aliases: ['padi', 'beras', 'rice'],
      isFallback: true,
    ),
    PlantSummary(
      slug: 'carrot',
      commonName: 'Carrot',
      scientificName: 'Daucus carota',
      category: 'root',
      season: 'cool',
      aliases: ['wortel', 'carrot'],
      isFallback: true,
    ),
    PlantSummary(
      slug: 'onion',
      commonName: 'Onion',
      scientificName: 'Allium cepa',
      category: 'vegetable',
      season: 'cool',
      aliases: ['bawang', 'onion'],
      isFallback: true,
    ),
    PlantSummary(
      slug: 'strawberry',
      commonName: 'Strawberry',
      scientificName: 'Fragaria × ananassa',
      category: 'fruit',
      season: 'perennial',
      aliases: ['stroberi', 'strawberry'],
      isFallback: true,
    ),
    PlantSummary(
      slug: 'edamame',
      commonName: 'Edamame',
      scientificName: 'Glycine max',
      category: 'legume',
      season: 'warm',
      aliases: ['kedelai', 'soybean'],
      isFallback: true,
    ),
    PlantSummary(
      slug: 'coffee-arabica',
      commonName: 'Coffee Arabica',
      scientificName: 'Coffea arabica',
      category: 'fruit',
      season: 'perennial',
      aliases: ['kopi', 'coffee'],
      isFallback: true,
    ),
  ];
}
