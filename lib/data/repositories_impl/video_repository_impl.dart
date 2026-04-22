import '../../domain/entities/video_item.dart';
import '../../domain/repositories/video_repository.dart';
import '../datasources/ffmpeg_datasource.dart';
import 'package:path_provider/path_provider.dart';

class VideoRepositoryImpl implements VideoRepository {
  final FFmpegDatasource _datasource;

  VideoRepositoryImpl({FFmpegDatasource? datasource})
      : _datasource = datasource ?? FFmpegDatasource();

  @override
  Future<String> convertTo3gp(VideoItem video) async {
    final tempDir    = await getTemporaryDirectory();
    final outputPath = '${tempDir.path}/${DateTime.now().millisecondsSinceEpoch}.3gp';

    final success = await _datasource.convertTo3gp(
      inputPath:  video.sourcePath,
      outputPath: outputPath,
      onProgress: (_) {},
      onLog:      (_) {},
    );

    if (!success) {
      throw Exception('فشل تحويل الفيديو: ${video.sourcePath}');
    }
    return outputPath;
  }
}
