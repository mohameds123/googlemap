import 'package:flutter/material.dart';

class MapFloatingButtons extends StatelessWidget {
  const MapFloatingButtons({
    super.key,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onClearMarkers,
  });

  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onClearMarkers;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      right: 16,
      bottom: 180,
      child: SafeArea(
        child: Column(
          children: [
            FloatingActionButton.small(
              heroTag: 'zoom_in',
              onPressed: onZoomIn,
              child: const Icon(Icons.add),
            ),
            const SizedBox(height: 10),
            FloatingActionButton.small(
              heroTag: 'zoom_out',
              onPressed: onZoomOut,
              child: const Icon(Icons.remove),
            ),
            const SizedBox(height: 10),
            FloatingActionButton.small(
              heroTag: 'clear_markers',
              onPressed: onClearMarkers,
              child: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
    );
  }
}
