import 'package:fe_mobile/core/network/api_exception.dart';
import 'package:fe_mobile/features/auth/models/auth_model.dart';
import 'package:fe_mobile/features/auth/repositories/auth_repository.dart';
import 'package:fe_mobile/features/booking_history/models/booking_history.dart';
import 'package:fe_mobile/features/booking_history/models/item_booking_history.dart';
import 'package:fe_mobile/features/booking_history/repositories/booking_history_repository.dart';
import 'package:fe_mobile/features/home/models/home_favorites.dart';
import 'package:fe_mobile/features/home/repositories/home_repository.dart';
import 'package:fe_mobile/features/inventory/models/inventory_item.dart';
import 'package:fe_mobile/features/inventory/repositories/inventory_repository.dart';
import 'package:fe_mobile/features/invoks_ai/models/ai_chat_response.dart';
import 'package:fe_mobile/features/invoks_ai/models/room_recommendation.dart';
import 'package:fe_mobile/features/invoks_ai/models/room_search_request.dart';
import 'package:fe_mobile/features/invoks_ai/repositories/invoks_ai_repository.dart';
import 'package:fe_mobile/features/notification/models/notification_model.dart';
import 'package:fe_mobile/features/notification/repositories/notification_repository.dart';
import 'package:fe_mobile/features/profile/models/user_profile.dart';
import 'package:fe_mobile/features/profile/repositories/profile_repository.dart';
import 'package:fe_mobile/features/room/models/room.dart';
import 'package:fe_mobile/features/room/repositories/room_repository.dart';
import 'package:fe_mobile/features/search/models/search_result.dart';
import 'package:fe_mobile/features/search/repositories/search_repository.dart';

import 'booking_history_dummy.dart';
import 'dummy_data.dart' as dummy;
import 'inventory_dummy.dart' as inv_dummy;
import 'item_booking_history_dummy.dart';
import 'notification_dummy.dart';

class DummyAuthRepository implements AuthRepository {
  static const String dummyOtp = '123456';
  static const String dummyResetToken = 'dummy-reset-token-32-characters-long';

  AuthUser? _currentUser;

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    final user = AuthUser(
      id: 1,
      fullName: 'Mahasiswa Dummy',
      email: email.trim(),
      role: 'user',
    );
    _currentUser = user;
    return user;
  }

  @override
  Future<AuthUser> register({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    return AuthUser(
      id: 2,
      fullName: fullName.trim(),
      email: email.trim(),
      role: 'user',
    );
  }

  @override
  Future<AuthUser> fetchMe() async {
    return _currentUser ??
        const AuthUser(
          id: 1,
          fullName: 'Mahasiswa Dummy',
          email: 'mahasiswa@invoks.ac.id',
          role: 'user',
        );
  }

  @override
  Future<String> forgotPassword(String email) async {
    return 'Jika email terdaftar, kode OTP 6 digit telah dikirim ke email Anda';
  }

  @override
  Future<String> verifyResetOtp({
    required String email,
    required String otp,
  }) async {
    if (otp.trim() != dummyOtp) {
      throw const ApiException('Kode OTP tidak valid', statusCode: 400);
    }
    return dummyResetToken;
  }

  @override
  Future<String> resetPassword({
    required String resetToken,
    required String newPassword,
    required String confirmPassword,
  }) async {
    return 'Kata sandi berhasil direset, silakan masuk dengan kata sandi baru';
  }

  @override
  Future<void> logout() async {
    _currentUser = null;
  }
}

class DummyBookingHistoryRepository implements BookingHistoryRepository {
  final List<BookingHistory> _rooms = List<BookingHistory>.from(
    roomBookingHistoryDummy,
  );
  final List<ItemBookingHistory> _items = List<ItemBookingHistory>.from(
    itemBookingHistoryDummy,
  );

  @override
  Future<List<BookingHistory>> fetchRoomBookings() async {
    return List<BookingHistory>.unmodifiable(_rooms);
  }

