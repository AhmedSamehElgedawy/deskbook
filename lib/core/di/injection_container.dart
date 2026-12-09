import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';
import 'package:image_picker/image_picker.dart';

import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/get_current_user.dart';
import '../../features/auth/domain/usecases/register.dart';
import '../../features/auth/domain/usecases/sign_in.dart';
import '../../features/auth/domain/usecases/sign_out.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/bookings/data/datasources/booking_remote_data_source.dart';
import '../../features/bookings/data/repositories/booking_repository_impl.dart';
import '../../features/bookings/domain/repositories/booking_repository.dart';
import '../../features/bookings/domain/usecases/cancel_booking.dart';
import '../../features/bookings/domain/usecases/create_booking.dart';
import '../../features/bookings/domain/usecases/get_availability.dart';
import '../../features/bookings/domain/usecases/get_bookings.dart';
import '../../features/bookings/presentation/cubit/book_room_cubit.dart';
import '../../features/bookings/presentation/cubit/my_bookings_cubit.dart';
import '../../features/favourites/data/datasources/favourite_local_data_source.dart';
import '../../features/favourites/data/repositories/favourite_repository_impl.dart';
import '../../features/favourites/domain/repositories/favourite_repository.dart';
import '../../features/favourites/domain/usecases/favourite_usecases.dart';
import '../../features/favourites/domain/usecases/get_favourite_rooms.dart';
import '../../features/favourites/presentation/cubit/favourites_cubit.dart';
import '../../features/offices/data/datasources/office_list_remote_data_source.dart';
import '../../features/offices/data/datasources/office_remote_data_source.dart';
import '../../features/offices/data/datasources/removal_remote_data_source.dart';
import '../../features/offices/data/repositories/office_directory_impl.dart';
import '../../features/offices/data/repositories/office_repository_impl.dart';
import '../../features/offices/data/repositories/removal_repository_impl.dart';
import '../../features/offices/domain/repositories/office_directory.dart';
import '../../features/offices/domain/repositories/office_repository.dart';
import '../../features/offices/domain/repositories/removal_repository.dart';
import '../../features/offices/domain/usecases/delete_listing.dart';
import '../../features/offices/domain/usecases/get_all_offices.dart';
import '../../features/offices/domain/usecases/manage_office.dart';
import '../../features/offices/domain/usecases/pick_office_cover.dart';
import '../../features/owner/presentation/cubit/office_form_cubit.dart';
import '../../features/owner/presentation/cubit/owner_bookings_cubit.dart';
import '../../features/owner/presentation/cubit/owner_offices_cubit.dart';
import '../../features/owner/presentation/cubit/owner_rooms_cubit.dart';
import '../../features/owner/presentation/cubit/room_form_cubit.dart';
import '../../features/rooms/data/datasources/room_local_data_source.dart';
import '../../features/rooms/data/datasources/room_remote_data_source.dart';
import '../../features/rooms/data/repositories/room_image_picker_impl.dart';
import '../../features/rooms/data/repositories/room_repository_impl.dart';
import '../../features/rooms/domain/repositories/room_image_picker.dart';
import '../../features/rooms/domain/repositories/room_repository.dart';
import '../../features/rooms/domain/usecases/filter_rooms.dart';
import '../../features/rooms/domain/usecases/get_office.dart';
import '../../features/rooms/domain/usecases/get_owned_offices.dart';
import '../../features/rooms/domain/usecases/get_rooms.dart';
import '../../features/rooms/domain/usecases/manage_room.dart';
import '../../features/rooms/domain/usecases/pick_room_images.dart';
import '../../features/rooms/presentation/cubit/office_info_cubit.dart';
import '../../features/rooms/presentation/cubit/rooms_cubit.dart';
import '../database/app_database.dart';
import '../location/geolocator_location_service.dart';
import '../location/location_service.dart';
import '../location/place_search.dart';

final GetIt sl = GetIt.instance;

