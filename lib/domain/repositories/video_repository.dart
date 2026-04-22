import '../entities/video_item.dart';

abstract class VideoRepository {
  Future<String> convertTo3gp(VideoItem video);
}
