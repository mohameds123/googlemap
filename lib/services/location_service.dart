import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class LocationService {
  bool get isWeb => kIsWeb;

  Future<LatLng> getCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('فعّل خدمة الموقع أولًا');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception('تم رفض صلاحية الموقع');
    }

    final pos = await Geolocator.getCurrentPosition();
    return LatLng(pos.latitude, pos.longitude);
  }

  Future<LatLng> searchByAddress(String query) async {
    if (isWeb) {
      throw Exception('البحث بالعنوان في هذا المثال مخصص للموبايل أكثر من الويب');
    }

    final results = await locationFromAddress(query);
    if (results.isEmpty) {
      throw Exception('لم يتم العثور على نتائج');
    }

    final result = results.first;
    return LatLng(result.latitude, result.longitude);
  }

  Future<String> reverseGeocode(LatLng point) async {
    if (isWeb) return 'Address lookup is not supported on Web';

    try {
      final placemarks = await placemarkFromCoordinates(
        point.latitude,
        point.longitude,
      );

      if (placemarks.isEmpty) return 'Address not available';

      final p = placemarks.first;
      final parts = [
        p.street,
        p.locality,
        p.administrativeArea,
        p.country,
      ].where((e) => e != null && e.trim().isNotEmpty).toList();

      return parts.isEmpty ? 'Address not available' : parts.join(', ');
    } catch (_) {
      return 'Reverse geocoding failed';
    }
  }
}
