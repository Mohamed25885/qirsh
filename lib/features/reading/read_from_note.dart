import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/motion/page_route.dart';
import '../../core/widgets/info_banner.dart';
import '../../data/providers.dart';

/// The photo a receipt was read from; null once it is settled, and for an Entry
/// that never was one.
final receiptPhotoProvider = FutureProvider.autoDispose
    .family<Uint8List?, String>(
      (ref, id) => ref.watch(readingJobsRepositoryProvider).photoOf(id),
    );

/// Says that a form was filled from a receipt, and shows its photo to compare
/// (ADR 0031). Nothing for any other Entry.
class ReadFromNote extends ConsumerWidget {
  const ReadFromNote(this.id, {super.key, required this.text});

  /// The Reading Job's id, which is its Entry's too.
  final String id;
  final String text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = ref.watch(receiptPhotoProvider(id)).value;
    if (photo == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoBanner(icon: Icons.document_scanner_outlined, text: text),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            key: const Key('seePhoto'),
            onPressed: () => Navigator.of(
              context,
            ).push(MotionPageRoute<void>(builder: (_) => _PhotoScreen(photo))),
            child: Text(context.tr('scan.seePhoto')),
          ),
        ),
      ],
    );
  }
}

class _PhotoScreen extends StatelessWidget {
  const _PhotoScreen(this.photo);

  final Uint8List photo;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.tr('scan.photo'))),
    body: SizedBox.expand(
      child: InteractiveViewer(
        maxScale: 6,
        child: Image.memory(
          photo,
          semanticLabel: context.tr('scan.photo'),
          errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
        ),
      ),
    ),
  );
}
