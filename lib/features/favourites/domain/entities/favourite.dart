import 'package:equatable/equatable.dart';

class Favourite extends Equatable {
  const Favourite({required this.userId, required this.roomId, this.note});

  final String userId;
  final String roomId;
  final String? note;

  @override
  List<Object?> get props => [userId, roomId, note];
}
