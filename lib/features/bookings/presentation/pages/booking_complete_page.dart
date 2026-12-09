import 'package:flutter/material.dart';

import '../../../../core/format/time_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../rooms/domain/entities/room.dart';
import 'payment_page.dart';

class BookingCompletePage extends StatelessWidget {
  const BookingCompletePage({
    super.key,
    required this.room,
    required this.start,
    required this.slotCount,
    this.receipt,
  });

  final Room room;
  final DateTime start;
  final int slotCount;

  final PaymentReceipt? receipt;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final end = start.add(Duration(minutes: 30 * slotCount));
    final paid = receipt;
    return AppScaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 40, 16, 24),
          children: [
            Center(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: const Padding(
                  padding: EdgeInsets.all(24),
                  child: Icon(
                    Icons.check_rounded,
                    size: 64,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              paid == null ? 'Booking confirmed' : 'Payment successful',
              textAlign: TextAlign.center,
              style: text.headlineMedium?.copyWith(fontSize: 26),
            ),
            const SizedBox(height: 8),
            Text(
              paid == null
                  ? 'Your room is reserved.'
                  : 'Your room is booked and paid.',
              textAlign: TextAlign.center,
              style: text.bodyLarge?.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 28),
            AppCard(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  _Line(label: 'Room', value: room.name),
                  _Line(label: 'When', value: formatRange(start, end)),
                  _Line(label: 'Duration', value: durationLabel(slotCount)),
                  if (paid != null) ...[
                    const Divider(height: 24),
                    _Line(label: 'Paid', value: paid.totalLabel, strong: true),
                    _Line(label: 'Card', value: '•••• ${paid.last4}'),
                    _Line(label: 'Reference', value: paid.reference),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value, this.strong = false});

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: t.bodyMedium?.copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: strong
                  ? t.titleMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    )
                  : t.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
