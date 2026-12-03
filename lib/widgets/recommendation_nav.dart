import 'package:flutter/material.dart';

class RecommendationNav extends StatelessWidget {
  final bool isPlantPage;
  final VoidCallback onWater;
  final VoidCallback onPlants;

  const RecommendationNav({
    super.key,
    required this.isPlantPage,
    required this.onWater,
    required this.onPlants,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: Row(
        children: [
          _tab(
            'Rekomendasi Air',
            Icons.water_drop_outlined,
            !isPlantPage,
            onWater,
          ),
          const SizedBox(width: 4),
          _tab(
            'Rekomendasi Tanaman',
            Icons.eco_outlined,
            isPlantPage,
            onPlants,
          ),
        ],
      ),
    );
  }

  Widget _tab(String title, IconData icon, bool selected, VoidCallback onTap) {
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: selected ? null : onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
            decoration: BoxDecoration(
              color: selected ? Colors.black : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 17,
                  color: selected
                      ? const Color(0xFF76FF7A)
                      : const Color(0xFF1B5E20),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : Colors.black,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
