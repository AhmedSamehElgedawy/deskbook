import '../../../core/location/geo_position.dart';
import 'entities/office.dart';
import 'entities/room.dart';

class RoomLocationFilter {
  const RoomLocationFilter._();

  static List<String> cities(Iterable<Office> offices) {
    final byKey = <String, String>{};
    for (final office in offices) {
      final city = office.city?.trim() ?? '';
      if (city.isEmpty) continue;
      byKey.putIfAbsent(city.toLowerCase(), () => city);
    }
    final result = byKey.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return result;
  }

  static double? distanceKm(
    Room room,
    Map<String, Office> offices,
    GeoPosition from,
  ) {
    final pin = offices[room.officeId]?.position;
    return pin == null ? null : from.distanceKmTo(pin);
  }

  static bool officeMatches(Office? office, String query) {
    final wanted = query.trim().toLowerCase();
    if (wanted.isEmpty) return true;
    if (office == null) return false;
    return office.address.toLowerCase().contains(wanted) ||
        (office.city?.toLowerCase().contains(wanted) ?? false) ||
        office.name.toLowerCase().contains(wanted);
  }

  static List<Room> apply({
    required List<Room> rooms,
    required Map<String, Office> offices,
    String? city,
    String locationQuery = '',
    GeoPosition? from,
  }) {
    var result = rooms;
    if (locationQuery.trim().isNotEmpty) {
      result = result
          .where((r) => officeMatches(offices[r.officeId], locationQuery))
          .toList();
    }
    final wanted = city?.trim().toLowerCase();
    if (wanted != null && wanted.isNotEmpty) {
      result = result
          .where(
            (r) =>
                (offices[r.officeId]?.city?.trim().toLowerCase() ?? '') ==
                wanted,
          )
          .toList();
    }
    if (from == null) return result;

    final entries = <_Entry>[
      for (var i = 0; i < result.length; i++)
        _Entry(i, result[i], distanceKm(result[i], offices, from)),
    ];
    entries.sort((a, b) {
      final ak = a.km;
      final bk = b.km;
      if (ak == null && bk == null) return a.index.compareTo(b.index);
      if (ak == null) return 1;
      if (bk == null) return -1;
      final byDistance = ak.compareTo(bk);
      return byDistance != 0 ? byDistance : a.index.compareTo(b.index);
    });
    return [for (final e in entries) e.room];
  }
}

class _Entry {
  const _Entry(this.index, this.room, this.km);

  final int index;
  final Room room;
  final double? km;
}
