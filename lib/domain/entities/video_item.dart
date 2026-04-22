import 'package:equatable/equatable.dart';

enum ConvertStatus { queued, processing, done, error }

class VideoItem extends Equatable {
  final String id;

  /// المسار الأصلي للملف المُدخَل (MP4)
  final String sourcePath;

  /// اسم الملف الناتج بدون امتداد
  final String outputName;

  /// المسار النهائي للملف الناتج (يُملأ بعد اكتمال التحويل)
  final String? outputPath;

  final ConvertStatus status;
  final String size;
  final String duration;
  final double progress;
  final String? errorMessage;

  const VideoItem({
    required this.id,
    required this.sourcePath,
    required this.outputName,
    this.outputPath,
    this.status = ConvertStatus.queued,
    this.size = '--',
    this.duration = '--:--',
    this.progress = 0.0,
    this.errorMessage,
  });

  VideoItem copyWith({
    String? id,
    String? sourcePath,
    String? outputName,
    String? outputPath,
    ConvertStatus? status,
    String? size,
    String? duration,
    double? progress,
    String? errorMessage,
  }) {
    return VideoItem(
      id:           id           ?? this.id,
      sourcePath:   sourcePath   ?? this.sourcePath,
      outputName:   outputName   ?? this.outputName,
      outputPath:   outputPath   ?? this.outputPath,
      status:       status       ?? this.status,
      size:         size         ?? this.size,
      duration:     duration     ?? this.duration,
      progress:     progress     ?? this.progress,
      errorMessage: errorMessage,   // نقبل null صريحاً لمسح الخطأ
    );
  }

  @override
  List<Object?> get props => [
        id, sourcePath, outputName, outputPath,
        status, size, duration, progress, errorMessage,
      ];
}
