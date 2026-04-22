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
