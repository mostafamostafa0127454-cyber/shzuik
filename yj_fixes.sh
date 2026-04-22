#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
#  YJ Converter — Complete Fix Script
#  Run from the root of your Flutter project:  bash yj_fixes.sh
# ══════════════════════════════════════════════════════════════

set -e
echo "✦ YJ Converter — Applying all fixes..."

# ─────────────────────────────────────────────────────────────
# 1. pubspec.yaml  — حذف video_compress، تثبيت إصدارات دقيقة
# ─────────────────────────────────────────────────────────────
cat <<'EOF' > pubspec.yaml
name: yj_converter
description: YJ Converter — MP4 to 3GP for legacy Android devices.
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: '>=3.4.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter

  # ── FFmpeg (full codec support, no video_compress) ──────────
  ffmpeg_kit_flutter_new_full: ^2.0.0

  # ── Core ────────────────────────────────────────────────────
  flutter_bloc: ^8.1.6
  equatable:    ^2.0.5
  path:         ^1.9.0
  path_provider: ^2.1.2
  file_picker:  ^8.0.0
  permission_handler: ^11.3.1
  shared_preferences: ^2.2.3

  # ── UI ──────────────────────────────────────────────────────
  google_fonts:    ^6.2.1
  gap:             ^3.0.1
  flutter_animate: ^4.5.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^4.0.0

flutter:
  uses-material-design: true
EOF
echo "  ✓ pubspec.yaml"

# ─────────────────────────────────────────────────────────────
# 2. android/app/build.gradle — compileSdk/targetSdk 35, NDK صحيح
# ─────────────────────────────────────────────────────────────
cat <<'EOF' > android/app/build.gradle
plugins {
    id "com.android.application"
    id "kotlin-android"
    id "dev.flutter.flutter-gradle-plugin"
}

