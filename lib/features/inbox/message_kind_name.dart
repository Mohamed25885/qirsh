import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart' show BuildContext;

import '../../domain/message_reader.dart';

/// What a Bank Message was about, in words.
String messageKindName(BuildContext context, MessageKind kind) =>
    context.tr(switch (kind) {
      MessageKind.withdrawal ||
      MessageKind.transferIn ||
      MessageKind.transferOut => 'messageKind.${kind.name}',
      _ => 'kind.${kind.name}',
    });