  @override
  Future<BookingHistory> fetchRoomBookingById(int id) async {
    final found = _rooms.where((b) => b.id == id);
    if (found.isNotEmpty) return found.first;
    throw const ApiException('Riwayat ruangan tidak ditemukan.', statusCode: 404);
  }

  @override
  Future<BookingHistory> cancelRoomBooking(int id) async {
    final idx = _rooms.indexWhere((b) => b.id == id);
    if (idx < 0) {
      throw const ApiException('Peminjaman ruangan tidak ditemukan', statusCode: 404);
    }
    if (_rooms[idx].isCancelled) {
      throw const ApiException('Peminjaman ruangan sudah dibatalkan', statusCode: 400);
    }
    final updated = _rooms[idx].copyWith(
      status: BookingStatus.completed,
      rawStatus: 'cancelled',
      timeStatus: 'cancelled',
      slots: const [],
      mergedSchedules: const [],
    );
    _rooms[idx] = updated;
    return updated;
  }

  @override
  Future<List<ItemBookingHistory>> fetchItemBorrowings() async {
    return List<ItemBookingHistory>.unmodifiable(_items);
  }

  @override
  Future<ItemBookingHistory> fetchItemBorrowingById(int id) async {
    final found = _items.where((b) => b.id == id);
    if (found.isNotEmpty) return found.first;
    throw const ApiException('Riwayat barang tidak ditemukan.', statusCode: 404);
  }

  @override
  Future<ItemBookingHistory> cancelItemBorrowing(int id) async {
    final idx = _items.indexWhere((b) => b.id == id);
    if (idx < 0) {
      throw const ApiException('Peminjaman barang tidak ditemukan', statusCode: 404);
    }
    if (_items[idx].isCancelled) {
      throw const ApiException('Peminjaman barang sudah dibatalkan', statusCode: 400);
    }
    final updatedUnits = _items[idx]
        .items
        .map(
          (u) => u.copyWith(
            headerStatus: 'cancelled',
            isOverdue: false,
            slots: const [],
            mergedSchedules: const [],
          ),
        )
        .toList();
    final updated = _items[idx].copyWith(
      status: BookingStatus.completed,
      rawStatus: 'cancelled',
      timeStatus: 'cancelled',
      hasOverdueUnits: false,
      items: updatedUnits,
      mergedSchedules: const [],
    );
    _items[idx] = updated;
    return updated;
  }
}

class DummyHomeRepository implements HomeRepository {
  @override
  Future<HomeFavorites> fetchFavorites({int limit = 3}) async {
    final rooms = <FavoriteRoom>[];
    for (var i = 0; i < dummy.topFavoriteRooms.length && i < limit; i++) {
      rooms.add(
        FavoriteRoom(
          room: dummy.topFavoriteRooms[i],
          bookingCount: limit - i,
        ),
      );
    }

    final items = <FavoriteItem>[];
    for (var i = 0; i < dummy.topFavoriteItems.length && i < limit; i++) {
      items.add(
        FavoriteItem(
          item: dummy.topFavoriteItems[i],
          borrowCount: limit - i,
        ),
      );
    }

    return HomeFavorites(rooms: rooms, items: items);
  }
}

class DummyInventoryRepository implements InventoryRepository {
  @override
  Future<List<ItemCategory>> fetchCategories() async {
    return const [
      ItemCategory(id: 1, name: 'Furnitur', slug: 'furnitur'),
      ItemCategory(id: 2, name: 'Elektronik', slug: 'elektronik'),
    ];
  }

  @override
  Future<List<InventoryItem>> fetchItems({
    int? categoryId,
    String? q,
  }) async {
    final all = categoryId == 1
        ? inv_dummy.furnitureItems
        : categoryId == 2
            ? inv_dummy.electronicItems
            : [...inv_dummy.furnitureItems, ...inv_dummy.electronicItems];

    if (q == null || q.trim().isEmpty) return all;
    final lower = q.trim().toLowerCase();
    return all.where((i) => i.name.toLowerCase().contains(lower)).toList();
  }

