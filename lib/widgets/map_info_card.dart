import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

class MapInfoCard extends StatelessWidget {
  const MapInfoCard({
    super.key,
    required this.selectedAddress,
    required this.selectedLocation,
    required this.distanceKm,
    required this.onSave,
    required this.onShowSaved,
  });

  final String selectedAddress;
  final LatLng? selectedLocation;
  final double? distanceKm;
  final VoidCallback onSave;
  final VoidCallback onShowSaved;

  @override
  Widget build(BuildContext context) {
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
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Text(
                  'Address: $selectedAddress',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(
                  selectedLocation == null
                      ? 'Coordinates: No selected point'
                      : 'Lat: ${selectedLocation!.latitude.toStringAsFixed(5)} | '
                        'Lng: ${selectedLocation!.longitude.toStringAsFixed(5)}',
                ),
                const SizedBox(height: 6),
                Text(
                  distanceKm == null
                      ? 'Distance: unavailable'
                      : 'Distance from current location: ${distanceKm!.toStringAsFixed(2)} km',
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onSave,
                        icon: const Icon(Icons.bookmark_add),
                        label: const Text('Save'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onShowSaved,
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
}
