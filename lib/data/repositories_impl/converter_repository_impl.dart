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