  @override
  Future<InventoryItem> fetchItemById(int id) async {
    final all = [...inv_dummy.furnitureItems, ...inv_dummy.electronicItems];
    final found = all.where((i) => i.numericId == id || i.id == '$id');
    if (found.isNotEmpty) return found.first;
    throw const ApiException('Barang tidak ditemukan.', statusCode: 404);
  }

  @override
  Future<ItemUnitAvailabilityDay> fetchUnitDayAvailability(
    int unitId,
    String date,
  ) async {
    throw const ApiException('Dummy tidak mendukung availability API.');
  }

  @override
  Future<ItemUnitMonthAvailability> fetchUnitMonthAvailability(
    int unitId,
    String month,
  ) async {
    throw const ApiException('Dummy tidak mendukung availability API.');
  }

  @override
  Future<ItemBorrowingResult> createBorrowing(
    ItemBorrowingRequest request, {
    String? idempotencyKey,
  }) async {
    throw const ApiException('Dummy tidak mendukung submit peminjaman.');
  }
}

class DummyInvoksAiRepository implements InvoksAiRepository {
  @override
  Future<List<AiRoomRecommendation>> getRecommendations(
    RoomSearchRequest request,
  ) async {
    await Future.delayed(const Duration(milliseconds: 600));

    final participants = request.participants;
    final activity = request.activityType;

    final allRooms = <({Room room, String building, String floor})>[];

    for (final building in dummy.buildingNames) {
      final floors = dummy.roomsByFloor(building);
      for (final floorEntry in floors.entries) {
        final floor = floorEntry.key;
        for (final room in floorEntry.value) {
          allRooms.add((room: room, building: building, floor: floor));
        }
      }
    }

    final qualified = allRooms.where((item) {
      return item.room.capacityMax >= participants;
    }).toList();

    if (qualified.isEmpty) {
      return [];
    }

    qualified.sort((a, b) {
      final aDiff = (a.room.capacityMax - participants).abs();
      final bDiff = (b.room.capacityMax - participants).abs();
      return aDiff.compareTo(bDiff);
    });

    final results = <AiRoomRecommendation>[];

    for (int i = 0; i < qualified.length && i < 3; i++) {
      final item = qualified[i];
      final isBest = (i == 0);

      final reasons = <String>[];
      if (item.room.capacityMin <= participants &&
          participants <= item.room.capacityMax) {
        reasons.add('Ideal untuk $participants peserta.');
      } else {
        reasons.add('Kapasitas fleksibel untuk kegiatan ini.');
      }

      reasons.add('Mendukung kegiatan $activity.');

      if (activity == 'Seminar' || activity == 'Sidang') {
        reasons.add('Dilengkapi proyektor dan sound system.');
      } else if (activity == 'Kuliah') {
        reasons.add('Dilengkapi papan tulis dan proyektor.');
      } else {
        reasons.add('Suasana kondusif dan meja rapat nyaman.');
      }

      if (!isBest && item.room.capacityMax > participants * 1.5) {
        reasons.insert(
          0,
          'Alternatif untuk kegiatan yang membutuhkan area lebih luas.',
        );
      }

      final facilities = <String>[
        'AC',
        'Proyektor',
        if (item.room.capacityMax >= 50) 'Sound System',
        if (activity == 'Kuliah') 'Whiteboard',
      ];

      results.add(
        AiRoomRecommendation(
          room: item.room,
          buildingName: item.building,
          floorName: item.floor,
          isBestMatch: isBest,
          reasons: reasons,
          facilities: facilities,
        ),
      );
    }

    return results;
  }

  @override
  Future<AiChatResponse> chatForm(RoomSearchRequest request) async {
    final recs = await getRecommendations(request);
    if (recs.isEmpty) {
      return const AiChatResponse(
        status: 'no_match',
        message:
            'Mohon maaf, belum ada ruangan yang sesuai dengan kriteria yang dicari.',
      );
    }
    return AiChatResponse(
      status: 'ok',
      recommendations: recs,
    );
  }

