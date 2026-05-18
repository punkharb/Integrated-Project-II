import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Full-screen photo viewer with pinch-to-zoom and horizontal swipe between
/// multiple photos. Used by both the repair details screen (post photo
/// gallery) and the chat detail screen (single image bubble).
///
/// Open via:
/// ```dart
/// Navigator.of(context).push(MaterialPageRoute(
///   builder: (_) => PhotoViewer(photos: [url]),
///   fullscreenDialog: true,
/// ));
/// ```
class PhotoViewer extends StatelessWidget {
  const PhotoViewer({super.key, required this.photos, this.initialIndex = 0});

  final List<String> photos;
  final int initialIndex;

  @override
  Widget build(BuildContext context) {
    final controller = PageController(initialPage: initialIndex);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: controller,
            itemCount: photos.length,
            itemBuilder: (_, i) {
              return InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: Center(
                  child: CachedNetworkImage(
                    imageUrl: photos[i],
                    fit: BoxFit.contain,
                  ),
                ),
              );
            },
          ),
          Positioned(
            top: 0,
            right: 0,
            child: SafeArea(
              child: Semantics(
                button: true,
                label: 'Close photo viewer',
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
