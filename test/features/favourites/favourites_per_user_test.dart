import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/favourites/domain/entities/favourite.dart';
import 'package:deskbook/features/favourites/domain/repositories/favourite_repository.dart';
import 'package:deskbook/features/favourites/domain/usecases/favourite_usecases.dart';
import 'package:deskbook/features/favourites/domain/usecases/get_favourite_rooms.dart';
import 'package:deskbook/features/favourites/presentation/cubit/favourites_cubit.dart';
import 'package:deskbook/features/rooms/domain/entities/room.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeFavouriteRepository implements FavouriteRepository {
  final Map<(String, String), String?> rows = {};

  @override
  Future<Result<void>> add(Favourite favourite) async {
    rows[(favourite.userId, favourite.roomId)] = favourite.note;
    return const Success(null);
  }

  @override
  Future<Result<List<Favourite>>> getAll(String userId) async => Success([
    for (final e in rows.entries)
      if (e.key.$1 == userId)
        Favourite(userId: userId, roomId: e.key.$2, note: e.value),
  ]);

  @override
  Future<Result<void>> updateNote(
    String userId,
    String roomId,
    String? note,
  ) async {
    if (rows.containsKey((userId, roomId))) rows[(userId, roomId)] = note;
    return const Success(null);
  }

  @override
  Future<Result<void>> remove(String userId, String roomId) async {
    rows.remove((userId, roomId));
    return const Success(null);
  }
}

Room room(String id, String name) => Room(
  id: id,
  officeId: 'o1',
  name: name,
  type: RoomType.desk,
  capacity: 1,
  amenities: const [],
  isActive: true,
);

FavouritesCubit cubitFor(String userId, FakeFavouriteRepository repo) =>
    FavouritesCubit(
      userId,
      GetFavouriteRooms(repo),
      AddFavourite(repo),
      UpdateFavouriteNote(repo),
      RemoveFavourite(repo),
    );

void main() {
  late FakeFavouriteRepository repo;

  setUp(() => repo = FakeFavouriteRepository());

  test('user B does not see the favourites of user A', () async {
    await AddFavourite(repo)(
      const Favourite(userId: 'A', roomId: 'r1', note: 'mine'),
    );

    final forA =
        (await GetFavourites(repo)('A') as Success<List<Favourite>>).value;
    final forB =
        (await GetFavourites(repo)('B') as Success<List<Favourite>>).value;

    expect(forA.map((f) => f.roomId), ['r1']);
    expect(forB, isEmpty);
  });

  test(
    'removing a favourite for A leaves the same room favourite for B',
    () async {
      await AddFavourite(repo)(const Favourite(userId: 'A', roomId: 'r1'));
      await AddFavourite(repo)(const Favourite(userId: 'B', roomId: 'r1'));

      await RemoveFavourite(repo)(const Favourite(userId: 'A', roomId: 'r1'));

      expect(repo.rows.keys, [('B', 'r1')]);
    },
  );

  test('changing the note for A does not change the note of B', () async {
    await AddFavourite(repo)(
      const Favourite(userId: 'A', roomId: 'r1', note: 'a'),
    );
    await AddFavourite(repo)(
      const Favourite(userId: 'B', roomId: 'r1', note: 'b'),
    );

    await UpdateFavouriteNote(repo)(
      const Favourite(userId: 'A', roomId: 'r1', note: 'changed'),
    );

    expect(repo.rows[('A', 'r1')], 'changed');
    expect(repo.rows[('B', 'r1')], 'b');
  });

  test('the favourite rooms list only holds the rooms of that account, with its note', () async {
    await AddFavourite(repo)(
      const Favourite(userId: 'A', roomId: 'r1', note: 'note A'),
    );
    await AddFavourite(repo)(const Favourite(userId: 'B', roomId: 'r2'));
    final rooms = [room('r1', 'Alpha'), room('r2', 'Beta')];

    final result = await GetFavouriteRooms(repo)(
      FavouriteRoomsParams(userId: 'A', rooms: rooms),
    ) as Success;

    expect(result.value.map((i) => i.room.id), ['r1']);
    expect(result.value.single.note, 'note A');
  });

  test(
    'the cubit saves and lists favourites only for the user it was given',
    () async {
      final cubitA = cubitFor('A', repo);
      final cubitB = cubitFor('B', repo);
      final rooms = [room('r1', 'Alpha')];
      await cubitA.setRooms(rooms);
      await cubitB.setRooms(rooms);

      await cubitA.toggle('r1');

      expect(repo.rows.keys, [('A', 'r1')]);
      expect(cubitA.state.isFavourite('r1'), true);
      await cubitB.setRooms(rooms);
      expect(cubitB.state.isFavourite('r1'), false);

      await cubitA.close();
      await cubitB.close();
    },
  );
}
