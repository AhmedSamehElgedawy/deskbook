import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'cubit/owner_offices_cubit.dart';
import 'cubit/owner_rooms_cubit.dart';
import 'cubit/owner_bookings_cubit.dart';

void reloadOwnerData(BuildContext context) {
  context.read<OwnerOfficesCubit>().load();
  context.read<OwnerRoomsCubit>().load();
  context.read<OwnerBookingsCubit>().load();
}
