import 'package:flutter/widgets.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import '../models/location_model.dart';

class GpsService {
  Future<LocationResult?> currentLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      return null;
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );

    Placemark? place;
    try {
      final places = await Geocoding(locale: const Locale('id', 'ID'))
          .placemarkFromCoordinates(position.latitude, position.longitude)
          .timeout(const Duration(seconds: 8));
      if (places.isNotEmpty) place = places.first;
    } catch (_) {
      // The coordinates still work for Open-Meteo if geocoding is unavailable.
    }

    String? nonEmpty(String? value) =>
        value == null || value.trim().isEmpty ? null : value.trim();

    return LocationResult(
      id: -1,
      name:
          nonEmpty(place?.locality) ??
          nonEmpty(place?.subAdministrativeArea) ??
          nonEmpty(place?.subLocality) ??
          'Lokasi GPS',
      latitude: position.latitude,
      longitude: position.longitude,
      country: nonEmpty(place?.country) ?? 'Lokasi perangkat',
      admin1: nonEmpty(place?.administrativeArea),
      admin2: nonEmpty(place?.subAdministrativeArea),
      admin3: nonEmpty(place?.subLocality),
    );
  }
}
