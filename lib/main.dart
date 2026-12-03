import 'package:flutter/material.dart';

import 'pages/home_page.dart';
import 'pages/plant_match_page.dart';

void main() {
  runApp(const TaniAirApp());
}

class TaniAirApp extends StatelessWidget {
  const TaniAirApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TaniAir',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D32)),
        useMaterial3: true,
      ),
      home: const HomePage(),
      routes: {
        PlantMatchPage.routeName: (context) {
          final arguments =
              ModalRoute.of(context)!.settings.arguments as PlantMatchArguments;
          return PlantMatchPage(arguments: arguments);
        },
      },
    );
  }
}
