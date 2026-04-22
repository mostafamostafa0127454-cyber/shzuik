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
