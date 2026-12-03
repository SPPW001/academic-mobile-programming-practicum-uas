import 'package:flutter/material.dart';

import '../models/location_model.dart';
import '../models/plant_model.dart';
import '../models/weather_model.dart';
import '../services/plant_service.dart';
import '../widgets/recommendation_nav.dart';

class PlantMatchArguments {
  final LocationResult location;
  final TaniAirData weatherData;

  const PlantMatchArguments({
    required this.location,
    required this.weatherData,
  });
}

class PlantMatchPage extends StatefulWidget {
  static const routeName = '/plant-match';

  final PlantMatchArguments arguments;

  const PlantMatchPage({super.key, required this.arguments});

  @override
  State<PlantMatchPage> createState() => _PlantMatchPageState();
}

class _PlantMatchPageState extends State<PlantMatchPage> {
  final PlantService _plantService = PlantService();
  final TextEditingController _searchController = TextEditingController();

  Future<List<PlantSummary>>? _searchFuture;
  Future<PlantDetails>? _detailsFuture;
  late Future<List<PlantDetails>> _recommendedFuture;

  @override
  void initState() {
    super.initState();
    _recommendedFuture = _plantService.recommendationCandidates();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _searchPlants() {
    final keyword = _searchController.text.trim();

    if (keyword.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ketik minimal 2 huruf nama tanaman.')),
      );
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _detailsFuture = null;
      _searchFuture = _plantService.searchPlants(keyword);
    });
  }

  void _selectPlant(PlantSummary plant) {
    setState(() {
      _detailsFuture = _plantService.fetchPlantDetails(plant.slug);
    });
  }

  void _backToSearch() {
    setState(() {
      _detailsFuture = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final arguments = widget.arguments;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F7F5),
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Kecocokan Tanaman',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: -0.4),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: RecommendationNav(
              isPlantPage: true,
              onWater: () => Navigator.pop(context),
              onPlants: () {},
            ),
          ),
          Expanded(
            child: _detailsFuture == null
                ? _buildSearchView(arguments)
                : _buildDetailsView(arguments),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchView(PlantMatchArguments arguments) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFF1B5E20),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.eco_outlined, color: Colors.white),
              ),
              const SizedBox(height: 18),
              Text(
                'Cari tanaman untuk ${arguments.location.name}',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                'Data tanaman diambil dari CropGraph lalu dibandingkan '
                'dengan kondisi cuaca TaniAir.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white70,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        TextField(
          controller: _searchController,
          onChanged: (value) {
            if (value.trim().isEmpty && _searchFuture != null) {
              setState(() => _searchFuture = null);
            }
          },
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _searchPlants(),
          decoration: InputDecoration(
            hintText: 'Contoh: tomat, cabai, jagung...',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: IconButton(
              onPressed: _searchPlants,
              tooltip: 'Cari',
              icon: const Icon(Icons.arrow_forward_rounded),
            ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 20),
        if (_searchFuture == null) ...[
          _buildTopRecommendations(arguments),
          const SizedBox(height: 18),
          _buildInitialHint(arguments),
        ] else
          FutureBuilder<List<PlantSummary>>(
            future: _searchFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 44),
                  child: Center(
                    child: CircularProgressIndicator(color: Color(0xFF1B5E20)),
                  ),
                );
              }

              if (snapshot.hasError) {
                return _ErrorCard(
                  message: snapshot.error.toString(),
                  onRetry: _searchPlants,
                );
              }

              final plants = snapshot.data ?? const <PlantSummary>[];

              if (plants.isEmpty) {
                return const _EmptyPlantCard();
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hasil tanaman',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...plants
                      .take(12)
                      .map(
                        (plant) => _PlantResultTile(
                          plant: plant,
                          onTap: () => _selectPlant(plant),
                        ),
                      ),
                ],
              );
            },
          ),
      ],
    );
  }

  Widget _buildTopRecommendations(PlantMatchArguments arguments) {
    return FutureBuilder<List<PlantDetails>>(
      future: _recommendedFuture,
      initialData: _plantService.localRecommendationCandidates(),
      builder: (context, snapshot) {
        final plants = snapshot.data ?? const <PlantDetails>[];
        final ranked =
            plants
                .map(
                  (plant) => (
                    plant: plant,
                    match: _PlantMatchResult.calculate(
                      plant: plant,
                      weather: arguments.weatherData,
                    ),
                  ),
                )
                .toList()
              ..sort((a, b) {
                final score = b.match.score.compareTo(a.match.score);
                if (score != 0) return score;
                if (a.plant.isFallback != b.plant.isFallback) {
                  return a.plant.isFallback ? 1 : -1;
                }
                return a.plant.commonName.compareTo(b.plant.commonName);
              });

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Top 3 Rekomendasi',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 5),
            Text(
              'Indikator awal dari pilihan tanaman umum berdasarkan cuaca lokasi ini.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.black54,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 12),
            if (snapshot.connectionState == ConnectionState.waiting) ...[
              const LinearProgressIndicator(
                color: Color(0xFF1B5E20),
                minHeight: 2,
              ),
              const SizedBox(height: 8),
              const Text(
                'Memperbarui data dari CropGraph...',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 10),
            ],
            if (ranked.isEmpty)
              _ErrorCard(
                message: 'Rekomendasi belum tersedia.',
                onRetry: () => setState(() {
                  _recommendedFuture = _plantService.recommendationCandidates();
                }),
              )
            else
              ...ranked.take(3).indexed.map((entry) {
                final rank = entry.$1 + 1;
                final item = entry.$2;
                return Card(
                  elevation: 0,
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(color: Colors.black12),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    onTap: () => setState(() {
                      _detailsFuture = item.plant.isFallback
                          ? _plantService.fetchPlantDetails(item.plant.slug)
                          : Future.value(item.plant);
                    }),
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFE8F5E9),
                      foregroundColor: const Color(0xFF1B5E20),
                      child: Text(
                        '#$rank',
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                    title: Text(
                      _localPlantName(item.plant),
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    subtitle: Text(
                      item.plant.scientificName +
                          (item.plant.isFallback ? '\nData lokal' : ''),
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${item.match.score}/100',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: item.match.color,
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, size: 18),
                      ],
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  String _localPlantName(PlantDetails plant) {
    const names = {
      'tomato': 'Tomat',
      'pepper-sweet': 'Paprika',
      'sweet-corn': 'Jagung manis',
      'potato': 'Kentang',
      'rice-upland': 'Padi gogo',
      'carrot': 'Wortel',
      'onion': 'Bawang bombai',
      'strawberry': 'Stroberi',
      'edamame': 'Edamame',
      'coffee-arabica': 'Kopi arabika',
    };
    return names[plant.slug] ?? plant.commonName;
  }

  Widget _buildInitialHint(PlantMatchArguments arguments) {
    final currentHour = arguments.weatherData.nearestHourly;
    final analysis = arguments.weatherData.irrigationAnalysis;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kondisi lokasi yang akan dibandingkan',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 14),
          _MiniMetric(
            label: 'Kelembapan tanah',
            value: '${currentHour.soilMoisturePercent.toStringAsFixed(0)}%',
          ),
          _MiniMetric(
            label: 'Peluang hujan maksimum',
            value: '${analysis.maxRainProbability12h.toStringAsFixed(0)}%',
          ),
          _MiniMetric(
            label: 'ET₀ 12 jam',
            value: '${analysis.et0Total12h.toStringAsFixed(1)} mm',
          ),
          _MiniMetric(
            label: 'Suhu udara',
            value:
                '${arguments.weatherData.current.temperature.toStringAsFixed(0)}°C',
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsView(PlantMatchArguments arguments) {
    return FutureBuilder<PlantDetails>(
      future: _detailsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF1B5E20)),
          );
        }

        if (snapshot.hasError) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _ErrorCard(
                message: snapshot.error.toString(),
                onRetry: _backToSearch,
                retryLabel: 'Kembali ke pencarian',
              ),
            ],
          );
        }

        final plant = snapshot.data;
        if (plant == null) {
          return const Center(child: Text('Detail tanaman tidak tersedia.'));
        }

        final match = _PlantMatchResult.calculate(
          plant: plant,
          weather: arguments.weatherData,
        );

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            _PlantHeroCard(plant: plant, onChangePlant: _backToSearch),
            const SizedBox(height: 16),
            _MatchScoreCard(match: match),
            const SizedBox(height: 18),
            Text(
              'Profil tanaman',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            _InfoCard(
              children: [
                _InfoRow(label: 'Kategori', value: _prettyText(plant.category)),
                _InfoRow(label: 'Musim', value: _prettyText(plant.season)),
                _InfoRow(
                  label: 'Konteks tanam',
                  value: _prettyText(plant.growingContext),
                ),
                _InfoRow(label: 'Estimasi panen', value: plant.harvestLabel),
                if (plant.minSoilTempC != null)
                  _InfoRow(
                    label: 'Suhu tanah minimum',
                    value: '${plant.minSoilTempC!.toStringAsFixed(1)}°C',
                  ),
              ],
            ),
            if (plant.notes.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.black12),
                ),
                child: Text(plant.notes, style: const TextStyle(height: 1.45)),
              ),
            ],
            const SizedBox(height: 18),
            Text(
              'Kondisi ${arguments.location.name}',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            _InfoCard(
              children: [
                _InfoRow(
                  label: 'Suhu udara',
                  value:
                      '${arguments.weatherData.current.temperature.toStringAsFixed(1)}°C',
                ),
                _InfoRow(
                  label: 'Kelembapan tanah',
                  value:
                      '${arguments.weatherData.nearestHourly.soilMoisturePercent.toStringAsFixed(0)}%',
                ),
                _InfoRow(
                  label: 'Peluang hujan',
                  value:
                      '${arguments.weatherData.irrigationAnalysis.maxRainProbability12h.toStringAsFixed(0)}%',
                ),
                _InfoRow(
                  label: 'Perkiraan hujan 12 jam',
                  value:
                      '${arguments.weatherData.irrigationAnalysis.rainTotal12h.toStringAsFixed(1)} mm',
                ),
                _InfoRow(
                  label: 'ET₀ 12 jam',
                  value:
                      '${arguments.weatherData.irrigationAnalysis.et0Total12h.toStringAsFixed(1)} mm',
                ),
              ],
            ),
            if (plant.companions.isNotEmpty) ...[
              const SizedBox(height: 18),
              _RelationshipSection(
                title: 'Tanaman pendamping',
                subtitle: 'Relasi beneficial dari CropGraph.',
                items: plant.companions.take(4).toList(),
                icon: Icons.add_circle_outline_rounded,
              ),
            ],
            if (plant.antagonists.isNotEmpty) ...[
              const SizedBox(height: 18),
              _RelationshipSection(
                title: 'Perlu dijauhkan',
                subtitle: 'Relasi antagonis dari CropGraph.',
                items: plant.antagonists.take(4).toList(),
                icon: Icons.block_outlined,
              ),
            ],
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Text(
                'Catatan: skor merupakan indikator awal TaniAir berdasarkan '
                'musim tanaman, suhu udara, kondisi air, dan konteks tanam. '
                'Suhu minimum tanah ditampilkan sebagai referensi, bukan bagian skor. Hasil ini '
                'bukan penilaian agronomi lengkap.',
                style: TextStyle(color: Color(0xFF1B5E20), height: 1.45),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Sumber tanaman: ${plant.sourceLabel}',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Colors.black54),
            ),
          ],
        );
      },
    );
  }

  String _prettyText(String value) {
    if (value.trim().isEmpty || value == 'unknown') {
      return 'Tidak diketahui';
    }

    return value
        .replaceAll('_', ' ')
        .split(' ')
        .map(
          (part) => part.isEmpty
              ? part
              : '${part[0].toUpperCase()}${part.substring(1)}',
        )
        .join(' ');
  }
}