android {
    namespace "com.youssefjaber.yj_converter"
    compileSdk 35

    defaultConfig {
        applicationId "com.youssefjaber.yj_converter"
        ndkVersion "26.1.10909125"
        minSdkVersion 24
        targetSdkVersion 35
        versionCode 1
        versionName "1.0.0"
        multiDexEnabled true
    }

    compileOptions {
        sourceCompatibility JavaVersion.VERSION_17
        targetCompatibility JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    buildTypes {
        release {
            signingConfig signingConfigs.debug
            shrinkResources false
            minifyEnabled false
        }
    }
}

flutter {
    source "../.."
}
EOF
echo "  ✓ android/app/build.gradle"

# ─────────────────────────────────────────────────────────────
# 3. lib/domain/entities/video_item.dart — Null Safety كامل
#    تحويل الحقول الاختيارية إلى required حيث ضروري
# ─────────────────────────────────────────────────────────────
cat <<'EOF' > lib/domain/entities/video_item.dart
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
EOF
echo "  ✓ lib/domain/entities/video_item.dart"

# ─────────────────────────────────────────────────────────────
# 4. lib/data/datasources/ffmpeg_datasource.dart
#    استبدال video_compress كلياً بـ ffmpeg_kit_flutter_new_full
#    + مسار مؤقت لتجنب امتلاء الذاكرة
# ─────────────────────────────────────────────────────────────
cat <<'EOF' > lib/data/datasources/ffmpeg_datasource.dart
import 'dart:async';
import 'dart:io';

import 'package:ffmpeg_kit_flutter_new_full/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_full/ffmpeg_kit_config.dart';
import 'package:ffmpeg_kit_flutter_new_full/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new_full/return_code.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// ════════════════════════════════════════════════════════════════════
///  FFmpegDatasource
///  يحوّل ملف MP4 إلى 3GP مُحسَّن لأجهزة itel/Android القديمة.
///  يستخدم مسار مؤقت (getTempDirectory) تجنباً لامتلاء الذاكرة.
/// ════════════════════════════════════════════════════════════════════
class FFmpegDatasource {
  /// [inputPath]  : مسار ملف MP4 المصدر
  /// [outputPath] : مسار الملف الناتج 3GP النهائي
  /// [onProgress] : callback بقيمة 0.0 → 1.0
  /// [onLog]      : callback لسجل FFmpeg
  ///
  /// يعيد true عند النجاح، false عند الفشل.
  Future<bool> convertTo3gp({
    required String inputPath,
    required String outputPath,
    required void Function(double) onProgress,
    required void Function(String) onLog,
  }) async {
    // ── 1. التحقق من الملف المدخَل ────────────────────────────
    final inputFile = File(inputPath);
    if (!await inputFile.exists()) {
      onLog('FFmpegDatasource: input not found — $inputPath');
      return false;
    }

    // ── 2. مسار مؤقت للعمل (يُمسح تلقائياً بعد النقل) ────────
    final tempDir    = await getTemporaryDirectory();
    final tempName   = 'yjc_${DateTime.now().millisecondsSinceEpoch}.3gp';
    final tempOutput = p.join(tempDir.path, tempName);

    // ── 3. الحصول على مدة الفيديو لحساب التقدم بدقة ──────────
    int? durationMs;
    try {
      final probe = await FFprobeKit.getMediaInformation(inputPath);
      final info  = probe.getMediaInformation();
      final dur   = info?.getDuration();
      if (dur != null && dur.isNotEmpty) {
        durationMs = (double.parse(dur) * 1000).toInt();
      }
    } catch (_) {
      // نتابع بدون مدة — التقدم يُقدَّر تقريبياً
    }

    // ── 4. إعداد callback التقدم ──────────────────────────────
    FFmpegKitConfig.enableStatisticsCallback((stats) {
      if (durationMs != null && durationMs! > 0) {
        final pct = (stats.getTime() / durationMs!).clamp(0.0, 1.0);
        onProgress(pct);
      }
    });

    FFmpegKitConfig.enableLogCallback((log) {
      onLog(log.getMessage());
    });

    // ── 5. أمر FFmpeg المُحسَّن لأجهزة itel/3G القديمة ────────
    //   -pix_fmt yuv420p  : يحل مشكلة codec غير المتوافق
    //   -preset ultrafast : أسرع تحويل ممكن
    //   qcif (176×144)    : المقاس القياسي لأجهزة 3GP
    final cmd = [
      '-y',                          // الكتابة فوق الملف الموجود
      '-i', '"$inputPath"',
      '-vcodec', 'h263',
      '-pix_fmt', 'yuv420p',
      '-s', 'qcif',
      '-r', '12',
      '-acodec', 'amr_nb',
      '-ar', '8000',
      '-ac', '1',
      '-ab', '12.2k',
      '-preset', 'ultrafast',
      '"$tempOutput"',
    ].join(' ');

    // ── 6. تنفيذ الأمر ────────────────────────────────────────
    final session    = await FFmpegKit.execute(cmd);
    final returnCode = await session.getReturnCode();

    if (!ReturnCode.isSuccess(returnCode)) {
      final logs = await session.getAllLogsAsString();
      onLog('FFmpeg failed: $logs');
      // تنظيف الملف المؤقت الفاشل
      final tmp = File(tempOutput);
      if (await tmp.exists()) await tmp.delete();
      return false;
    }

    // ── 7. نقل الملف من المسار المؤقت إلى المسار النهائي ─────
    try {
      final dest = File(outputPath);
      await dest.parent.create(recursive: true);
      if (await dest.exists()) await dest.delete();

      await File(tempOutput).copy(outputPath);
      await File(tempOutput).delete();     // حذف النسخة المؤقتة فوراً

      onProgress(1.0);
      onLog('FFmpegDatasource: done → $outputPath');
      return true;
    } catch (e) {
      onLog('FFmpegDatasource: move failed — $e');
      return false;
    }
  }

  /// تنظيف أي ملفات .3gp مؤقتة متبقية في مجلد temp
  Future<void> cleanTempFiles() async {
    try {
      final tempDir = await getTemporaryDirectory();
      final files   = tempDir.listSync();
      for (final f in files) {
        if (f is File && f.path.contains('yjc_') && f.path.endsWith('.3gp')) {
          await f.delete();
        }
      }
    } catch (_) {}
  }
}
EOF
echo "  ✓ lib/data/datasources/ffmpeg_datasource.dart"

# ─────────────────────────────────────────────────────────────
# 5. lib/data/repositories_impl/video_repository_impl.dart
#    نسخة واحدة نظيفة — حذف الكود المكرر
# ─────────────────────────────────────────────────────────────
cat <<'EOF' > lib/data/repositories_impl/video_repository_impl.dart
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
EOF
echo "  ✓ lib/data/repositories_impl/video_repository_impl.dart"

# ─────────────────────────────────────────────────────────────
# 6. lib/data/repositories_impl/converter_repository_impl.dart
#    استبدال VideoCompressDatasource بـ FFmpegDatasource
# ─────────────────────────────────────────────────────────────
cat <<'EOF' > lib/data/repositories_impl/converter_repository_impl.dart
import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/video_item.dart';
import '../../domain/repositories/converter_repository.dart';
import '../datasources/ffmpeg_datasource.dart';

class ConverterRepositoryImpl implements ConverterRepository {
  static const _outputDirKey = 'output_directory';
  static const _mediaScannerChannel =
      MethodChannel('yj_converter/media_scanner');

  final FFmpegDatasource _ffmpeg;

  ConverterRepositoryImpl({FFmpegDatasource? ffmpeg})
      : _ffmpeg = ffmpeg ?? FFmpegDatasource();

  // ── Pick ────────────────────────────────────────────────────
  @override
  Future<List<VideoItem>> pickVideos() async {
    final result = await FilePicker.platform.pickFiles(
      type:          FileType.video,
      allowMultiple: true,
    );
    if (result == null || result.files.isEmpty) return [];

    return result.files.map((f) {
      final sizeMb =
          ((f.size) / (1024 * 1024)).toStringAsFixed(1);
      return VideoItem(
        id:         '${f.name}_${DateTime.now().microsecondsSinceEpoch}',
        sourcePath: f.path ?? '',
        outputName: p.basenameWithoutExtension(f.name),
        size:       '$sizeMb MB',
        duration:   '--:--',
        status:     ConvertStatus.queued,
      );
    }).toList();
  }

  // ── Output directory ────────────────────────────────────────
  @override
  Future<String> getOutputDirectory() async {
    final prefs     = await SharedPreferences.getInstance();
    final savedPath = prefs.getString(_outputDirKey);

    if (savedPath != null && savedPath.isNotEmpty) {
      final dir = Directory(savedPath);
      if (!await dir.exists()) await dir.create(recursive: true);
      return dir.path;
    }

    final Directory dir;
    if (Platform.isAndroid) {
      dir = Directory('/storage/emulated/0/Download/YJ_Converter');
    } else {
      final docs = await getApplicationDocumentsDirectory();
      dir = Directory('${docs.path}/YJ_Converter');
    }
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir.path;
  }

  @override
  Future<void> saveOutputDirectory(String path) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_outputDirKey, path);
    final dir = Directory(path);
    if (!await dir.exists()) await dir.create(recursive: true);
  }

  // ── Media scanner ───────────────────────────────────────────
  Future<void> _scanMedia(String outputPath) async {
    if (!Platform.isAndroid) return;
    try {
      await _mediaScannerChannel
          .invokeMethod('scanFile', {'path': outputPath});
    } catch (_) {}
  }

  // ── Convert stream ──────────────────────────────────────────
  @override
  Stream<VideoItem> convertVideo(VideoItem item, String outputDir) {
    final controller = StreamController<VideoItem>();

    Future<void> run() async {
      controller.add(item.copyWith(
        status:   ConvertStatus.processing,
        progress: 0.0,
      ));

      // مسار الملف الناتج النهائي
      final finalPath = p.join(outputDir, '${item.outputName}.3gp');
      final outputFile = File(finalPath);
      if (await outputFile.exists()) await outputFile.delete();

      final success = await _ffmpeg.convertTo3gp(
        inputPath:  item.sourcePath,
        outputPath: finalPath,
        onProgress: (prog) {
          controller.add(item.copyWith(
            status:   ConvertStatus.processing,
            progress: prog,
          ));
        },
        onLog: (_) {},
      );

      if (success) {
        await _scanMedia(finalPath);
        controller.add(item.copyWith(
          status:     ConvertStatus.done,
          progress:   1.0,
          outputPath: finalPath,
        ));
      } else {
        controller.add(item.copyWith(
          status:       ConvertStatus.error,
          errorMessage: 'فشل التحويل · تحقق من صلاحيات الملف أو صحة التنسيق',
        ));
      }
    }

    run()
        .catchError((e) {
          controller.add(item.copyWith(
            status:       ConvertStatus.error,
            errorMessage: e.toString(),
          ));
        })
        .whenComplete(controller.close);

    return controller.stream;
  }
}
EOF
echo "  ✓ lib/data/repositories_impl/converter_repository_impl.dart"

