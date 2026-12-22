import 'dart:ui' show ImageByteFormat, PictureRecorder;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/backup_crypto.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/snackbars.dart';
import 'backup_providers.dart';

/// The Recovery Code as a QR code and as text (canvas RecoveryCode). "I've
/// saved it" pops true; leaving any other way pops null.
class RecoveryCodeScreen extends ConsumerWidget {
  const RecoveryCodeScreen({super.key, required this.code});

  final String code;

  QrPainter get _qr => QrPainter(
    data: BackupCrypto.formatCode(code),
    version: QrVersions.auto,
    errorCorrectionLevel: QrErrorCorrectLevel.M,
    gapless: true,
  );

  /// The QR code, black on white with the quiet edge scanners need, whatever
  /// the theme.
  Future<Uint8List> _png() async {
    const size = 720.0, edge = 72.0;
    final code = await _qr.toImage(size);
    final recorder = PictureRecorder();
    Canvas(recorder)
      ..drawColor(Colors.white, BlendMode.src)
      ..drawImage(code, const Offset(edge, edge), Paint());
    final side = (size + 2 * edge).toInt();
    final image = await recorder.endRecording().toImage(side, side);
    final data = await image.toByteData(format: ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final shown = BackupCrypto.formatCode(code);
    final amber = theme.colorScheme.error;
    return Scaffold(
      appBar: AppBar(
        leading: const CloseButton(),
        title: Text(context.tr('yourRecoveryCode')),
      ),
      // Down here, so "Copied" shows above it instead of over it.
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: PillButton(
            label: context.tr('savedIt'),
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        children: [
          Text(
            context.tr('recoveryCodeIntro'),
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          Center(
            child: Semantics(
              label: context.tr('recoveryQr'),
              image: true,
              child: Container(
                width: 220,
                height: 220,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: CustomPaint(painter: _qr),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            '${shown.substring(0, 14)}\n${shown.substring(15)}',
            key: const Key('recoveryCode'),
            textAlign: TextAlign.center,
            textDirection: TextDirection.ltr,
            semanticsLabel: shown,
            style: theme.textTheme.titleLarge!.copyWith(
              fontSize: 20,
              height: 1.6,
              letterSpacing: 1.5,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              PillButton(
                compact: true,
                kind: PillKind.outlined,
                icon: Icons.image_outlined,
                label: context.tr('saveAsImage'),
                onPressed: () => saveOrShowError(context, () async {
                  final files = ref.read(phoneFilesProvider);
                  final messenger = ScaffoldMessenger.of(context);
                  final saved = context.tr('saved');
                  if (await files.save(
                    'qirsh-recovery-code.png',
                    await _png(),
                    'image/png',
                  )) {
                    showInfoSnackbar(messenger, saved);
                  }
                }),
              ),
              PillButton(
                compact: true,
                kind: PillKind.outlined,
                label: context.tr('copy'),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final copied = context.tr('copied');
                  await Clipboard.setData(ClipboardData(text: shown));
                  showInfoSnackbar(messenger, copied);
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, size: 20, color: amber),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    context.tr('loseBothWarning'),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
