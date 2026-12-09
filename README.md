<div align="center">

<img src="docs/Logo.png" alt="DeskBook logo" width="260">

**A Flutter app for booking desks and meeting rooms, with an owner side to manage offices, rooms and bookings.**

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Firebase](https://img.shields.io/badge/Backend-Firebase-FFCA28?logo=firebase&logoColor=black)
![Bloc](https://img.shields.io/badge/State-Bloc%20%2F%20Cubit-0D9488)
![Status](https://img.shields.io/badge/Status-Graduation%20Project-blue)

**Graduation Project · Instant Flutter Diploma**

</div>

---

## Table of Contents

- [Overview](#overview)
- [Problem Statement](#problem-statement)
- [Screenshots](#screenshots)
- [Features](#features)
- [Roles](#roles)
- [Getting Started](#getting-started)
- [Usage](#usage)
- [Project Structure](#project-structure)
- [Architecture](#architecture)
- [Built With](#built-with)
- [Testing](#testing)
- [Limitations and Future Work](#limitations-and-future-work)
- [Author](#author)
- [License](#license)

---

## Overview

DeskBook helps people find and book workspaces. Users search for desks and meeting rooms, filter by type, size or location, see the office on a map, then book and pay for a time slot in a few taps. Owners add offices with a cover photo and a map pin, add rooms with prices, and follow every booking made in their offices.

Every screen handles the Loading, Success, Error and Empty states, and the app keeps working with cached rooms when the network is not available.

## Problem Statement

Finding a free desk or meeting room usually means calling the office, messaging the owner or turning up and hoping. Owners, in turn, track bookings by hand and can double-book a room. DeskBook solves both sides: users see real prices, photos, locations and free time slots and book in a few taps, and owners manage their offices, rooms and bookings in one place. The database refuses overlapping bookings, so a time slot can never be booked twice.

## Screenshots

<div align="center">

<h3>Getting Started</h3>

<table>
<tr><th align="center">Login</th><td width="28"></td><th align="center">Rooms</th><td width="28"></td><th align="center">Room details</th></tr>
<tr><td align="center"><img src="docs/screenshots/login.png" alt="Login" width="210"></td><td width="28"></td><td align="center"><img src="docs/screenshots/rooms.png" alt="Rooms" width="210"></td><td width="28"></td><td align="center"><img src="docs/screenshots/room_details.png" alt="Room details" width="210"></td></tr>
<tr><td align="center"><sub>Sign in or create an account</sub></td><td width="28"></td><td align="center"><sub>Search and filter all rooms</sub></td><td width="28"></td><td align="center"><sub>Photo, price, amenities and office</sub></td></tr>
</table>

<br>

<h3>Location and Booking</h3>

<table>
<tr><th align="center">Office map</th><td width="28"></td><th align="center">Book a room</th><td width="28"></td><th align="center">Payment</th></tr>
<tr><td align="center"><img src="docs/screenshots/office_map.png" alt="Office map" width="210"></td><td width="28"></td><td align="center"><img src="docs/screenshots/booking.png" alt="Book a room" width="210"></td><td width="28"></td><td align="center"><img src="docs/screenshots/payment.png" alt="Payment" width="210"></td></tr>
<tr><td align="center"><sub>OpenStreetMap with Open in Google Maps</sub></td><td width="28"></td><td align="center"><sub>Pick a start time and duration</sub></td><td width="28"></td><td align="center"><sub>Demo card form, no money taken</sub></td></tr>
</table>

<br>

<h3>Bookings and Owner Tools</h3>

<table>
<tr><th align="center">My bookings</th><td width="28"></td><th align="center">My offices</th><td width="28"></td><th align="center">Owner bookings</th></tr>
<tr><td align="center"><img src="docs/screenshots/my_bookings.png" alt="My bookings" width="210"></td><td width="28"></td><td align="center"><img src="docs/screenshots/owner_offices.png" alt="My offices" width="210"></td><td width="28"></td><td align="center"><img src="docs/screenshots/owner_bookings.png" alt="Owner bookings" width="210"></td></tr>
<tr><td align="center"><sub>Confirmed and cancelled bookings</sub></td><td width="28"></td><td align="center"><sub>Owner: offices with cover photo</sub></td><td width="28"></td><td align="center"><sub>Owner: see and cancel bookings</sub></td></tr>
</table>

</div>

## Features

- **Two roles in one app**: users book rooms, owners manage them
- **Email and password authentication** with Firebase Authentication
- **Search and filters**: by name or amenity, by type (desk or meeting room), by size and by city or Near me
- **Office map** with OpenStreetMap and an Open in Google Maps button
- **Booking in 30-minute slots**: from 30 minutes up to 4 hours per booking, with no overlaps
- **Payment screen** with a demo card form (no money is taken)
- **My bookings** with Confirmed and Cancelled status, details and cancellation
- **Favourites** saved on the device for each account
- **Owner tools**: create, edit and delete offices (cover photo, map pin, opening hours) and rooms (type, capacity, amenities, price per hour, up to 5 photos)
- **Owner bookings**: see and cancel the bookings of your own offices
- **Offline cache**: rooms and offices are cached in SQLite
- **Input validation** with clear error messages
- **Firestore security rules** with their own test suite

## Roles

| Role | Chosen at sign-up | Tabs |
|---|---|---|
| User (Book rooms) | Yes | Rooms, Favourites, Bookings |
| Owner (Manage rooms) | Yes | Offices, Rooms, Bookings |

The role is saved on the user's profile and cannot be changed from the app. After signing in, the role decides which home screen opens. The real protection is in the Firestore rules: an owner can only write rooms and cancel bookings of an office where `owner_id` is their own id.

## Getting Started

### Prerequisites

- Flutter SDK (Dart `^3.13.0`, see `pubspec.yaml`)
- An Android device or emulator
- A Firebase project with Authentication (email and password) and Cloud Firestore enabled
- Node.js (only for the helper scripts and the rules tests)

### Installation

1. Clone the repository (or download and extract the ZIP):

   ```bash
   git clone https://github.com/AhmedSamehElgedawy/deskbook.git
   cd deskbook
   ```

2. Add your Firebase Android config as `android/app/google-services.json`.

3. Generate the Firebase options file from it:

   ```bash
   node tools/gen_firebase_options.js android/app/google-services.json com.example.deskbook lib/firebase_options_app.dart appFirebaseOptions
   ```

4. Deploy the Firestore rules in `firebase/firestore.rules` to your project.

5. Install the dependencies and run:

   ```bash
   flutter pub get
   flutter run
   ```

## Usage

1. Open the app and tap **Create an account**, then choose **Book rooms** or **Manage rooms**.
2. **As an owner**: add an office (cover photo, map pin, opening hours), then add rooms with prices and photos.
3. **As a user**: search the Rooms tab, open a room, tap **Book this room**, pick a start time and a duration, then **Continue to payment**.
4. Open **Bookings** to see, open or cancel a booking. Owners see and cancel the bookings of their offices in their own Bookings tab.
5. Tap the heart on a room to save it in **Favourites**.

## Project Structure

```text
deskbook/
├── README.md                   # Project documentation
├── pubspec.yaml                # Dependencies
├── analysis_options.yaml       # Lint rules
├── docs/                       # Logo, screenshots and design notes
├── tools/                      # Node helper scripts (Firebase options, manifest patch)
├── firebase/                   # Firestore rules, indexes and rules tests
├── android/                    # Android project
├── test/                       # Unit and widget tests (mirrors lib/)
│
└── lib/
    ├── main.dart               # Entry point
    ├── bootstrap.dart          # App start-up
    ├── app.dart                # Root widget
    │
    ├── core/
    │   ├── config/             # App info
    │   ├── data/               # Firebase guard and shared data helpers
    │   ├── database/           # SQLite database
    │   ├── di/                 # get_it dependency injection
    │   ├── error/              # Exceptions and failures
    │   ├── format/             # Time formatting
    │   ├── location/           # Location, place search, open in maps
    │   ├── result/             # Result type (Success / Fail)
    │   ├── theme/              # Colors and theme
    │   ├── usecases/           # Base use case
    │   └── widgets/            # Shared widgets (loader, map, buttons)
    │
    └── features/
        ├── auth/               # Sign in, register, auth gate
        ├── home/               # User and owner home screens
        ├── rooms/              # Rooms list, room details, office map
        ├── offices/            # Office data and rules
        ├── bookings/           # Book, pay, my bookings, details
        ├── favourites/         # Saved rooms
        └── owner/              # Offices, rooms and bookings management
```

Each feature is split into `data/`, `domain/` and `presentation/`.

## Architecture

DeskBook follows Clean Architecture with three layers per feature:

- **Presentation** holds the pages, widgets and Cubits. Widgets only show state and call Cubit methods, with no business logic inside.
- **Domain** holds the entities, use cases and repository interfaces, with no Flutter or Firebase code.
- **Data** holds the models, the remote (Firestore) and local (SQLite) data sources, and the repository implementations (Repository Pattern).

Other points:

- **Dependency Injection** with `get_it` in `lib/core/di/injection_container.dart`.
- **Error handling**: data sources throw typed exceptions, repositories turn them into `Failure` objects, and the result is returned as `Success` or `Fail`.
- **Source of truth**: Firestore is the remote source, SQLite is the local cache and the store for favourites.

## Built With

- [Flutter](https://flutter.dev/) and Dart
- [flutter_bloc](https://pub.dev/packages/flutter_bloc): state management (Cubit)
- [get_it](https://pub.dev/packages/get_it): dependency injection
- [Firebase Authentication](https://firebase.google.com/products/auth) and [Cloud Firestore](https://firebase.google.com/products/firestore): remote data
- [sqflite](https://pub.dev/packages/sqflite): local storage
- [flutter_map](https://pub.dev/packages/flutter_map), latlong2, geolocator, geocoding: maps and location
- image_picker, url_launcher, google_fonts (Plus Jakarta Sans and Inter)

## Testing

```bash
flutter analyze
flutter test
```

The Firestore rules have their own tests in `firebase/rules_test` (run `npm install` and `npm test` there, with the Firebase emulator available).

## Limitations and Future Work

**Current limitations**

- Payment is a demo screen: no card is charged and nothing is stored.
- Built and tested for Android only; the local SQLite storage is set up for Android.


**Future work**

- Connect a real payment gateway
- Support iOS
- Push notifications for new, changed and cancelled bookings
- Ratings and reviews for rooms and offices

## Author

**AhmedSamehElgedawy**: Developer

## License

This project was created as a graduation project for educational purposes. You are free to use and modify it.
