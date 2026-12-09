import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/deskbook_loader.dart';
import '../../domain/entities/room.dart';
import '../cubit/rooms_cubit.dart';
import '../cubit/rooms_state.dart';
import '../open_room_details.dart';
import '../widgets/message_view.dart';
import '../widgets/room_card.dart';

class RoomsPage extends StatelessWidget {
  const RoomsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RoomsCubit>();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(AppRadius.capsule),
              boxShadow: AppShadows.level1,
            ),
            child: AppTextField(
              onChanged: cubit.setQuery,
              style: Theme.of(context).textTheme.bodyLarge,
              decoration: InputDecoration(
                filled: false,
                hintText: 'Search by name or amenity',
                prefixIcon: const Icon(Icons.search, size: 26),
                border: _noBorder,
                enabledBorder: _noBorder,
                focusedBorder: _noBorder,
                contentPadding: const EdgeInsets.symmetric(vertical: 18),
              ),
            ),
          ),
        ),
        BlocBuilder<RoomsCubit, RoomsState>(
          buildWhen: (a, b) =>
              a.type != b.type ||
              a.minCapacity != b.minCapacity ||
              a.city != b.city ||
              a.locationQuery != b.locationQuery ||
              a.nearMe != b.nearMe ||
              a.locating != b.locating ||
              a.offices != b.offices ||
              a.locationMessage != b.locationMessage,
          builder: (context, state) => _FilterBar(state: state, cubit: cubit),
        ),
        Expanded(
          child: BlocBuilder<RoomsCubit, RoomsState>(
            builder: (context, state) {
              switch (state.status) {
                case RoomsStatus.loading:
                  return const LoadingView(message: 'Finding workspaces');
                case RoomsStatus.failure:
                  return MessageView(
                    icon: Icons.cloud_off,
                    message: state.errorMessage ?? 'Something went wrong',
                    actionLabel: 'Retry',
                    onAction: cubit.load,
                  );
                case RoomsStatus.success:
                  if (state.visibleRooms.isEmpty) {
                    return MessageView(
                      icon: Icons.door_front_door_outlined,
                      message: state.allRooms.isEmpty
                          ? 'No rooms available yet'
                          : 'No rooms match your search',
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: () => cubit.load(forceServer: true),
                    child: ListView.builder(
                      padding: const EdgeInsets.only(top: 4, bottom: 16),
                      itemCount: state.visibleRooms.length,
                      itemBuilder: (context, index) => RoomCard(
                        room: state.visibleRooms[index],
                        distanceKm: state.distanceKmFor(
                          state.visibleRooms[index],
                        ),
                        onTap: () =>
                            openRoomDetails(context, state.visibleRooms[index]),
                      ),
                    ),
                  );
              }
            },
          ),
        ),
      ],
    );
  }

  static const _noBorder = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(AppRadius.capsule)),
    borderSide: BorderSide.none,
  );
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.state, required this.cubit});

  final RoomsState state;
  final RoomsCubit cubit;

  static const _sizes = <int, String>{
    1: 'Any size',
    2: '2+ people',
    4: '4+ people',
    8: '8+ people',
  };

  Future<void> _askLocation(BuildContext context) async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => _LocationDialog(initial: state.locationQuery),
    );
    if (text != null) cubit.setLocationQuery(text);
  }

  @override
  Widget build(BuildContext context) {
    final cities = state.cities;
    final hasLocation = state.locationQuery.isNotEmpty;
    final locationLabel = state.locationQuery.length > 18
        ? '${state.locationQuery.substring(0, 18).trimRight()}...'
        : state.locationQuery;
    final chips = <Widget>[
      AppChip(
        label: 'All',
        selected: state.type == null,
        onTap: () => cubit.setType(null),
      ),
      AppChip(
        label: 'Desk',
        selected: state.type == RoomType.desk,
        onTap: () => cubit.setType(RoomType.desk),
      ),
      AppChip(
        label: 'Meeting room',
        selected: state.type == RoomType.meetingRoom,
        onTap: () => cubit.setType(RoomType.meetingRoom),
      ),
      PopupMenuButton<int>(
        tooltip: 'Capacity',
        initialValue: state.minCapacity,
        onSelected: cubit.setMinCapacity,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.core),
        ),
        color: AppColors.card,
        surfaceTintColor: Colors.transparent,
        itemBuilder: (context) => [
          for (final entry in _sizes.entries)
            PopupMenuItem<int>(value: entry.key, child: Text(entry.value)),
        ],
        child: IgnorePointer(
          child: AppChip(
            label: _sizes[state.minCapacity] ?? 'Any size',
            selected: state.minCapacity > 1,
            trailing: Icon(
              Icons.arrow_drop_down,
              size: 22,
              color: state.minCapacity > 1 ? Colors.white : AppColors.tertiary,
            ),
          ),
        ),
      ),
      AppChip(
        label: state.locating ? 'Locating...' : 'Near me (Auto)',
        selected: state.nearMe,
        disabled: state.locating,
        onTap: () => cubit.setNearMe(!state.nearMe),
      ),
      if (cities.isNotEmpty)
        PopupMenuButton<String>(
          tooltip: 'City',
          initialValue: state.city ?? '',
          onSelected: (value) => cubit.setCity(value.isEmpty ? null : value),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.core),
          ),
          color: AppColors.card,
          surfaceTintColor: Colors.transparent,
          itemBuilder: (context) => [
            const PopupMenuItem<String>(value: '', child: Text('All cities')),
            for (final city in cities)
              PopupMenuItem<String>(value: city, child: Text(city)),
          ],
          child: IgnorePointer(
            child: AppChip(
              label: state.city ?? 'All cities',
              selected: state.city != null,
              trailing: Icon(
                Icons.arrow_drop_down,
                size: 22,
                color: state.city != null ? Colors.white : AppColors.tertiary,
              ),
            ),
          ),
        ),
      AppChip(
        label: hasLocation ? locationLabel : 'Location',
        selected: hasLocation,
        showCheck: false,
        onTap: () => _askLocation(context),
        trailing: hasLocation
            ? GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => cubit.setLocationQuery(''),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close, size: 18, color: Colors.white),
                ),
              )
            : const Icon(
                Icons.place_outlined,
                size: 18,
                color: AppColors.tertiary,
              ),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              for (var i = 0; i < chips.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                chips[i],
              ],
            ],
          ),
        ),
        if (state.locationMessage != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: ErrorText(state.locationMessage!),
          ),
      ],
    );
  }
}

class _LocationDialog extends StatefulWidget {
  const _LocationDialog({required this.initial});

  final String initial;

  @override
  State<_LocationDialog> createState() => _LocationDialogState();
}

class _LocationDialogState extends State<_LocationDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _apply() => Navigator.of(context).pop(_controller.text.trim());

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Filter by location'),
      content: AppTextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _apply(),
        decoration: const InputDecoration(
          hintText: 'City, area or street',
          prefixIcon: Icon(Icons.place_outlined),
        ),
      ),
      actions: [
        if (widget.initial.isNotEmpty)
          TextButton(
            onPressed: () => Navigator.of(context).pop(''),
            child: const Text('Clear'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _apply, child: const Text('Apply')),
      ],
    );
  }
}
