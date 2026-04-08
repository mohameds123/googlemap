import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/saved_place.dart';
import '../services/location_service.dart';
import '../services/place_storage_service.dart';
import '../widgets/map_floating_buttons.dart';
import '../widgets/map_info_card.dart';
import '../widgets/map_top_panel.dart';
import '../widgets/place_details_sheet.dart';
import '../widgets/saved_places_sheet.dart';

class MapDemoScreen extends StatefulWidget {
  const MapDemoScreen({super.key});

  @override
  State<MapDemoScreen> createState() => _MapDemoScreenState();
}

class _MapDemoScreenState extends State<MapDemoScreen> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  final Distance _distance = const Distance();

  final LocationService _locationService = LocationService();
  final PlaceStorageService _storageService = PlaceStorageService();

  final LatLng _initialCenter = const LatLng(30.0444, 31.2357);
  final List<LatLng> _serviceArea = const [
    LatLng(30.0550, 31.2200),
    LatLng(30.0670, 31.2420),
    LatLng(30.0450, 31.2680),
    LatLng(30.0310, 31.2350),
  ];

  double _zoom = 13.0;
  LatLng? _userLocation;
  LatLng? _selectedLocation;
  String _selectedAddress = 'No place selected';
  double? _distanceKm;
  bool _isSearching = false;
  bool _isGettingLocation = false;

  final List<LatLng> _markers = [];
  final List<SavedPlace> _savedPlaces = [];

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
    final loadedPlaces = await _storageService.loadSavedPlaces();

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
    await _storageService.savePlaces(_savedPlaces);
  }

  Future<void> _goToCurrentLocation() async {
    setState(() => _isGettingLocation = true);

    try {
      final point = await _locationService.getCurrentLocation();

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
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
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

    setState(() => _isSearching = true);

    try {
      final point = await _locationService.searchByAddress(query);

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
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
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

    if (!_isWeb) {
      final address = await _locationService.reverseGeocode(point);
      if (mounted) {
        setState(() => _selectedAddress = address);
      }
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

  void _clearMarkers() {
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
    await _storageService.clearPlaces();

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
        return PlaceDetailsSheet(
          point: point,
          address: _selectedAddress,
          distanceKm: _distanceKm,
          onSave: () {
            Navigator.pop(context);
            _saveCurrentSelectedPlace();
          },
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
        return SavedPlacesSheet(
          savedPlaces: _savedPlaces,
          onClearAll: () {
            Navigator.pop(context);
            _clearSavedPlaces();
          },
          onSelectPlace: (place) {
            Navigator.pop(context);
            _moveToSavedPlace(place);
          },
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
              final address = await _locationService.reverseGeocode(point);
              if (mounted) {
                setState(() => _selectedAddress = address);
              }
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

  void _zoomIn() {
    _zoom += 1;
    _mapController.move(_mapController.camera.center, _zoom);
    setState(() {});
  }

  void _zoomOut() {
    _zoom -= 1;
    _mapController.move(_mapController.camera.center, _zoom);
    setState(() {});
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
              PolylineLayer(polylines: _buildPolyline()),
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
              MarkerLayer(markers: _buildMarkers()),
            ],
          ),
          MapTopPanel(
            searchController: _searchController,
            isSearching: _isSearching,
            isGettingLocation: _isGettingLocation,
            onSearch: _searchLocation,
            onClearSearch: _searchController.clear,
            onCurrentLocation: _goToCurrentLocation,
          ),
          MapFloatingButtons(
            onZoomIn: _zoomIn,
            onZoomOut: _zoomOut,
            onClearMarkers: _clearMarkers,
          ),
          MapInfoCard(
            selectedAddress: _selectedAddress,
            selectedLocation: _selectedLocation,
            distanceKm: _distanceKm,
            onSave: _saveCurrentSelectedPlace,
            onShowSaved: _showSavedPlacesSheet,
          ),
        ],
      ),
    );
  }
}
