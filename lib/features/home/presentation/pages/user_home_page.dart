import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/app_nav_bar.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/widgets/sign_out_button.dart';
import '../../../bookings/presentation/cubit/my_bookings_cubit.dart';
import '../../../bookings/presentation/pages/my_bookings_page.dart';
import '../../../favourites/presentation/cubit/favourites_cubit.dart';
import '../../../favourites/presentation/pages/favourites_page.dart';
import '../../../rooms/presentation/cubit/rooms_cubit.dart';
import '../../../rooms/presentation/cubit/rooms_state.dart';
import '../../../rooms/presentation/pages/rooms_page.dart';

class UserHomePage extends StatefulWidget {
  const UserHomePage({super.key, required this.appName});

  final String appName;

  @override
  State<UserHomePage> createState() => _UserHomePageState();
}

class _UserHomePageState extends State<UserHomePage> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final titles = ['Rooms', 'Favourites', 'My bookings'];
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<RoomsCubit>()..load()),
        BlocProvider(
          create: (context) => sl<FavouritesCubit>(
            param1: context.read<AuthCubit>().state.user!.id,
          ),
        ),
        BlocProvider(
          create: (context) =>
              sl<MyBookingsCubit>()
                ..init(context.read<AuthCubit>().state.user!),
        ),
      ],
      child: BlocListener<RoomsCubit, RoomsState>(
        listenWhen: (previous, current) =>
            (current.status == RoomsStatus.success &&
                (previous.status != RoomsStatus.success ||
                    previous.allRooms != current.allRooms)) ||
            (current.status == RoomsStatus.failure &&
                previous.status != RoomsStatus.failure),
        listener: (context, state) {
          final favourites = context.read<FavouritesCubit>();
          if (state.status == RoomsStatus.success) {
            favourites.setRooms(state.allRooms);
            context.read<MyBookingsCubit>().setRooms(state.allRooms);
          } else {
            favourites.roomsUnavailable(
              state.errorMessage ?? 'Rooms could not be loaded',
            );
          }
        },
        child: AppScaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                AppHeader(
                  title: titles[_index],
                  actions: const [SignOutButton()],
                ),
                Expanded(
                  child: IndexedStack(
                    index: _index,
                    children: const [
                      RoomsPage(),
                      FavouritesPage(),
                      MyBookingsPage(),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: AppNavBar(
            selectedIndex: _index,
            onSelected: (i) => setState(() => _index = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.door_front_door_outlined),
                label: 'Rooms',
              ),
              NavigationDestination(
                icon: Icon(Icons.favorite_border),
                label: 'Favourites',
              ),
              NavigationDestination(
                icon: Icon(Icons.calendar_month_outlined),
                label: 'Bookings',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
