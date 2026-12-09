import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/app_nav_bar.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/widgets/sign_out_button.dart';
import '../../../owner/presentation/cubit/owner_bookings_cubit.dart';
import '../../../owner/presentation/cubit/owner_offices_cubit.dart';
import '../../../owner/presentation/cubit/owner_rooms_cubit.dart';
import '../../../owner/presentation/cubit/owner_rooms_state.dart';
import '../../../owner/presentation/pages/offices_page.dart';
import '../../../owner/presentation/pages/owner_bookings_page.dart';
import '../../../owner/presentation/pages/owner_rooms_page.dart';

class OwnerHomePage extends StatefulWidget {
  const OwnerHomePage({super.key, required this.appName, required this.user});

  final String appName;
  final AppUser user;

  @override
  State<OwnerHomePage> createState() => _OwnerHomePageState();
}

class _OwnerHomePageState extends State<OwnerHomePage> {
  int _index = 0;

  static const _titles = ['My offices', 'My rooms', 'Bookings'];

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<OwnerOfficesCubit>()..init(widget.user)),
        BlocProvider(create: (_) => sl<OwnerRoomsCubit>()..init(widget.user)),
        BlocProvider(
          create: (_) => sl<OwnerBookingsCubit>()..init(widget.user),
        ),
      ],
      child: BlocListener<OwnerRoomsCubit, OwnerRoomsState>(
        listenWhen: (previous, current) =>
            current.status == OwnerRoomsStatus.success &&
            previous.rooms != current.rooms,
        listener: (context, state) =>
            context.read<OwnerBookingsCubit>().setRooms(state.rooms),
        child: AppScaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                AppHeader(
                  title: _titles[_index],
                  actions: const [SignOutButton()],
                ),
                Expanded(
                  child: IndexedStack(
                    index: _index,
                    children: const [
                      OfficesPage(),
                      OwnerRoomsPage(),
                      OwnerBookingsPage(),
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
                icon: Icon(Icons.apartment_outlined),
                label: 'Offices',
              ),
              NavigationDestination(
                icon: Icon(Icons.door_front_door_outlined),
                label: 'Rooms',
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