void initDependencies() {
  sl.registerLazySingleton<FirebaseAuth>(() => FirebaseAuth.instance);
  sl.registerLazySingleton<FirebaseFirestore>(() => FirebaseFirestore.instance);
  sl.registerLazySingleton<AppDatabase>(() => AppDatabase());
  sl.registerLazySingleton<LocationService>(
    () => const GeolocatorLocationService(),
  );
  sl.registerLazySingleton<PlaceSearchService>(() => PhotonPlaceSearch());

  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(sl(), sl()),
  );
  sl.registerLazySingleton<RoomRemoteDataSource>(
    () => RoomRemoteDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<OfficeRemoteDataSource>(
    () => OfficeRemoteDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<RemovalRemoteDataSource>(
    () => RemovalRemoteDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<OfficeListRemoteDataSource>(
    () => OfficeListRemoteDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<RoomLocalDataSource>(
    () => RoomLocalDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<BookingRemoteDataSource>(
    () => BookingRemoteDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<FavouriteLocalDataSource>(
    () => FavouriteLocalDataSourceImpl(sl()),
  );

  sl.registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl()));
  sl.registerLazySingleton<RoomRepository>(
    () => RoomRepositoryImpl(sl(), sl()),
  );
  sl.registerLazySingleton<OfficeRepository>(
    () => OfficeRepositoryImpl(sl(), sl<RoomLocalDataSource>()),
  );
  sl.registerLazySingleton<RemovalRepository>(
    () => RemovalRepositoryImpl(sl(), sl<RoomLocalDataSource>()),
  );
  sl.registerLazySingleton<OfficeDirectory>(() => OfficeDirectoryImpl(sl()));
  sl.registerLazySingleton<RoomImagePicker>(
    () => RoomImagePickerImpl(ImagePicker()),
  );
  sl.registerLazySingleton<BookingRepository>(
    () => BookingRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<FavouriteRepository>(
    () => FavouriteRepositoryImpl(sl()),
  );

  sl.registerLazySingleton<Register>(() => Register(sl()));
  sl.registerLazySingleton<SignIn>(() => SignIn(sl()));
  sl.registerLazySingleton<SignOut>(() => SignOut(sl()));
  sl.registerLazySingleton<GetCurrentUser>(() => GetCurrentUser(sl()));

  sl.registerLazySingleton<GetRooms>(() => GetRooms(sl()));
  sl.registerLazySingleton<FilterRooms>(() => const FilterRooms());
  sl.registerLazySingleton<GetOffice>(() => GetOffice(sl()));
  sl.registerLazySingleton<GetOwnedOffices>(() => GetOwnedOffices(sl()));
  sl.registerLazySingleton<GetAllOffices>(() => GetAllOffices(sl()));
  sl.registerLazySingleton<AddOffice>(() => AddOffice(sl()));
  sl.registerLazySingleton<UpdateOffice>(() => UpdateOffice(sl()));
  sl.registerLazySingleton<PickOfficeCover>(() => PickOfficeCover(sl()));
  sl.registerLazySingleton<AddRoom>(() => AddRoom(sl()));
  sl.registerLazySingleton<UpdateRoom>(() => UpdateRoom(sl()));
  sl.registerLazySingleton<SetRoomActive>(() => SetRoomActive(sl()));
  sl.registerLazySingleton<DeleteRoom>(() => DeleteRoom(sl(), sl()));
  sl.registerLazySingleton<DeleteOffice>(() => DeleteOffice(sl(), sl()));
  sl.registerLazySingleton<PickRoomImages>(() => PickRoomImages(sl()));

  sl.registerLazySingleton<GetAvailability>(() => GetAvailability(sl()));
  sl.registerLazySingleton<CreateBooking>(() => CreateBooking(sl()));
  sl.registerLazySingleton<CancelBooking>(() => CancelBooking(sl(), sl()));
  sl.registerLazySingleton<GetMyBookings>(() => GetMyBookings(sl()));
  sl.registerLazySingleton<GetOfficeBookings>(() => GetOfficeBookings(sl()));

  sl.registerLazySingleton<AddFavourite>(() => AddFavourite(sl()));
  sl.registerLazySingleton<GetFavourites>(() => GetFavourites(sl()));
  sl.registerLazySingleton<UpdateFavouriteNote>(
    () => UpdateFavouriteNote(sl()),
  );
  sl.registerLazySingleton<RemoveFavourite>(() => RemoveFavourite(sl()));
  sl.registerLazySingleton<GetFavouriteRooms>(() => GetFavouriteRooms(sl()));

  sl.registerFactory<AuthCubit>(() => AuthCubit(sl(), sl(), sl(), sl()));
  sl.registerFactory<OfficeInfoCubit>(() => OfficeInfoCubit(sl()));
  sl.registerFactory<RoomsCubit>(
    () => RoomsCubit(
      sl(),
      sl(),
      getOffices: sl<GetAllOffices>(),
      location: sl<LocationService>(),
    ),
  );
  sl.registerFactoryParam<FavouritesCubit, String, void>(
    (userId, _) => FavouritesCubit(userId, sl(), sl(), sl(), sl()),
  );
  sl.registerFactory<BookRoomCubit>(() => BookRoomCubit(sl(), sl(), sl()));
  sl.registerFactory<MyBookingsCubit>(() => MyBookingsCubit(sl(), sl()));
  sl.registerFactory<OwnerOfficesCubit>(() => OwnerOfficesCubit(sl()));
  sl.registerFactory<OfficeFormCubit>(
    () => OfficeFormCubit(sl(), sl(), pickCover: sl<PickOfficeCover>()),
  );
  sl.registerFactory<OwnerRoomsCubit>(() => OwnerRoomsCubit(sl(), sl(), sl()));
  sl.registerFactory<OwnerBookingsCubit>(
    () => OwnerBookingsCubit(sl(), sl(), sl()),
  );
  sl.registerFactory<RoomFormCubit>(() => RoomFormCubit(sl(), sl(), sl()));
}