# ─────────────────────────────────────────────────────────────
# 7. lib/presentation/bloc/converter_bloc.dart
#    حذف استيراد video_compress + استدعاء cleanTempFiles
# ─────────────────────────────────────────────────────────────
cat <<'EOF' > lib/presentation/bloc/converter_bloc.dart
import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/datasources/ffmpeg_datasource.dart';
import '../../domain/entities/video_item.dart';
import '../../domain/repositories/converter_repository.dart';
import '../../domain/usecases/convert_video_usecase.dart';
import '../../domain/usecases/pick_videos_usecase.dart';
import 'converter_event.dart';
import 'converter_state.dart';

const int _maxParallel = 1; // تسلسلي لتتابع المراحل

class ConverterBloc extends Bloc<ConverterEvent, ConverterState> {
  final PickVideosUseCase  pickVideos;
  final ConvertVideoUseCase convertVideo;
  final ConverterRepository repository;
  final FFmpegDatasource    _ffmpeg;

  String? _outputDir;
  final Map<String, StreamSubscription<VideoItem>> _subs = {};

  ConverterBloc({
    required this.pickVideos,
    required this.convertVideo,
    required this.repository,
    FFmpegDatasource? ffmpeg,
  })  : _ffmpeg = ffmpeg ?? FFmpegDatasource(),
        super(const ConverterState()) {
    on<PickVideosEvent>(_onPick);
    on<ConvertAllEvent>(_onConvertAll);
    on<LoadOutputDirectoryEvent>(_onLoadOutputDirectory);
    on<SelectOutputDirectoryEvent>(_onSelectOutputDirectory);
    on<RetryItemEvent>(_onRetry);
    on<RemoveItemEvent>(_onRemove);
    on<RenameItemEvent>(_onRename);
    on<ClearDoneEvent>(_onClearDone);
    on<ItemProgressEvent>(_onItemProgress);
  }

