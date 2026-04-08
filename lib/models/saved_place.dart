class SavedPlace {
  final String title;
  final double lat;
  final double lng;
  final String address;

  const SavedPlace({
    required this.title,
    required this.lat,
    required this.lng,
    required this.address,
  });

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'lat': lat,
      'lng': lng,
      'address': address,
    };
  }

  factory SavedPlace.fromMap(Map<String, dynamic> map) {
    return SavedPlace(
      title: map['title'] ?? '',
      lat: (map['lat'] as num).toDouble(),
      lng: (map['lng'] as num).toDouble(),
      address: map['address'] ?? '',
    );
  }
}
