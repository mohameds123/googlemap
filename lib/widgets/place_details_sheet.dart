import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

class PlaceDetailsSheet extends StatelessWidget {
  const PlaceDetailsSheet({
    super.key,
    required this.point,
    required this.address,
    required this.distanceKm,
    required this.onSave,
  });

  final LatLng point;
  final String address;
  final double? distanceKm;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Place Details',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text('Latitude: ${point.latitude.toStringAsFixed(6)}'),
          Text('Longitude: ${point.longitude.toStringAsFixed(6)}'),
          const SizedBox(height: 8),
          Text('Address: $address'),
          const SizedBox(height: 8),
          Text(
            distanceKm == null
                ? 'Distance: unavailable'
                : 'Distance from current location: ${distanceKm!.toStringAsFixed(2)} km',
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onSave,
              icon: const Icon(Icons.bookmark_add),
              label: const Text('Save This Place'),
            ),
          ),
        ],
      ),
    );
  }
}