  Future<void> _ensureOutputDir() async {
    _outputDir ??= await repository.getOutputDirectory();
  }

  Future<void> _onPick(
    PickVideosEvent event,
    Emitter<ConverterState> emit,
  ) async {
    final picked = await pickVideos();
    if (picked.isEmpty) return;

    final offset   = state.items.length;
    final numbered = picked.asMap().entries.map((entry) {
      final index = offset + entry.key + 1;
      return entry.value.copyWith(outputName: 'video_$index');
    }).toList();

    emit(state.copyWith(
      items:        [...state.items, ...numbered],
      toastMessage: '✦ تمت إضافة ${numbered.length} فيديو',
    ));
  }

  Future<void> _onLoadOutputDirectory(
    LoadOutputDirectoryEvent event,
    Emitter<ConverterState> emit,
  ) async {
    final dir = await repository.getOutputDirectory();
    _outputDir = dir;
    emit(state.copyWith(outputDirectory: dir));
  }

  Future<void> _onSelectOutputDirectory(
    SelectOutputDirectoryEvent event,
    Emitter<ConverterState> emit,
  ) async {
    await repository.saveOutputDirectory(event.outputPath);
    _outputDir = event.outputPath;
    emit(state.copyWith(
      outputDirectory: event.outputPath,
      toastMessage:    '✦ تم حفظ مجلد الإخراج',
    ));
  }

  void _onConvertAll(ConvertAllEvent event, Emitter<ConverterState> emit) {
    _triggerQueue();
  }

  void _onRetry(RetryItemEvent event, Emitter<ConverterState> emit) {
    final items = state.items.map((i) {
      if (i.id == event.itemId) {
        return i.copyWith(status: ConvertStatus.queued, progress: 0.0);
      }
      return i;
    }).toList();
    emit(state.copyWith(items: items));
    _triggerQueue();
  }

