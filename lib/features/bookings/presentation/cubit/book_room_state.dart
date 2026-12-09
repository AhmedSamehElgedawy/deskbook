import 'package:equatable/equatable.dart';

import '../../domain/booking_policy.dart';
import '../../domain/entities/time_slot.dart';

enum BookRoomStatus { loading, ready, failure }

class BookRoomState extends Equatable {
  const BookRoomState({
    required this.day,
    this.status = BookRoomStatus.loading,
    this.slots = const [],
    this.selectedStart,
    this.slotCount = 2,
    this.isSubmitting = false,
    this.errorMessage,
    this.submitError,
    this.booked = false,
  });

  final DateTime day;
  final BookRoomStatus status;
  final List<TimeSlot> slots;
  final DateTime? selectedStart;
  final int slotCount;
  final bool isSubmitting;

  final String? errorMessage;

  final String? submitError;
  final bool booked;

  int get maxSlotCount {
    final start = selectedStart;
    if (start == null) return 0;
    final index = slots.indexWhere((s) => s.start == start);
    if (index < 0) return 0;
    var count = 0;
    for (
      var i = index;
      i < slots.length && count < BookingPolicy.maxSlots;
      i++
    ) {
      if (!slots[i].isAvailable) break;
      if (i > index && slots[i].start != slots[i - 1].end) break;
      count++;
    }
    return count;
  }

  BookRoomState copyWith({
    DateTime? day,
    BookRoomStatus? status,
    List<TimeSlot>? slots,
    DateTime? selectedStart,
    int? slotCount,
    bool? isSubmitting,
    String? errorMessage,
    String? submitError,
    bool? booked,
    bool clearSelection = false,
    bool clearSubmitError = false,
  }) => BookRoomState(
    day: day ?? this.day,
    status: status ?? this.status,
    slots: slots ?? this.slots,
    selectedStart: clearSelection
        ? null
        : (selectedStart ?? this.selectedStart),
    slotCount: slotCount ?? this.slotCount,
    isSubmitting: isSubmitting ?? this.isSubmitting,
    errorMessage: errorMessage ?? this.errorMessage,
    submitError: clearSubmitError ? null : (submitError ?? this.submitError),
    booked: booked ?? this.booked,
  );

  @override
  List<Object?> get props => [
    day,
    status,
    slots,
    selectedStart,
    slotCount,
    isSubmitting,
    errorMessage,
    submitError,
    booked,
  ];
}
