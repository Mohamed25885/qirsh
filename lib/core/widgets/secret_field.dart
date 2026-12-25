import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

/// A Passphrase or Recovery Code field: hidden, with an eye to show it, and
/// amber with [error].
class SecretField extends StatefulWidget {
  const SecretField({
    super.key,
    required this.controller,
    this.error = false,
    this.hidden = true,
    this.enabled = true,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final bool error;

  /// A Recovery Code is shown as it is typed: it is copied from paper.
  final bool hidden;
  final bool enabled;
  final VoidCallback? onSubmitted;

  @override
  State<SecretField> createState() => _SecretFieldState();
}

class _SecretFieldState extends State<SecretField> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    final amber = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: Theme.of(context).colorScheme.error,
        width: 2,
      ),
    );
    return TextField(
      controller: widget.controller,
      enabled: widget.enabled,
      obscureText: widget.hidden && !_shown,
      // The keyboard must not learn or fix a secret.
      autocorrect: false,
      // A Recovery Code reads left to right in Arabic too.
      textDirection: widget.hidden ? null : TextDirection.ltr,
      enableSuggestions: false,
      textCapitalization: widget.hidden
          ? TextCapitalization.none
          : TextCapitalization.characters,
      onSubmitted: (_) => widget.onSubmitted?.call(),
      decoration: InputDecoration(
        enabledBorder: widget.error ? amber : null,
        focusedBorder: widget.error ? amber : null,
        suffixIcon: widget.hidden
            ? IconButton(
                tooltip: context.tr(
                  _shown ? 'hidePassphrase' : 'showPassphrase',
                ),
                icon: Icon(
                  _shown
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: () => setState(() => _shown = !_shown),
              )
            : null,
      ),
    );
  }
}