  void _onRemove(RemoveItemEvent event, Emitter<ConverterState> emit) {
    _subs[event.itemId]?.cancel();
    _subs.remove(event.itemId);
    final items = state.items.where((i) => i.id != event.itemId).toList();
    emit(state.copyWith(items: items));
  }

  void _onRename(RenameItemEvent event, Emitter<ConverterState> emit) {
    final items = state.items.map((i) {
      if (i.id == event.itemId) return i.copyWith(outputName: event.newName);
      return i;
    }).toList();
    emit(state.copyWith(items: items));
  }

  void _onClearDone(ClearDoneEvent event, Emitter<ConverterState> emit) {
    final items =
        state.items.where((i) => i.status != ConvertStatus.done).toList();
    emit(state.copyWith(items: items));
  }

  void _onItemProgress(
    ItemProgressEvent event,
    Emitter<ConverterState> emit,
  ) {
    final items = state.items.map((i) {
      return i.id == event.item.id ? event.item : i;
    }).toList();
    emit(state.copyWith(items: items));
  }

  void _triggerQueue() {
    final active = state.items
        .where((i) => i.status == ConvertStatus.processing)
        .length;
    final queued = state.items
        .where((i) => i.status == ConvertStatus.queued)
        .toList();
    final slots = _maxParallel - active;
    for (var i = 0; i < slots && i < queued.length; i++) {
      _startConvert(queued[i]);
    }
  }

  void _startConvert(VideoItem item) {
    _ensureOutputDir().then((_) {
      final stream = convertVideo(item, _outputDir!);
      _subs[item.id] = stream.listen(
        (updated) => add(ItemProgressEvent(updated)),
        onDone: () {
          _subs.remove(item.id);
          _triggerQueue();
          _cleanupWhenIdle();
        },
      );
    });
  }

  /// حذف ملفات temp المتبقية عند انتهاء كل العمليات
  void _cleanupWhenIdle() {
    final active = state.items
        .where((i) => i.status == ConvertStatus.processing)
        .length;
    final queued = state.items
        .where((i) => i.status == ConvertStatus.queued)
        .length;
    if (active == 0 && queued == 0) {
      _ffmpeg.cleanTempFiles(); // بدلاً من VideoCompress.deleteAllCache()
    }
  }

  @override
  Future<void> close() {
    for (final sub in _subs.values) {
      sub.cancel();
    }
    return super.close();
  }
}
EOF
echo "  ✓ lib/presentation/bloc/converter_bloc.dart"

# ─────────────────────────────────────────────────────────────
# 8. lib/presentation/widgets/video_item_card.dart
#    إصلاح Null Safety: size/duration/outputName كلها non-null الآن
# ─────────────────────────────────────────────────────────────
cat <<'EOF' > lib/presentation/widgets/video_item_card.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/video_item.dart';
import '../bloc/converter_bloc.dart';
import '../bloc/converter_event.dart';

