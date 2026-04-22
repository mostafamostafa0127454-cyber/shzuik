import 'package:equatable/equatable.dart';

import '../../domain/entities/video_item.dart';

class ConverterState extends Equatable {
  final List<VideoItem> items;
  final String outputDirectory;
  final String? toastMessage;

  const ConverterState({
    this.items = const [],
    this.outputDirectory = '',
    this.toastMessage,
  });

  ConverterState copyWith({
    List<VideoItem>? items,
    String? outputDirectory,
    String? toastMessage,
  }) {
    return ConverterState(
      items: items ?? this.items,
      outputDirectory: outputDirectory ?? this.outputDirectory,
      toastMessage: toastMessage,
    );
  }

  @override
  List<Object?> get props => [items, outputDirectory, toastMessage];
}