  @override
  Future<AiChatResponse> chatText(
    String text, {
    AiDraftState? draft,
  }) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return const AiChatResponse(
      status: 'ai_unavailable',
      message:
          'Silakan gunakan formulir pencarian ruangan untuk mendapatkan rekomendasi.',
    );
  }
}

class DummyNotificationRepository implements NotificationRepository {
  List<InvoksNotification> _items = List<InvoksNotification>.from(
    notificationDummy,
  );

  @override
  Future<NotificationListResult> fetch({
    bool? isRead,
    int limit = 20,
    int offset = 0,
  }) async {
    final filtered = isRead == null
        ? _items
        : _items.where((n) => n.isRead == isRead).toList();
    final unread = _items.where((n) => !n.isRead).length;
    return NotificationListResult(
      notifications: filtered.skip(offset).take(limit).toList(),
      unreadCount: unread,
      pagination: NotificationPagination(
        total: filtered.length,
        limit: limit,
        offset: offset,
      ),
    );
  }

  @override
  Future<InvoksNotification> markRead(int id) async {
    final idx = _items.indexWhere((n) => n.numericId == id || n.id == '$id');
    if (idx < 0) {
      throw const ApiException('Notifikasi tidak ditemukan', statusCode: 404);
    }
    _items[idx] = _items[idx].copyWith(isRead: true);
    return _items[idx];
  }

  @override
  Future<void> markAllRead() async {
    _items = _items.map((n) => n.copyWith(isRead: true)).toList();
  }
}

class DummyProfileRepository implements ProfileRepository {
  @override
  Future<UserProfile> fetchProfile() async {
    return dummy.userProfileNotifier.value;
  }

  @override
  Future<UserProfile> updateProfile(Map<String, dynamic> changedFields) async {
    final current = dummy.userProfileNotifier.value;
    return current.copyWith(
      name: changedFields['fullName'] as String?,
      phone: changedFields['phone'] as String?,
    );
  }

  @override
  Future<UserProfile> uploadAvatar({
    required String filename,
    required List<int> bytes,
    String? mimeType,
  }) async {
    return dummy.userProfileNotifier.value;
  }
}

class DummyRoomRepository implements RoomRepository {
  @override
  Future<List<Building>> fetchBuildings() async {
    return List<Building>.generate(
      dummy.buildingNames.length,
      (i) => Building(id: i + 1, name: dummy.buildingNames[i]),
    );
  }

  @override
  Future<List<Room>> fetchRooms({
    int? buildingId,
    String? floor,
    String? q,
  }) async {
    final buildings = await fetchBuildings();
    final targetBuilding = buildingId != null
        ? buildings.where((b) => b.id == buildingId).firstOrNull
        : null;

    final results = <Room>[];
    final targetNames = targetBuilding != null
        ? [targetBuilding.name]
        : dummy.buildingNames;

    for (final bName in targetNames) {
      final bObj = buildings.firstWhere((b) => b.name == bName);
      final floors = dummy.roomsByFloor(bName);
      for (final entry in floors.entries) {
        if (floor != null && entry.key != floor) continue;
        for (final r in entry.value) {
          if (q != null &&
              q.trim().isNotEmpty &&
              !r.name.toLowerCase().contains(q.trim().toLowerCase())) {
            continue;
          }
          results.add(
            Room(
              id: r.id,
              name: r.name,
              capacityMin: r.capacityMin,
              capacityMax: r.capacityMax,
              imagePath: r.imagePath,
              buildingId: bObj.id,
              building: bObj,
              floor: entry.key,
            ),
          );
        }
      }
    }
    return results;
  }

  @override
  Future<Room> fetchRoomById(int id) async {
    final all = await fetchRooms();
    return all.firstWhere(
      (r) => r.numericId == id,
      orElse: () => all.first,
    );
  }

