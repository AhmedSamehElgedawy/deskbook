import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/format/time_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/deskbook_loader.dart';
import '../../../bookings/domain/entities/booking.dart';
import '../../../bookings/presentation/booking_labels.dart';
import '../../../bookings/presentation/cubit/my_bookings_state.dart';
import '../../../bookings/presentation/widgets/cancel_booking_dialog.dart';
import '../../../bookings/presentation/widgets/booking_status_pill.dart';
import '../../../rooms/presentation/widgets/message_view.dart';
import '../cubit/owner_bookings_cubit.dart';

class OwnerBookingsPage extends StatelessWidget {
  const OwnerBookingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OwnerBookingsCubit>();
    return BlocConsumer<OwnerBookingsCubit, MyBookingsState>(
      listenWhen: (_, current) => current.actionError != null,
      listener: (context, state) =>
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.actionError!))),
      builder: (context, state) {
        switch (state.status) {
          case MyBookingsStatus.loading:
            return const LoadingView(message: 'Loading bookings');
          case MyBookingsStatus.failure:
            return MessageView(
              icon: Icons.cloud_off,
              message: state.errorMessage ?? 'Something went wrong',
              actionLabel: 'Retry',
              onAction: cubit.load,
            );
          case MyBookingsStatus.success:
            if (state.bookings.isEmpty) {
              return const MessageView(
                icon: Icons.event_available_outlined,
                message: 'No bookings for your offices yet.',
              );
            }
            return RefreshIndicator(
              onRefresh: () => cubit.load(forceServer: true),
              child: ListView.builder(
                padding: const EdgeInsets.only(top: 4, bottom: 16),
                itemCount: state.bookings.length,
                itemBuilder: (context, index) => _OwnerBookingTile(
                  booking: state.bookings[index],
                  state: state,
                ),
              ),
            );
        }
      },
    );
  }
}

class _OwnerBookingTile extends StatelessWidget {
  const _OwnerBookingTile({required this.booking, required this.state});

  final Booking booking;
  final MyBookingsState state;

  Future<void> _confirmCancel(BuildContext context) async {
    final cubit = context.read<OwnerBookingsCubit>();
    final confirmed = await showCancelBookingDialog(
      context,
      who: bookerLabel(booking.userId),
      when: formatRange(booking.startTime, booking.endTime),
    );
    if (confirmed) cubit.cancel(booking);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OwnerBookingsCubit>();
    final text = Theme.of(context).textTheme;
    final cancelling = state.cancellingId == booking.id;
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  state.roomName(booking.roomId),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleLarge?.copyWith(fontSize: 18),
                ),
                const SizedBox(height: 2),
                Text(
                  formatRange(booking.startTime, booking.endTime),
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  bookerLabel(booking.userId),
                  style: text.bodySmall?.copyWith(color: AppColors.tertiary),
                ),
                const SizedBox(height: 8),
                BookingStatusPill(bookingStatusLabel(booking)),
              ],
            ),
          ),
          if (cancelling)
            const Padding(
              padding: EdgeInsets.all(12),
              child: ButtonSpinner(color: AppColors.primaryBright),
            )
          else if (cubit.canCancel(booking))
            FilledButton.tonal(
              style: FilledButton.styleFrom(
                minimumSize: const Size(96, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.core),
                ),
              ),
              onPressed: () => _confirmCancel(context),
              child: const Text('Cancel'),
            ),
        ],
      ),
    );
  }
}
