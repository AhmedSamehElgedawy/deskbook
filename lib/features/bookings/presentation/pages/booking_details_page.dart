import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/format/time_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../rooms/domain/entities/room.dart';
import '../../../rooms/domain/room_price.dart';
import '../../../rooms/presentation/open_room_details.dart';
import '../../../rooms/presentation/cubit/office_info_cubit.dart';
import '../../../rooms/presentation/room_type_label.dart';
import '../../../rooms/presentation/widgets/office_info_section.dart';
import '../../domain/entities/booking.dart';
import '../cubit/my_bookings_cubit.dart';
import '../cubit/my_bookings_state.dart';
import '../widgets/booking_status_pill.dart';
import '../widgets/cancel_booking_dialog.dart';

class BookingDetailsPage extends StatelessWidget {
  const BookingDetailsPage({super.key, required this.booking, this.room});

  final Booking booking;
  final Room? room;

  Future<void> _cancel(BuildContext context) async {
    final cubit = context.read<MyBookingsCubit>();
    if (!await confirmCancelBooking(context, booking)) return;
    final cancelled = await cubit.cancel(booking);
    if (cancelled && context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MyBookingsCubit>();
    final room = this.room;
    final price = room?.pricePerHour;
    final rows = <Widget>[
      _Row(label: 'Room', child: _Value(room?.name ?? 'Room', strong: true)),
      if (room != null) ...[
        _Row(
          label: 'Type and capacity',
          child: _Value(
            '${roomTypeLabel(room.type)} · up to ${room.capacity} people',
          ),
        ),
        _Row(
          label: 'Amenities',
          child: _Value(
            room.amenities.isEmpty
                ? 'No amenities listed'
                : room.amenities.join(', '),
          ),
        ),
      ],
      const _Row(label: 'Office', child: OfficeInfoSection(showHours: false, showCover: false)),
      _Row(label: 'Date', child: _Value(formatDay(booking.startTime))),
      _Row(
        label: 'Time',
        child: _Value(
          '${formatTime(booking.startTime)}-${formatTime(booking.endTime)} '
          '(${durationLabel(booking.slotCount)})',
        ),
      ),
      if (price != null) ...[
        _Row(label: 'Price', child: _Value(RoomPrice.hourLabel(price))),
        _Row(
          label: 'Estimated total (current price)',
          child: _Value(
            RoomPrice.estimatedTotalLabel(price, booking.slotCount) ?? '',
          ),
        ),
      ],
      _Row(
        label: 'Status',
        child: Align(
          alignment: Alignment.centerLeft,
          child: BookingStatusPill(cubit.statusLabel(booking)),
        ),
      ),
    ];
    return BlocProvider(
      create: (_) => sl<OfficeInfoCubit>()..load(booking.officeId),
      child: AppScaffold(
        appBar: AppBar(title: const Text('Booking details')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            AppCard(
              margin: EdgeInsets.zero,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(children: rows),
            ),
            if (room != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Builder(
                  builder: (context) => OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(64, 52),
                      backgroundColor: AppColors.card,
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.capsule),
                      ),
                    ),
                    onPressed: () => openRoomDetails(context, room),
                    icon: const Icon(Icons.meeting_room_outlined),
                    label: const Text('View room'),
                  ),
                ),
              ),
            if (cubit.canCancel(booking))
              BlocBuilder<MyBookingsCubit, MyBookingsState>(
                builder: (context, state) {
                  final cancelling = state.cancellingId == booking.id;
                  return Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: FilledButton.tonal(
                      onPressed: cancelling ? null : () => _cancel(context),
                      child: cancelling
                          ? const ButtonSpinner(color: AppColors.primaryBright)
                          : const Text('Cancel booking'),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.tertiary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 4),
          child,
        ],
      ),
    );
  }
}

class _Value extends StatelessWidget {
  const _Value(this.text, {this.strong = false});

  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Text(
      text,
      style: strong
          ? t.titleLarge?.copyWith(fontSize: 18)
          : t.bodyLarge?.copyWith(color: AppColors.secondary),
    );
  }
}
