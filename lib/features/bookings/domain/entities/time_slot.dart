import 'package:equatable/equatable.dart';

class TimeSlot extends Equatable {
  const TimeSlot({required this.start, required this.isAvailable});

  final DateTime start;
  final bool isAvailable;

  DateTime get end => start.add(const Duration(minutes: 30));

  @override
  List<Object?> get props => [start, isAvailable];
}
