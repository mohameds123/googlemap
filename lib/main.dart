import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Flutter Map Demo',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8B2E2E),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F2F1),
      ),
      home: const MapDemoScreen(),
    );
  }
}

class SavedPlace {
  final String title;
  final double lat;
  final double lng;
  final String address;

  SavedPlace({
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

class MapDemoScreen extends StatefulWidget {
  const MapDemoScreen({super.key});

  @override
  State<MapDemoScreen> createState() => _MapDemoScreenState();
}

class _MapDemoScreenState extends State<MapDemoScreen> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  final Distance _distance = const Distance();

  final LatLng _initialCenter = const LatLng(30.0444, 31.2357);
  double _zoom = 13.0;

  LatLng? _userLocation;
  LatLng? _selectedLocation;

  String _selectedAddress = 'No place selected';
  double? _distanceKm;

  bool _isSearching = false;
  bool _isGettingLocation = false;

  final List<LatLng> _markers = [];
  final List<SavedPlace> _savedPlaces = [];

  final List<LatLng> _serviceArea = const [
    LatLng(30.0550, 31.2200),
    LatLng(30.0670, 31.2420),
    LatLng(30.0450, 31.2680),
    LatLng(30.0310, 31.2350),
  ];

  bool get _isWeb => kIsWeb;

  @override
  void initState() {
    super.initState();
    _loadSavedPlaces();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _samePoint(LatLng a, LatLng b) {
    return a.latitude == b.latitude && a.longitude == b.longitude;
  }

  bool _containsPoint(LatLng point) {
    return _markers.any((p) => _samePoint(p, point));
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _updateDistance() {
    if (_userLocation != null && _selectedLocation != null) {
      final meters = _distance.as(
        LengthUnit.Meter,
        _userLocation!,
        _selectedLocation!,
      );
      _distanceKm = meters / 1000;
    } else {
      _distanceKm = null;
    }
  }

  Future<void> _loadSavedPlaces() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList('saved_places') ?? [];

    final loadedPlaces = rawList
        .map((item) => SavedPlace.fromMap(jsonDecode(item)))
        .toList();

    setState(() {
      _savedPlaces
        ..clear()
        ..addAll(loadedPlaces);

      for (final place in loadedPlaces) {
        final point = LatLng(place.lat, place.lng);
        if (!_containsPoint(point)) {
          _markers.add(point);
        }
      }
    });
  }

  Future<void> _saveSavedPlaces() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = _savedPlaces.map((e) => jsonEncode(e.toMap())).toList();
    await prefs.setStringList('saved_places', rawList);
  }

  Future<void> _goToCurrentLocation() async {
    setState(() => _isGettingLocation = true);

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showMessage('فعّل خدمة الموقع أولًا');
        return;
      }

      var permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showMessage('تم رفض صلاحية الموقع');
        return;
      }

      final pos = await Geolocator.getCurrentPosition();
      final point = LatLng(pos.latitude, pos.longitude);

      setState(() {
        _userLocation = point;

        if (!_containsPoint(point)) {
          _markers.add(point);
        }

        _updateDistance();
      });

      _mapController.move(point, 16);
      _showMessage('تم الوصول إلى موقعك الحالي');
    } catch (e) {
      _showMessage('فشل في جلب الموقع الحالي');
    } finally {
      if (mounted) {
        setState(() => _isGettingLocation = false);
      }
    }
  }

  Future<void> _searchLocation() async {
    FocusScope.of(context).unfocus();

    final query = _searchController.text.trim();

    if (query.isEmpty) {
      _showMessage('اكتب عنوان أو اسم مكان أولًا');
      return;
    }

    if (_isWeb) {
      _showMessage('البحث بالعنوان في هذا المثال مخصص للموبايل أكثر من الويب');
      return;
    }

    setState(() => _isSearching = true);

    try {
      final results = await locationFromAddress(query);

      if (results.isEmpty) {
        _showMessage('لم يتم العثور على نتائج');
        return;
      }

      final result = results.first;
      final point = LatLng(result.latitude, result.longitude);

      setState(() {
        _selectedLocation = point;
        _selectedAddress = query;

        if (!_containsPoint(point)) {
          _markers.add(point);
        }

        _updateDistance();
      });

      _mapController.move(point, 15);
      _showMessage('تم العثور على المكان');
    } catch (e) {
      _showMessage('فشل البحث. جرّب كتابة العنوان بشكل أوضح');
    } finally {
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  Future<void> _onMapTap(LatLng point) async {
    setState(() {
      _selectedLocation = point;
      _selectedAddress = _isWeb
          ? 'Address lookup is not supported on Web'
          : 'Loading address...';

      if (!_containsPoint(point)) {
        _markers.add(point);
      }

      _updateDistance();
    });

    if (_isWeb) {
      _showPlaceDetails(point);
      return;
    }

    try {
      final placemarks = await placemarkFromCoordinates(
        point.latitude,
        point.longitude,
      );

      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        final parts = [
          p.street,
          p.locality,
          p.administrativeArea,
          p.country,
        ].where((e) => e != null && e.trim().isNotEmpty).toList();

        setState(() {
          _selectedAddress =
          parts.isEmpty ? 'Address not available' : parts.join(', ');
        });
      } else {
        setState(() {
          _selectedAddress = 'Address not available';
        });
      }
    } catch (e) {
      setState(() {
        _selectedAddress = 'Reverse geocoding failed';
      });
    }

    _showPlaceDetails(point);
  }

  Future<void> _saveCurrentSelectedPlace() async {
    if (_selectedLocation == null) {
      _showMessage('اختر مكانًا أولًا');
      return;
    }

    final place = SavedPlace(
      title: 'Place ${_savedPlaces.length + 1}',
      lat: _selectedLocation!.latitude,
      lng: _selectedLocation!.longitude,
      address: _selectedAddress,
    );

    setState(() {
      _savedPlaces.add(place);
    });

    await _saveSavedPlaces();
    _showMessage('تم حفظ المكان');
  }

  void _moveToSavedPlace(SavedPlace place) {
    final point = LatLng(place.lat, place.lng);

    setState(() {
      _selectedLocation = point;
      _selectedAddress = place.address;
      _updateDistance();

      if (!_containsPoint(point)) {
        _markers.add(point);
      }
    });

    _mapController.move(point, 16);
  }

  Future<void> _clearMarkers() async {
    setState(() {
      _markers.clear();
      _selectedLocation = null;
      _selectedAddress = 'No place selected';
      _distanceKm = null;

      if (_userLocation != null && !_containsPoint(_userLocation!)) {
        _markers.add(_userLocation!);
      }
    });

    _showMessage('تم مسح الـ markers');
  }

  Future<void> _clearSavedPlaces() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('saved_places');

    setState(() {
      _savedPlaces.clear();
    });

    _showMessage('تم حذف الأماكن المحفوظة');
  }

  void _showPlaceDetails(LatLng point) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Place Details',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text('Latitude: ${point.latitude.toStringAsFixed(6)}'),
              Text('Longitude: ${point.longitude.toStringAsFixed(6)}'),
              const SizedBox(height: 8),
              Text('Address: $_selectedAddress'),
              const SizedBox(height: 8),
              Text(
                _distanceKm == null
                    ? 'Distance: unavailable'
                    : 'Distance from current location: ${_distanceKm!.toStringAsFixed(2)} km',
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _saveCurrentSelectedPlace();
                  },
                  icon: const Icon(Icons.bookmark_add),
                  label: const Text('Save This Place'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showSavedPlacesSheet() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (_) {
        return SizedBox(
          height: 450,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Saved Places',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _savedPlaces.isEmpty
                          ? null
                          : () {
                        Navigator.pop(context);
                        _clearSavedPlaces();
                      },
                      child: const Text('Clear All'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: _savedPlaces.isEmpty
                      ? const Center(
                    child: Text('No saved places yet'),
                  )
                      : ListView.separated(
                    itemCount: _savedPlaces.length,
                    separatorBuilder: (_, __) =>
                    const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final place = _savedPlaces[index];
                      return Card(
                        elevation: 0,
                        color: const Color(0xFFF7F2F1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.place),
                          ),
                          title: Text(place.title),
                          subtitle: Text(
                            place.address,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                          ),
                          onTap: () {
                            Navigator.pop(context);
                            _moveToSavedPlace(place);
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Marker> _buildMarkers() {
    return _markers.map((point) {
      final isUser = _userLocation != null && _samePoint(point, _userLocation!);
      final isSelected =
          _selectedLocation != null && _samePoint(point, _selectedLocation!);

      return Marker(
        point: point,
        width: 70,
        height: 70,
        child: GestureDetector(
          onTap: () async {
            setState(() {
              _selectedLocation = point;
              _updateDistance();
            });

            if (!_isWeb) {
              try {
                final placemarks = await placemarkFromCoordinates(
                  point.latitude,
                  point.longitude,
                );

                if (placemarks.isNotEmpty) {
                  final p = placemarks.first;
                  final parts = [
                    p.street,
                    p.locality,
                    p.administrativeArea,
                    p.country,
                  ].where((e) => e != null && e.trim().isNotEmpty).toList();

                  setState(() {
                    _selectedAddress = parts.isEmpty
                        ? 'Address not available'
                        : parts.join(', ');
                  });
                }
              } catch (_) {}
            }

            _showPlaceDetails(point);
          },
          child: Icon(
            isUser
                ? Icons.my_location
                : isSelected
                ? Icons.location_pin
                : Icons.place,
            size: isUser ? 34 : 42,
            color: isUser
                ? Colors.blue
                : isSelected
                ? Colors.red
                : Colors.green,
          ),
        ),
      );
    }).toList();
  }

  List<Polyline> _buildPolyline() {
    if (_userLocation != null && _selectedLocation != null) {
      return [
        Polyline(
          points: [_userLocation!, _selectedLocation!],
          strokeWidth: 5,
          color: Colors.blue,
        ),
      ];
    }
    return [];
  }

  Widget _buildSearchBar() {
    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(18),
      child: TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => _searchLocation(),
        decoration: InputDecoration(
          hintText: 'Search by address or place name',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _isSearching
              ? const Padding(
            padding: EdgeInsets.all(14),
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
              : IconButton(
            onPressed: () => _searchController.clear(),
            icon: const Icon(Icons.close),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildTopPanel() {
    return Positioned(
      top: 12,
      left: 16,
      right: 16,
      child: SafeArea(
        child: Column(
          children: [
            _buildSearchBar(),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _isSearching ? null : _searchLocation,
                    icon: const Icon(Icons.travel_explore),
                    label: const Text('Search'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isGettingLocation ? null : _goToCurrentLocation,
                    icon: _isGettingLocation
                        ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : const Icon(Icons.my_location),
                    label: const Text('My Location'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapButtons() {
    return Positioned(
      right: 16,
      bottom: 180,
      child: SafeArea(
        child: Column(
          children: [
            FloatingActionButton.small(
              heroTag: 'zoom_in',
              onPressed: () {
                _zoom += 1;
                _mapController.move(_mapController.camera.center, _zoom);
                setState(() {});
              },
              child: const Icon(Icons.add),
            ),
            const SizedBox(height: 10),
            FloatingActionButton.small(
              heroTag: 'zoom_out',
              onPressed: () {
                _zoom -= 1;
                _mapController.move(_mapController.camera.center, _zoom);
                setState(() {});
              },
              child: const Icon(Icons.remove),
            ),
            const SizedBox(height: 10),
            FloatingActionButton.small(
              heroTag: 'clear_markers',
              onPressed: _clearMarkers,
              child: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Positioned(
      left: 16,
      right: 16,
      bottom: 16,
      child: SafeArea(
        child: Card(
          elevation: 10,
          color: Colors.white.withOpacity(0.96),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Map Info',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Address: $_selectedAddress',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(
                  _selectedLocation == null
                      ? 'Coordinates: No selected point'
                      : 'Lat: ${_selectedLocation!.latitude.toStringAsFixed(5)} | Lng: ${_selectedLocation!.longitude.toStringAsFixed(5)}',
                ),
                const SizedBox(height: 6),
                Text(
                  _distanceKm == null
                      ? 'Distance: unavailable'
                      : 'Distance from current location: ${_distanceKm!.toStringAsFixed(2)} km',
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _saveCurrentSelectedPlace,
                        icon: const Icon(Icons.bookmark_add),
                        label: const Text('Save'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _showSavedPlacesSheet,
                        icon: const Icon(Icons.bookmarks),
                        label: const Text('Saved'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMapOnlyFallback() {
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: _initialCenter,
        initialZoom: _zoom,
        onTap: (_, point) => _onMapTap(point),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.map_demo',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _initialCenter,
              initialZoom: _zoom,
              onTap: (_, point) => _onMapTap(point),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.map_demo',
              ),
              PolygonLayer(
                polygons: [
                  Polygon(
                    points: _serviceArea,
                    color: Colors.orange.withOpacity(0.22),
                    borderColor: Colors.orange,
                    borderStrokeWidth: 3,
                  ),
                ],
              ),
              PolylineLayer(
                polylines: _buildPolyline(),
              ),
              CircleLayer(
                circles: _userLocation == null
                    ? []
                    : [
                  CircleMarker(
                    point: _userLocation!,
                    radius: 55,
                    color: Colors.blue.withOpacity(0.12),
                    borderColor: Colors.blue,
                    borderStrokeWidth: 2,
                  ),
                ],
              ),
              MarkerLayer(
                markers: _buildMarkers(),
              ),
            ],
          ),
          _buildTopPanel(),
          _buildMapButtons(),
          _buildInfoCard(),
        ],
      ),
    );
  }
}