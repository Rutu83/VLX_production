import 'package:flutter/material.dart';

class FullScreenImageViewer extends StatelessWidget {
  const FullScreenImageViewer({
    super.key,
    required this.imageProvider,
    required this.heroTag,
  });

  final ImageProvider imageProvider;
  final String heroTag;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        // The back button is automatically added by Flutter
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        // The Hero widget with the same tag enables the transition animation
        child: Hero(
          tag: heroTag,
          child: InteractiveViewer(
            panEnabled: true, // Set it to false to prevent panning.
            minScale: 1.0,
            maxScale: 4.0,
            child: Image(
              image: imageProvider,
              // Show a loader while the image is loading (for network images)
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Center(
                  child: CircularProgressIndicator(
                    value: loadingProgress.expectedTotalBytes != null
                        ? loadingProgress.cumulativeBytesLoaded /
                            loadingProgress.expectedTotalBytes!
                        : null,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