class VideoItemCard extends StatelessWidget {
  final VideoItem item;
  const VideoItemCard({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color:        AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border:       Border.all(color: _borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _StatusIcon(status: item.status),
                const Gap(10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.outputName,          // non-null بعد الإصلاح
                        style: const TextStyle(
                          color:      AppColors.txt1,
                          fontWeight: FontWeight.w600,
                          fontSize:   13,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${item.size} · ${item.duration}', // non-null
                        style: const TextStyle(
                          color:    AppColors.txt2,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                _ActionButton(item: item),
              ],
            ),

            // ── شريط التقدم (processing فقط) ──────────────
            if (item.status == ConvertStatus.processing) ...[
              const Gap(10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value:           item.progress,
                  backgroundColor: AppColors.surface2,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.aqua,
                  ),
                  minHeight: 4,
                ),
              ),
              const Gap(4),
              Text(
                '${(item.progress * 100).toInt()}%',
                style: const TextStyle(
                  color: AppColors.aquaDim, fontSize: 10,
                ),
              ),
            ],

            // ── رسالة الخطأ ────────────────────────────────
            if (item.status == ConvertStatus.error &&
                item.errorMessage != null) ...[
              const Gap(8),
              Text(
                item.errorMessage!,               // safe: فحصنا != null
                style: const TextStyle(
                  color: AppColors.error, fontSize: 11,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color get _borderColor {
    switch (item.status) {
      case ConvertStatus.processing:
        return AppColors.aqua.withValues(alpha: 0.3);
      case ConvertStatus.done:
        return AppColors.success.withValues(alpha: 0.3);
      case ConvertStatus.error:
        return AppColors.error.withValues(alpha: 0.3);
      case ConvertStatus.queued:
        return AppColors.border;
    }
  }
}

// ── Status icon ─────────────────────────────────────────────
class _StatusIcon extends StatelessWidget {
  final ConvertStatus status;
  const _StatusIcon({required this.status});

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color) = switch (status) {
      ConvertStatus.queued     => (Icons.schedule_rounded,      AppColors.txt2),
      ConvertStatus.processing => (Icons.sync_rounded,          AppColors.aqua),
      ConvertStatus.done       => (Icons.check_circle_rounded,  AppColors.success),
      ConvertStatus.error      => (Icons.error_rounded,         AppColors.error),
    };
    return Icon(icon, color: color, size: 22);
  }
}

// ── Action button ────────────────────────────────────────────
class _ActionButton extends StatelessWidget {
  final VideoItem item;
  const _ActionButton({required this.item});

  @override
  Widget build(BuildContext context) {
    if (item.status == ConvertStatus.error) {
      return IconButton(
        onPressed: () =>
            context.read<ConverterBloc>().add(RetryItemEvent(item.id)),
        icon: const Icon(Icons.refresh_rounded,
            color: AppColors.warn, size: 20),
        tooltip: 'إعادة المحاولة',
      );
    }
    return IconButton(
      onPressed: () =>
          context.read<ConverterBloc>().add(RemoveItemEvent(item.id)),
      icon: const Icon(Icons.close_rounded,
          color: AppColors.txt3, size: 20),
      tooltip: 'حذف',
    );
  }
}
EOF
echo "  ✓ lib/presentation/widgets/video_item_card.dart"

# ─────────────────────────────────────────────────────────────
# 9. lib/main.dart — Clean Architecture + BlocProvider صحيح
# ─────────────────────────────────────────────────────────────
cat <<'EOF' > lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/theme/app_theme.dart';
import 'data/datasources/ffmpeg_datasource.dart';
import 'data/repositories_impl/converter_repository_impl.dart';
import 'domain/usecases/convert_video_usecase.dart';
import 'domain/usecases/pick_videos_usecase.dart';
import 'presentation/bloc/converter_bloc.dart';
import 'presentation/bloc/converter_event.dart';
import 'presentation/pages/home_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const YJConverterApp());
}

class YJConverterApp extends StatelessWidget {
  const YJConverterApp({super.key});

  @override
  Widget build(BuildContext context) {
    // ── Dependency injection (manual, no get_it needed) ──────
    final ffmpeg     = FFmpegDatasource();
    final repository = ConverterRepositoryImpl(ffmpeg: ffmpeg);

    return BlocProvider<ConverterBloc>(
      create: (_) => ConverterBloc(
        pickVideos:   PickVideosUseCase(repository),
        convertVideo: ConvertVideoUseCase(repository),
        repository:   repository,
        ffmpeg:       ffmpeg,
      )..add(LoadOutputDirectoryEvent()),   // تحميل مسار الإخراج عند البدء
      child: MaterialApp(
        title:        'YJ Converter',
        debugShowCheckedModeBanner: false,
        theme:        AppTheme.dark(),
        home:         const HomePage(),
      ),
    );
  }
}
EOF
echo "  ✓ lib/main.dart"

# ─────────────────────────────────────────────────────────────
# تم — تلميح ختامي
# ─────────────────────────────────────────────────────────────
echo ""
echo "══════════════════════════════════════════════════════"
echo "  ✦ جميع الملفات جاهزة. نفّذ الآن:"
echo ""
echo "  flutter clean"
echo "  flutter pub get"
echo "  flutter run"
echo "══════════════════════════════════════════════════════"
