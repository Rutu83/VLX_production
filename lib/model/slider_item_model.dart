// lib/model/slider_item_model.dart

class SliderItem {
  final int id;
  final String imagePath;
  final String? videoUrl; // Nullable to handle items without video

  SliderItem({
    required this.id,
    required this.imagePath,
    this.videoUrl,
  });

  factory SliderItem.fromJson(Map<String, dynamic> json) {
    return SliderItem(
      id: json['id'],
      imagePath: json['image_path'],
      videoUrl: json['video_url'],
    );
  }
}
