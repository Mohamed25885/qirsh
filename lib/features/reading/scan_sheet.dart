import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/receipt_photos.dart';
import '../../core/widgets/qirsh_sheet.dart';
import '../../core/widgets/snackbars.dart';
import 'reading_queue.dart';

/// "Scan a receipt": Camera or Gallery (canvas `ScanSheet`). The photo joins
/// the reading queue, and the user carries on.
Future<void> showScanSheet(BuildContext context, WidgetRef ref) async {
  // Taken before the camera opens: the screen may be gone when it closes.
  final messenger = ScaffoldMessenger.of(context);
  final photos = ref.read(receiptPhotosProvider);
  final queue = ref.read(readingQueueProvider);
  final from = await showQirshSheet<Future<Uint8List?> Function()>(
    context,
    title: context.tr('scan.title'),
    builder: (_) => _ScanSheet(photos),
  );
  if (from == null) return;
  try {
    final photo = await from();
    if (photo == null) return;
    await queue.add(photo);
    showInfoSnackbar(messenger, tr('scan.added'));
  } on Object catch (e) {
    // The camera may be refused, or the photo unreadable.
    debugPrint('Getting a receipt photo failed: ${e.runtimeType}');
    showInfoSnackbar(messenger, tr('scan.failed'));
  }
}

class _ScanSheet extends StatelessWidget {
  const _ScanSheet(this.photos);

  final ReceiptPhotos photos;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                _Source(
                  key: const Key('scan.camera'),
                  icon: Icons.photo_camera_outlined,
                  title: context.tr('scan.camera'),
                  subtitle: context.tr('scan.cameraSub'),
                  onTap: () => Navigator.pop(context, photos.take),
                ),
                _Source(
                  key: const Key('scan.gallery'),
                  icon: Icons.image_outlined,
                  title: context.tr('scan.gallery'),
                  subtitle: context.tr('scan.gallerySub'),
                  onTap: () => Navigator.pop(context, photos.pick),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            context.tr('scan.note'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall!.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _Source extends StatelessWidget {
  const _Source({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Semantics(
        button: true,
        child: Material(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(24),
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
              child: Column(
                children: [
                  Icon(icon, size: 28, color: theme.colorScheme.primary),
                  const SizedBox(height: 10),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium!.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall!.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
