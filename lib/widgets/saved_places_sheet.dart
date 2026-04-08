import 'package:flutter/material.dart';
import '../models/saved_place.dart';

class SavedPlacesSheet extends StatelessWidget {
  const SavedPlacesSheet({
    super.key,
    required this.savedPlaces,
    required this.onClearAll,
    required this.onSelectPlace,
  });

  final List<SavedPlace> savedPlaces;
  final VoidCallback onClearAll;
  final ValueChanged<SavedPlace> onSelectPlace;

  @override
  Widget build(BuildContext context) {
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
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
                TextButton(
                  onPressed: savedPlaces.isEmpty ? null : onClearAll,
                  child: const Text('Clear All'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: savedPlaces.isEmpty
                  ? const Center(child: Text('No saved places yet'))
                  : ListView.separated(
                      itemCount: savedPlaces.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final place = savedPlaces[index];
                        return Card(
                          elevation: 0,
                          color: const Color(0xFFF7F2F1),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: ListTile(
                            leading: const CircleAvatar(child: Icon(Icons.place)),
                            title: Text(place.title),
                            subtitle: Text(
                              place.address,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                            onTap: () => onSelectPlace(place),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