class _PlantMatchResult {
  final int score;
  final String label;
  final String explanation;
  final Color color;

  const _PlantMatchResult({
    required this.score,
    required this.label,
    required this.explanation,
    required this.color,
  });

  factory _PlantMatchResult.calculate({
    required PlantDetails plant,
    required TaniAirData weather,
  }) {
    var score = 55;
    final temperature = weather.current.temperature;
    final soilMoisture = weather.nearestHourly.soilMoisture;
    final analysis = weather.irrigationAnalysis;
    final season = plant.season.toLowerCase();
    final context = plant.growingContext.toLowerCase();

    if (season == 'warm') {
      if (temperature >= 20 && temperature <= 34) {
        score += 22;
      } else if (temperature >= 16 && temperature <= 38) {
        score += 8;
      } else {
        score -= 18;
      }
    } else if (season == 'cool') {
      if (temperature >= 10 && temperature <= 25) {
        score += 22;
      } else if (temperature >= 5 && temperature <= 30) {
        score += 6;
      } else {
        score -= 18;
      }
    } else if (season == 'perennial') {
      score += 12;
    } else if (season == 'biennial') {
      score += 8;
    }

    if (context == 'outdoor' || context == 'both') {
      score += 6;
    } else if (context == 'indoor') {
      score -= 4;
    }

    if (soilMoisture >= 0.20 && soilMoisture <= 0.45) {
      score += 7;
    } else if (soilMoisture < 0.15) {
      score -= 8;
    }

    if (analysis.maxRainProbability12h >= 85 && analysis.rainTotal12h >= 5) {
      score -= 5;
    }

    if (analysis.et0Total12h >= 3 && soilMoisture < 0.20) {
      score -= 7;
    }

    score = score.clamp(0, 100);

    if (score >= 80) {
      return _PlantMatchResult(
        score: score,
        label: 'CUKUP SESUAI',
        explanation:
            'Profil musim tanaman dan kondisi cuaca saat ini cukup mendukung.',
        color: const Color(0xFF1B5E20),
      );
    }

    if (score >= 60) {
      return _PlantMatchResult(
        score: score,
        label: 'PERLU DIPANTAU',
        explanation:
            'Tanaman masih dapat dipertimbangkan, tetapi beberapa kondisi perlu dipantau.',
        color: const Color(0xFF6D5B00),
      );
    }

    return _PlantMatchResult(
      score: score,
      label: 'PERLU PENYESUAIAN',
      explanation:
          'Kondisi cuaca saat ini kurang ideal dibanding profil tanaman.',
      color: const Color(0xFF8B1E1E),
    );
  }
}

