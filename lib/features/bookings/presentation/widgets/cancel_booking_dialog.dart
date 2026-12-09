import 'package:flutter/material.dart';

import '../../../../core/format/time_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/booking.dart';

Future<bool> confirmCancelBooking(BuildContext context, Booking booking) =>
    showCancelBookingDialog(
      context,
      when: formatRange(booking.startTime, booking.endTime),
    );

Future<bool> showCancelBookingDialog(
  BuildContext context, {
  required String when,
  String? who,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final text = Theme.of(dialogContext).textTheme;
      return AlertDialog(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.core + 8),
        ),
        contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: AppColors.errorContainer,
                      shape: BoxShape.circle,
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(16),
                      child: Icon(
                        Icons.event_busy_outlined,
                        size: 30,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Cancel this booking?',
                  textAlign: TextAlign.center,
                  style: text.titleLarge?.copyWith(fontSize: 20),
                ),
                const SizedBox(height: 6),
                Text(
                  'The time will be free for other people to book.',
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.neutralContainer,
                    borderRadius: BorderRadius.circular(AppRadius.core),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Column(
                      children: [
                        if (who != null) ...[
                          Text(
                            who,
                            textAlign: TextAlign.center,
                            style: text.titleSmall,
                          ),
                          const SizedBox(height: 2),
                        ],
                        Text(
                          when,
                          textAlign: TextAlign.center,
                          style: text.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.error,
                  ),
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text('Cancel booking'),
                ),
                const SizedBox(height: 4),
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Keep it'),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return confirmed == true;
}
