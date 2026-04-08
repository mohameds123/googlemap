import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/saved_place.dart';

class PlaceStorageService {
  static const _savedPlacesKey = 'saved_places';

  Future<List<SavedPlace>> loadSavedPlaces() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_savedPlacesKey) ?? [];

    return rawList
        .map((item) => SavedPlace.fromMap(jsonDecode(item)))
        .toList();
  }

  Future<void> savePlaces(List<SavedPlace> places) async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = places.map((e) => jsonEncode(e.toMap())).toList();
    await prefs.setStringList(_savedPlacesKey, rawList);
  }

  Future<void> clearPlaces() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_savedPlacesKey);
  }
}
