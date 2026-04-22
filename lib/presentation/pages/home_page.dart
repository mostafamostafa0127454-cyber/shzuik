import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/video_item.dart';
import '../bloc/converter_bloc.dart';
import '../bloc/converter_event.dart';
import '../widgets/video_item_card.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('YJ Converter'),
        centerTitle: true,
      ),
      body: BlocBuilder<ConverterBloc, ConverterState>(
        builder: (context, state) {
          return Column(
            children: [
              // ── Header with stats ────────────────────────────
              Container(
                color: AppColors.surface2,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Files',
                              style: TextStyle(
                                color: AppColors.txt2,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              '${state.items.length}',
                              style: const TextStyle(
                                color: AppColors.txt1,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        ElevatedButton.icon(
                          onPressed: () =>
                              context.read<ConverterBloc>().add(PickVideosEvent()),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Add'),
                        ),
                      ],
                    ),
                    const Gap(12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: state.items.isEmpty
                                ? null
                                : () => context
                                    .read<ConverterBloc>()
                                    .add(ConvertAllEvent()),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Convert All'),
                          ),
                        ),
                        const Gap(8),
                        OutlinedButton.icon(
                          onPressed: () => context
                              .read<ConverterBloc>()
                              .add(ClearDoneEvent()),
                          icon: const Icon(Icons.delete_rounded),
                          label: const Text('Clear Done'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ── Video list ───────────────────────────────────
              Expanded(
                child: state.items.isEmpty
                    ? Center(
                        child: Text(
                          'No videos selected',
                          style: TextStyle(
                            color: AppColors.txt2.withValues(alpha: 0.5),
                            fontSize: 14,
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: state.items.length,
                        itemBuilder: (context, idx) =>
                            VideoItemCard(item: state.items[idx]),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
