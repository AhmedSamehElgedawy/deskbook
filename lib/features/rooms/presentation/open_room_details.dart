import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bookings/presentation/cubit/my_bookings_cubit.dart';
import '../domain/entities/room.dart';
import 'pages/room_details_page.dart';

Future<void> openRoomDetails(BuildContext context, Room room) async {
  final bookings = context.read<MyBookingsCubit>();
  final messenger = ScaffoldMessenger.of(context);
  final booked = await Navigator.of(
    context,
  ).push<bool>(MaterialPageRoute(builder: (_) => RoomDetailsPage(room: room)));
  if (booked == true) {
    bookings.load();
    messenger.showSnackBar(const SnackBar(content: Text('Booking confirmed')));
  }
}
