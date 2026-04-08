import 'package:flutter/material.dart';
import 'map_search_bar.dart';

class MapTopPanel extends StatelessWidget {
  const MapTopPanel({
    super.key,
    required this.searchController,
    required this.isSearching,
    required this.isGettingLocation,
    required this.onSearch,
    required this.onClearSearch,
    required this.onCurrentLocation,
  });

  final TextEditingController searchController;
  final bool isSearching;
  final bool isGettingLocation;
  final VoidCallback onSearch;
  final VoidCallback onClearSearch;
  final VoidCallback onCurrentLocation;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 12,
      left: 16,
      right: 16,
      child: SafeArea(
        child: Column(
          children: [
            MapSearchBar(
              controller: searchController,
              isSearching: isSearching,
              onSearch: onSearch,
              onClear: onClearSearch,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: isSearching ? null : onSearch,
                    icon: const Icon(Icons.travel_explore),
                    label: const Text('Search'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isGettingLocation ? null : onCurrentLocation,
                    icon: isGettingLocation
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
}