class _PlantHeroCard extends StatelessWidget {
  final PlantDetails plant;
  final VoidCallback onChangePlant;

  const _PlantHeroCard({required this.plant, required this.onChangePlant});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFF1B5E20),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.eco_outlined,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: plant.isFallback
                      ? Colors.white12
                      : const Color(0xFF1B5E20),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  plant.isFallback ? 'FALLBACK' : 'LIVE API',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            plant.commonName,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              height: 1.05,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            plant.scientificName,
            style: const TextStyle(
              color: Colors.white60,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton(
            onPressed: onChangePlant,
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF76FF7A),
              side: const BorderSide(color: Colors.white24),
            ),
            child: const Text('Ganti tanaman'),
          ),
        ],
      ),
    );
  }
}

class _MatchScoreCard extends StatelessWidget {
  final _PlantMatchResult match;

  const _MatchScoreCard({required this.match});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black12),
      ),
      child: Row(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: match.color, width: 6),
            ),
            child: Center(
              child: Text(
                '${match.score}',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                  color: match.color,
                ),
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  match.label,
                  style: TextStyle(
                    color: match.color,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(match.explanation, style: const TextStyle(height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlantResultTile extends StatelessWidget {
  final PlantSummary plant;
  final VoidCallback onTap;

  const _PlantResultTile({required this.plant, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Colors.black12),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: const Color(0xFFE8F5E9),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.eco_outlined, color: Color(0xFF1B5E20)),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                plant.commonName,
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
            if (plant.isFallback)
              const Text(
                'LOCAL',
                style: TextStyle(
                  color: Colors.black38,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
          ],
        ),
        subtitle: Text(
          '${plant.scientificName}\n'
          '${plant.category} • ${plant.season}',
        ),
        isThreeLine: true,
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: Color(0xFF1B5E20),
        ),
      ),
    );
  }
}

