import 'package:flutter/material.dart';

import '../../../../core/widgets/app_widgets.dart';

class BookingStatusPill extends StatelessWidget {
  const BookingStatusPill(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => StatusPill(
    label,
    kind: switch (label) {
      'Confirmed' => PillKind.success,
      'Cancelled' => PillKind.danger,
      _ => PillKind.neutral,
    },
  );
}
