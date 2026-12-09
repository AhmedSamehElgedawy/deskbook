import '../domain/entities/room.dart';

String roomTypeLabel(RoomType type) =>
    type == RoomType.meetingRoom ? 'Meeting room' : 'Desk';
