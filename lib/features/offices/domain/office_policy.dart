import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/core/location/geo_position.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';
import 'package:deskbook/features/rooms/domain/room_image_policy.dart';

class OfficePolicy {
  const OfficePolicy._();

  static const maxName = 80;
  static const maxAddress = 200;
  static const maxCity = 60;

  static const defaultOpeningMinutes = 8 * 60;
  static const defaultClosingMinutes = 20 * 60;

  static Failure? validate(Office office) {
    final name = office.name.trim();
    final address = office.address.trim();
    if (name.isEmpty) return const ValidationFailure('Enter an office name');
    if (name.length > maxName) {
      return const ValidationFailure(
        'The name can have at most $maxName characters',
      );
    }
    if (address.isEmpty) {
      return const ValidationFailure('Enter the office location');
    }
    if (address.length > maxAddress) {
      return const ValidationFailure(
        'The location can have at most $maxAddress characters',
      );
    }
    final city = office.city?.trim() ?? '';
    if (city.length > maxCity) {
      return const ValidationFailure(
        'The city can have at most $maxCity characters',
      );
    }
    final lat = office.latitude;
    final lng = office.longitude;
    if ((lat == null) != (lng == null)) {
      return const ValidationFailure('Choose the location on the map again');
    }
    if (lat != null && lng != null && !GeoPosition.isValid(lat, lng)) {
      return const ValidationFailure('The location on the map is not valid');
    }
    if ((office.coverImage?.length ?? 0) > RoomImagePolicy.maxItemChars) {
      return const ValidationFailure(
        'The cover image is too large. Choose a smaller photo.',
      );
    }
    if (!_isTimeOfDay(office.openingMinutes) ||
        !_isTimeOfDay(office.closingMinutes)) {
      return const ValidationFailure('Choose a valid opening and closing time');
    }
    if (office.openingMinutes >= office.closingMinutes) {
      return const ValidationFailure(
        'Opening time must be earlier than closing time',
      );
    }
    return null;
  }

  static bool _isTimeOfDay(int minutes) =>
      minutes >= 0 && minutes <= 23 * 60 + 59;
}
