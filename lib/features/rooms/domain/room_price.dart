import 'package:deskbook/core/error/failures.dart';

class RoomPrice {
  const RoomPrice._();

  static const currency = 'EGP';
  static const minPerHour = 25;

  static const lowestShownPerHour = 1;
  static const maxPerHour = 100000;

  static Failure? validate(int? pricePerHour) {
    if (pricePerHour == null) {
      return const ValidationFailure('Enter the price per hour');
    }
    if (pricePerHour < minPerHour || pricePerHour > maxPerHour) {
      return const ValidationFailure(
        'The price must be a whole number from $minPerHour to $maxPerHour $currency per hour',
      );
    }
    return null;
  }

  static String hourLabel(int pricePerHour) => '$pricePerHour $currency / hour';

  static String? estimatedTotalLabel(int? pricePerHour, int slots) {
    if (pricePerHour == null || pricePerHour < lowestShownPerHour) return null;
    final doubled = pricePerHour * slots;
    final whole = doubled ~/ 2;
    return doubled.isEven ? '$whole $currency' : '$whole.5 $currency';
  }
}
