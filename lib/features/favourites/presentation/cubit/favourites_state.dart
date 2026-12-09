import 'package:equatable/equatable.dart';

import '../../domain/entities/favourite_room.dart';

enum FavouritesStatus { loading, success, failure }

class FavouritesState extends Equatable {
  const FavouritesState({
    this.status = FavouritesStatus.loading,
    this.items = const [],
    this.errorMessage,
    this.actionError,
  });

  final FavouritesStatus status;
  final List<FavouriteRoom> items;

  final String? errorMessage;

  final String? actionError;

  bool isFavourite(String roomId) => items.any((i) => i.room.id == roomId);

  @override
  List<Object?> get props => [status, items, errorMessage, actionError];
}