  @override
  Future<RoomAvailabilityDay> fetchDayAvailability(
    int roomId,
    String date,
  ) async {
    final slots = List<RoomSlotAvailability>.generate(12, (i) {
      final h = 7 + i;
      final start = '${date}T${h.toString().padLeft(2, '0')}:00:00+07:00';
      final end = '${date}T${(h + 1).toString().padLeft(2, '0')}:00:00+07:00';
      return RoomSlotAvailability(
        startAt: start,
        endAt: end,
        status: RoomSlotStatus.available,
        hour: h,
      );
    });
    return RoomAvailabilityDay(
      roomId: roomId,
      date: date,
      bookable: true,
      slots: slots,
    );
  }

  @override
  Future<RoomMonthAvailability> fetchMonthAvailability(
    int roomId,
    String month,
  ) async {
    return RoomMonthAvailability(
      roomId: roomId,
      month: month,
      bookable: true,
      days: const [],
    );
  }

  @override
  Future<RoomBookingResult> createBooking(
    RoomBookingRequest request, {
    String? idempotencyKey,
  }) async {
    return RoomBookingResult(
      id: 1,
      bookingCode: 'RB-DUMMY-0001',
      roomId: request.roomId,
      activityName: request.activityName,
      activityDescription: request.activityDescription,
      organizer: request.organizer,
      participantCount: request.participantCount,
      picName: request.picName,
      picPhone: request.picPhone,
      status: 'booked',
      slots: request.slots
          .map(
            (s) => RoomBookingSlotResult(
              startAt: '$s:00+07:00',
              endAt: '$s:00+07:00',
            ),
          )
          .toList(),
    );
  }
}

class DummySearchRepository implements SearchRepository {
  @override
  Future<SearchOutcome> search({
    required String query,
    SearchFilter filter = SearchFilter.all,
  }) async {
    final normalizedQuery = query.trim().toLowerCase();
    final rooms = <SearchResult>[];
    final items = <SearchResult>[];

    if (filter == SearchFilter.all || filter == SearchFilter.room) {
      for (final building in dummy.buildingNames) {
        final floors = dummy.roomsByFloor(building);
        for (final floorEntry in floors.entries) {
          final floorName = floorEntry.key;
          for (final room in floorEntry.value) {
            final fullName = '$building ${room.name}'.toLowerCase();
            final searchable =
                '$fullName $floorName ${room.capacityLabel}'.toLowerCase();

            if (normalizedQuery.isEmpty ||
                searchable.contains(normalizedQuery)) {
              rooms.add(
                SearchResult(
                  type: SearchResultType.room,
                  id: int.tryParse(room.id) ?? room.id.hashCode,
                  title: '$building • ${room.name}',
                  subtitle: '$floorName • ${room.capacityLabel}',
                  imagePath: room.imagePath,
                  categoryLabel: 'Ruangan',
                  room: room,
                  buildingName: building,
                  floorName: floorName,
                ),
              );
            }
          }
        }
      }
    }

    if (filter == SearchFilter.all || filter == SearchFilter.inventory) {
      void collectItems(List<InventoryItem> source, String category) {
        for (final item in source) {
          final unitCodes = item.units.map((u) => u.code).join(' ');
          final searchable = '${item.name} $category $unitCodes'.toLowerCase();

          if (normalizedQuery.isEmpty ||
              searchable.contains(normalizedQuery)) {
            items.add(
              SearchResult(
                type: SearchResultType.item,
                id: int.tryParse(item.id) ?? item.id.hashCode,
                title: item.name,
                subtitle:
                    '$category • ${item.availableUnits}/${item.totalUnits} unit tersedia',
                imagePath: item.imagePath,
                categoryLabel: category,
                availableUnits: item.availableUnits,
                totalUnits: item.totalUnits,
                inventoryItem: item,
              ),
            );
          }
        }
      }

      collectItems(inv_dummy.electronicItems, 'Elektronik');
      collectItems(inv_dummy.furnitureItems, 'Furnitur');
    }

    return SearchOutcome(rooms: rooms, items: items);
  }
}
