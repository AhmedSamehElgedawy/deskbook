import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/format/time_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/deskbook_loader.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../rooms/domain/entities/room.dart';
import '../../../rooms/domain/room_price.dart';
import '../../../rooms/presentation/room_type_label.dart';
import '../../../rooms/presentation/widgets/message_view.dart';
import '../../../rooms/presentation/widgets/room_image_gallery.dart';
import '../../../rooms/presentation/widgets/room_image_viewer.dart';
import '../cubit/book_room_cubit.dart';
import '../cubit/book_room_state.dart';
import 'booking_complete_page.dart';
import 'payment_page.dart';

class BookRoomPage extends StatefulWidget {
  const BookRoomPage({super.key, required this.room});

  final Room room;

  @override
  State<BookRoomPage> createState() => _BookRoomPageState();
}

class _BookRoomPageState extends State<BookRoomPage> {
  PaymentReceipt? _receipt;

  Room get room => widget.room;

  Future<void> _onBookPressed(BuildContext context, BookRoomState state) async {
    final cubit = context.read<BookRoomCubit>();
    final start = state.selectedStart;
    if (start == null) return;
    final total = RoomPrice.estimatedTotalLabel(
      room.pricePerHour,
      state.slotCount,
    );
    if (total != null) {
      final receipt = await Navigator.of(context).push<PaymentReceipt>(
        MaterialPageRoute(
          builder: (_) => PaymentPage(
            room: room,
            start: start,
            slotCount: state.slotCount,
            totalLabel: total,
          ),
        ),
      );
      if (receipt == null || !mounted) return;
      _receipt = receipt;
    }
    await cubit.submit();
  }

