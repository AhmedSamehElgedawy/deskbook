import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/format/time_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/deskbook_loader.dart';
import '../../../rooms/presentation/widgets/message_view.dart';
import '../../domain/entities/booking.dart';
import '../cubit/my_bookings_cubit.dart';
import '../cubit/my_bookings_state.dart';
import '../widgets/booking_status_pill.dart';
import '../widgets/cancel_booking_dialog.dart';
import 'booking_details_page.dart';

class MyBookingsPage extends StatelessWidget {
  const MyBookingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MyBookingsCubit>();
    return BlocConsumer<MyBookingsCubit, MyBookingsState>(
      listenWhen: (_, current) => current.actionError != null,
      listener: (context, state) =>
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.actionError!))),
      builder: (context, state) {
        switch (state.status) {
          case MyBookingsStatus.loading:
            return const LoadingView(message: 'Loading your bookings');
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
                message: 'No bookings yet. Pick a room and book a time.',
              );
            }
            return RefreshIndicator(
              onRefresh: cubit.load,
              child: ListView.builder(
                padding: const EdgeInsets.only(top: 4, bottom: 16),
                itemCount: state.bookings.length,
                itemBuilder: (context, index) =>
                    _BookingTile(booking: state.bookings[index], state: state),
              ),
            );
        }
      },
    );
  }
}

class _BookingTile extends StatelessWidget {
  const _BookingTile({required this.booking, required this.state});

  final Booking booking;
  final MyBookingsState state;

  Future<void> _confirmCancel(BuildContext context) async {
    final cubit = context.read<MyBookingsCubit>();
    if (await confirmCancelBooking(context, booking)) cubit.cancel(booking);
  }

  void _openDetails(BuildContext context) {
    final cubit = context.read<MyBookingsCubit>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: BookingDetailsPage(
            booking: booking,
            room: state.rooms[booking.roomId],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MyBookingsCubit>();
    final text = Theme.of(context).textTheme;
    final cancelling = state.cancellingId == booking.id;
    return AppCard(
      onTap: () => _openDetails(context),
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
                const SizedBox(height: 10),
                BookingStatusPill(cubit.statusLabel(booking)),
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
