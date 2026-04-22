import '../entities/video_item.dart';

abstract class ConverterRepository {
  Future<List<VideoItem>> pickVideos();
  Future<String> getOutputDirectory();
  Future<void> saveOutputDirectory(String path);
  Stream<VideoItem> convertVideo(VideoItem item, String outputDir);
}
