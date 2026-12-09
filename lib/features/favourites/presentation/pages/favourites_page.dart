import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/deskbook_loader.dart';
import '../../../rooms/domain/room_price.dart';
import '../../../rooms/presentation/cubit/rooms_cubit.dart';
import '../../../rooms/presentation/open_room_details.dart';
import '../../../rooms/presentation/room_type_label.dart';
import '../../../rooms/presentation/widgets/message_view.dart';
import '../../../rooms/presentation/widgets/room_cover.dart';
import '../../domain/entities/favourite_room.dart';
import '../cubit/favourites_cubit.dart';
import '../cubit/favourites_state.dart';

class FavouritesPage extends StatelessWidget {
  const FavouritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FavouritesCubit, FavouritesState>(
      listenWhen: (_, current) => current.actionError != null,
      listener: (context, state) =>
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.actionError!))),
      builder: (context, state) {
        switch (state.status) {
          case FavouritesStatus.loading:
            return const LoadingView(message: 'Loading your favourites');
          case FavouritesStatus.failure:
            return MessageView(
              icon: Icons.error_outline,
              message: state.errorMessage ?? 'Something went wrong',
              actionLabel: 'Retry',
              onAction: context.read<RoomsCubit>().load,
            );
          case FavouritesStatus.success:
            if (state.items.isEmpty) {
              return const MessageView(
                icon: Icons.favorite_border,
                message: 'No favourites yet. Tap the heart on a room to save it here.',
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.only(top: 4, bottom: 16),
              itemCount: state.items.length,
              itemBuilder: (context, index) =>
                  _FavouriteTile(item: state.items[index]),
            );
        }
      },
    );
  }
}

class _FavouriteTile extends StatelessWidget {
  const _FavouriteTile({required this.item});

  final FavouriteRoom item;

  Future<void> _editNote(BuildContext context) async {
    final cubit = context.read<FavouritesCubit>();
    final note = await showDialog<String>(
      context: context,
      builder: (_) => _NoteDialog(
        title: 'Note for ${item.room.name}',
        initialNote: item.note ?? '',
      ),
    );
    if (note != null) cubit.updateNote(item.room.id, note);
  }

  @override
  Widget build(BuildContext context) {
    final room = item.room;
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: AppColors.onSurfaceVariant);
    return AppCard(
      onTap: () => openRoomDetails(context, room),
      padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
      child: Row(
        children: [
          RoomCover(images: room.images, size: 64, cacheWidth: 192),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  room.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleLarge?.copyWith(fontSize: 18),
                ),
                const SizedBox(height: 2),
                Text(
                  '${roomTypeLabel(room.type)} · up to ${room.capacity}'
                  '${room.pricePerHour != null ? ' · ${RoomPrice.hourLabel(room.pricePerHour!)}' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: muted,
                ),
                if (item.note != null) ...[
                  const SizedBox(height: 6),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(AppRadius.micro),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Text(
                        item.note!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(
                          color: AppColors.onPrimaryContainer,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Edit note',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.edit_note, color: AppColors.tertiary),
                onPressed: () => _editNote(context),
              ),
              IconButton(
                tooltip: 'Remove from favourites',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.favorite,
                  color: AppColors.primaryBright,
                ),
                onPressed: () =>
                    context.read<FavouritesCubit>().remove(room.id),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog({required this.title, required this.initialNote});

  final String title;
  final String initialNote;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialNote,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: AppTextField(
        controller: _controller,
        maxLength: 200,
        autofocus: true,
        decoration: const InputDecoration(
          hintText: 'For example: quiet corner',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