class _RelationshipSection extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<PlantRelationship> items;
  final IconData icon;

  const _RelationshipSection({
    required this.title,
    required this.subtitle,
    required this.items,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(color: Colors.black54, fontSize: 12),
          ),
          const SizedBox(height: 12),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 20, color: const Color(0xFF1B5E20)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${item.companion} • '
                      '${item.mechanism.replaceAll('_', ' ')}',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final List<Widget> children;

  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(children: children),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: Colors.black54)),
          ),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;

  const _MiniMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              color: Color(0xFF1B5E20),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final String retryLabel;

  const _ErrorCard({
    required this.message,
    required this.onRetry,
    this.retryLabel = 'Coba lagi',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 42,
            color: Color(0xFF1B5E20),
          ),
          const SizedBox(height: 12),
          const Text(
            'Data tanaman belum dapat dimuat',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 7),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
            ),
            child: Text(retryLabel),
          ),
        ],
      ),
    );
  }
}

class _EmptyPlantCard extends StatelessWidget {
  const _EmptyPlantCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black12),
      ),
      child: const Column(
        children: [
          Icon(Icons.search_off_rounded, size: 44, color: Color(0xFF1B5E20)),
          SizedBox(height: 10),
          Text(
            'Tanaman belum ditemukan',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          SizedBox(height: 6),
          Text(
            'Coba nama tanaman lain atau gunakan nama yang lebih umum.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