  Future<void> _showCompletion(
    BuildContext context,
    BookRoomState state,
  ) async {
    final start = state.selectedStart;
    if (start != null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => BookingCompletePage(
            room: room,
            start: start,
            slotCount: state.slotCount,
            receipt: _receipt,
          ),
        ),
      );
    }
    if (context.mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          sl<BookRoomCubit>()
            ..init(room, context.read<AuthCubit>().state.user!.id),
      child: BlocListener<BookRoomCubit, BookRoomState>(
        listenWhen: (previous, current) =>
            (current.booked && !previous.booked) ||
            (current.submitError != null &&
                current.submitError != previous.submitError),
        listener: (context, state) {
          if (state.booked) {
            _showCompletion(context, state);
          } else if (state.submitError != null) {
            _receipt = null;
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(state.submitError!)));
          }
        },
        child: AppScaffold(
          appBar: AppBar(title: Text(room.name)),
          body: _BookRoomBody(room: room),
          bottomNavigationBar: BlocBuilder<BookRoomCubit, BookRoomState>(
            builder: (context, state) {
              if (state.status != BookRoomStatus.ready ||
                  state.selectedStart == null) {
                return const SizedBox.shrink();
              }
              return AppBottomBar(
                child: FilledButton(
                  onPressed: state.isSubmitting
                      ? null
                      : () => _onBookPressed(context, state),
                  child: state.isSubmitting
                      ? const ButtonSpinner()
                      : Text(
                          room.pricePerHour == null
                              ? 'Book'
                              : 'Continue to payment',
                        ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BookRoomBody extends StatelessWidget {
  const _BookRoomBody({required this.room});

  final Room room;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BookRoomCubit>();
    final text = Theme.of(context).textTheme;
    return BlocBuilder<BookRoomCubit, BookRoomState>(
      builder: (context, state) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            RoomImageFrame(
              child: RoomImageGallery(
                images: room.images,
                height: 180,
                cacheWidth: 1080,
                onTap: (index) => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => RoomImageViewer(
                      images: room.images,
                      initialIndex: index,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              [
                roomTypeLabel(room.type),
                'up to ${room.capacity}',
                if (room.amenities.isNotEmpty) room.amenities.join(', '),
              ].join(' · '),
              style: text.bodyMedium?.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            const SectionLabel('Day'),
            const SizedBox(height: 4),
            _DayChips(state: state, cubit: cubit),
            const SizedBox(height: 12),
            ..._content(context, state, cubit),
          ],
        );
      },
    );
  }

  List<Widget> _content(
    BuildContext context,
    BookRoomState state,
    BookRoomCubit cubit,
  ) {
    final text = Theme.of(context).textTheme;
    switch (state.status) {
      case BookRoomStatus.loading:
        return const [SizedBox(height: 220, child: LoadingView(height: 110))];
      case BookRoomStatus.failure:
        return [
          SizedBox(
            height: 200,
            child: MessageView(
              icon: Icons.cloud_off,
              message: state.errorMessage ?? 'Something went wrong',
              actionLabel: 'Retry',
              onAction: cubit.retry,
            ),
          ),
        ];
      case BookRoomStatus.ready:
        if (state.slots.isEmpty) {
          return const [
            SizedBox(
              height: 160,
              child: MessageView(
                icon: Icons.event_busy,
                message: 'No bookable times on this day',
              ),
            ),
          ];
        }
        final start = state.selectedStart;
        return [
          const SectionLabel('Start time'),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            children: [
              for (final slot in state.slots)
                AppChip(
                  label: formatTime(slot.start),
                  selected: slot.start == start,
                  height: 44,
                  radius: AppRadius.core,
                  minWidth: 76,
                  showCheck: false,
                  disabled: !slot.isAvailable || state.isSubmitting,
                  onTap: () => cubit.selectStart(slot.start),
                ),
            ],
          ),
          if (start != null) ...[
            const SizedBox(height: 16),
            const SectionLabel('Duration'),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                for (var n = 1; n <= state.maxSlotCount; n++)
                  AppChip(
                    label: durationLabel(n),
                    selected: n == state.slotCount,
                    height: 44,
                    radius: AppRadius.core,
                    showCheck: false,
                    disabled: state.isSubmitting,
                    onTap: () => cubit.setSlotCount(n),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            AppCard(
              margin: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatRange(
                      start,
                      start.add(Duration(minutes: 30 * state.slotCount)),
                    ),
                    style: text.titleLarge?.copyWith(fontSize: 18),
                  ),
                  if (room.pricePerHour != null) ...[
                    const SizedBox(height: 10),
                    _SummaryLine(
                      label: 'Price',
                      value: RoomPrice.hourLabel(room.pricePerHour!),
                    ),
                    const SizedBox(height: 4),
                    _SummaryLine(
                      label: 'Total',
                      value:
                          RoomPrice.estimatedTotalLabel(
                            room.pricePerHour,
                            state.slotCount,
                          ) ??
                          '',
                      strong: true,
                    ),
                  ],
                ],
              ),
            ),
          ] else
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                'Choose a start time. Greyed-out times are taken or in the past.',
                style: text.bodyMedium?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
        ];
    }
  }
}

class _DayChips extends StatelessWidget {
  const _DayChips({required this.state, required this.cubit});

  final BookRoomState state;
  final BookRoomCubit cubit;

  static const int daysAhead = 365;

  Future<void> _pickDate(BuildContext context, DateTime today) async {
    final initial = state.day.isBefore(today) ? today : state.day;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: today.add(const Duration(days: daysAhead)),
      helpText: 'Choose a day',
    );
    if (picked != null) cubit.selectDay(picked);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final isPicked = state.day != today && state.day != tomorrow;
    return Wrap(
      spacing: 8,
      children: [
        AppChip(
          label: 'Today',
          selected: state.day == today,
          height: 44,
          radius: AppRadius.core,
          showCheck: false,
          disabled: state.isSubmitting,
          onTap: () => cubit.selectDay(today),
        ),
        AppChip(
          label: 'Tomorrow',
          selected: state.day == tomorrow,
          height: 44,
          radius: AppRadius.core,
          showCheck: false,
          disabled: state.isSubmitting,
          onTap: () => cubit.selectDay(tomorrow),
        ),
        AppChip(
          label: isPicked ? formatDay(state.day) : 'Calendar',
          selected: isPicked,
          height: 44,
          radius: AppRadius.core,
          showCheck: false,
          disabled: state.isSubmitting,
          trailing: Icon(
            Icons.calendar_month_outlined,
            size: 18,
            color: state.isSubmitting
                ? AppColors.unselected
                : isPicked
                ? Colors.white
                : AppColors.secondary,
          ),
          onTap: () => _pickDate(context, today),
        ),
      ],
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.label,
    required this.value,
    this.strong = false,
  });

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: t.bodyMedium?.copyWith(color: AppColors.onSurfaceVariant),
          ),
        ),
        Text(
          value,
          style: strong
              ? t.titleMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                )
              : t.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
