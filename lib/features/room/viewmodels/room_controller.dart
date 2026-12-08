import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/room.dart';
import '../repositories/room_repository.dart';

enum RoomLoadState { idle, loading, success, empty, error }

int _compareFloorsNaturally(String a, String b) {
  final al = a.trim().toLowerCase();
  final bl = b.trim().toLowerCase();
  if (al == bl) return 0;
  if (al == 'basement') return -1;
  if (bl == 'basement') return 1;

  final aNum = int.tryParse(al.replaceAll(RegExp(r'[^0-9]'), ''));
  final bNum = int.tryParse(bl.replaceAll(RegExp(r'[^0-9]'), ''));
  if (aNum != null && bNum != null && aNum != bNum) {
    return aNum.compareTo(bNum);
  }
  return al.compareTo(bl);
}

String formatDateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String formatMonthKey(DateTime month) {
  final y = month.year.toString().padLeft(4, '0');
  final m = month.month.toString().padLeft(2, '0');
  return '$y-$m';
}

class RoomListController extends ChangeNotifier {
  RoomListController({RoomRepository? repository})
      : _repository = repository ?? ApiRoomRepository();

  final RoomRepository _repository;

  RoomLoadState _state = RoomLoadState.idle;
  RoomLoadState get state => _state;

  List<Building> _buildings = const [];
  List<Building> get buildings => List.unmodifiable(_buildings);

  int? _selectedBuildingId;
  int? get selectedBuildingId => _selectedBuildingId;

  String? _selectedFloor;
  String? get selectedFloor => _selectedFloor;

  List<String> _availableFloors = const [];
  List<String> get availableFloors => List.unmodifiable(_availableFloors);

  List<Room> _rooms = const [];
  List<Room> get rooms => List.unmodifiable(_rooms);

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  int _requestSeq = 0;
  bool _disposed = false;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> loadInitial() async {
    final seq = ++_requestSeq;
    _state = RoomLoadState.loading;
    _errorMessage = null;
    _safeNotify();

    try {
      final buildings = await _repository.fetchBuildings();
      if (_disposed || seq != _requestSeq) return;

      _buildings = buildings;
      if (buildings.isEmpty) {
        _rooms = const [];
        _availableFloors = const [];
        _state = RoomLoadState.empty;
        _safeNotify();
        return;
      }

      _selectedBuildingId ??= buildings.first.id;
      await _fetchRoomsForSelection(seq, updateFloorsList: true);
    } on ApiException catch (e) {
      if (_disposed || seq != _requestSeq) return;
      _errorMessage = e.message;
      _state = RoomLoadState.error;
      _safeNotify();
    } catch (_) {
      if (_disposed || seq != _requestSeq) return;
      _errorMessage = 'Gagal memuat daftar ruangan. Silakan coba lagi.';
      _state = RoomLoadState.error;
      _safeNotify();
    }
  }

  Future<void> selectBuilding(int buildingId) async {
    if (_selectedBuildingId == buildingId && _state != RoomLoadState.error) {
      return;
    }
    _selectedBuildingId = buildingId;
    _selectedFloor = null;
    _availableFloors = const [];
    final seq = ++_requestSeq;
    _state = RoomLoadState.loading;
    _errorMessage = null;
    _safeNotify();

    await _fetchRoomsForSelection(seq, updateFloorsList: true);
  }

  Future<void> selectFloor(String? floor) async {
    if (_selectedFloor == floor) return;
    _selectedFloor = floor;
    final seq = ++_requestSeq;
    _state = RoomLoadState.loading;
    _errorMessage = null;
    _safeNotify();

    await _fetchRoomsForSelection(seq, updateFloorsList: false);
  }

  Future<void> retry() async {
    if (_buildings.isEmpty) {
      await loadInitial();
      return;
    }
    final seq = ++_requestSeq;
    _state = RoomLoadState.loading;
    _errorMessage = null;
    _safeNotify();
    await _fetchRoomsForSelection(seq, updateFloorsList: _availableFloors.isEmpty);
  }

  Future<void> _fetchRoomsForSelection(
    int seq, {
    required bool updateFloorsList,
  }) async {
    try {
      final fetched = await _repository.fetchRooms(
        buildingId: _selectedBuildingId,
        floor: _selectedFloor,
      );
      if (_disposed || seq != _requestSeq) return;

      _rooms = fetched;
      if (updateFloorsList) {
        final floors = fetched
            .map((r) => r.floor.trim())
            .where((f) => f.isNotEmpty)
            .toSet()
            .toList()
          ..sort(_compareFloorsNaturally);
        _availableFloors = floors;
      }

      _state = fetched.isEmpty ? RoomLoadState.empty : RoomLoadState.success;
      _safeNotify();
    } on ApiException catch (e) {
      if (_disposed || seq != _requestSeq) return;
      _errorMessage = e.message;
      _state = RoomLoadState.error;
      _safeNotify();
    } catch (_) {
      if (_disposed || seq != _requestSeq) return;
      _errorMessage = 'Gagal memuat daftar ruangan. Silakan coba lagi.';
      _state = RoomLoadState.error;
      _safeNotify();
    }
  }

  Map<String, List<Room>> get groupedRoomsByFloor {
    final map = <String, List<Room>>{};
    for (final room in _rooms) {
      final key = room.floorDisplayLabel;
      map.putIfAbsent(key, () => []).add(room);
    }
    return map;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class RoomDetailController extends ChangeNotifier {
  RoomDetailController({RoomRepository? repository})
      : _repository = repository ?? ApiRoomRepository();

  final RoomRepository _repository;

  RoomLoadState _state = RoomLoadState.idle;
  RoomLoadState get state => _state;

  Room? _room;
  Room? get room => _room;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _disposed = false;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> loadRoom(int roomId, {Room? initialRoom}) async {
    if (initialRoom != null) {
      _room = initialRoom;
      _state = RoomLoadState.success;
      _errorMessage = null;
      _safeNotify();
    } else {
      _state = RoomLoadState.loading;
      _errorMessage = null;
      _safeNotify();
    }

    if (roomId <= 0) {
      if (_room == null) {
        _errorMessage = 'ID ruangan tidak valid.';
        _state = RoomLoadState.error;
        _safeNotify();
      }
      return;
    }

    try {
      final fetched = await _repository.fetchRoomById(roomId);
      if (_disposed) return;
      _room = fetched;
      _state = RoomLoadState.success;
      _errorMessage = null;
      _safeNotify();
    } on ApiException catch (e) {
      if (_disposed) return;
      if (_room == null) {
        _errorMessage = e.message;
        _state = RoomLoadState.error;
        _safeNotify();
      }
    } catch (_) {
      if (_disposed) return;
      if (_room == null) {
        _errorMessage = 'Gagal memuat detail ruangan.';
        _state = RoomLoadState.error;
        _safeNotify();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class RoomScheduleController extends ChangeNotifier {
  RoomScheduleController({RoomRepository? repository})
      : _repository = repository ?? ApiRoomRepository();

  static const int maxSlotsPerBooking = 50;
  static const int maxAdvanceMonths = 12;

  final RoomRepository _repository;

  bool _isLoadingMonth = false;
  bool get isLoadingMonth => _isLoadingMonth;

  bool _isLoadingDay = false;
  bool get isLoadingDay => _isLoadingDay;

  bool _bookable = true;
  bool get bookable => _bookable;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  final Map<String, RoomMonthDay> _monthDaysByDate = {};
  final Map<String, List<RoomSlotAvailability>> _daySlotsByDate = {};

  final List<DateTime> _selectedDates = [];
  List<DateTime> get selectedDates => List.unmodifiable(_selectedDates);

  final Map<String, Set<int>> _selectedHoursByDate = {};

  bool _disposed = false;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  RoomMonthDay? getMonthDay(DateTime date) =>
      _monthDaysByDate[formatDateKey(date)];

  List<RoomSlotAvailability> getDaySlots(DateTime date) =>
      _daySlotsByDate[formatDateKey(date)] ?? const [];

  Set<int> getSelectedHours(DateTime date) =>
      _selectedHoursByDate[formatDateKey(date)] ?? const <int>{};

  int get totalSelectedSlots {
    var total = 0;
    for (final hours in _selectedHoursByDate.values) {
      total += hours.length;
    }
    return total;
  }

  bool get hasDates => _selectedDates.isNotEmpty;

  bool get hasCompleteHours {
    if (_selectedDates.isEmpty) return false;
    return _selectedDates.every((d) => getSelectedHours(d).isNotEmpty);
  }

  bool canNavigateToMonth(DateTime targetMonth, DateTime currentMonth) {
    final diff = (targetMonth.year - currentMonth.year) * 12 +
        (targetMonth.month - currentMonth.month);
    return diff >= 0 && diff <= maxAdvanceMonths;
  }

  Future<void> loadMonth(int roomId, DateTime month) async {
    _isLoadingMonth = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final result = await _repository.fetchMonthAvailability(
        roomId,
        formatMonthKey(month),
      );
      if (_disposed) return;
      _bookable = result.bookable;
      for (final day in result.days) {
        _monthDaysByDate[day.date] = day;
      }
    } on ApiException catch (e) {
      if (_disposed) return;
      _errorMessage = e.message;
    } catch (_) {
      if (_disposed) return;
      _errorMessage = 'Gagal memuat kalender ketersediaan ruangan.';
    } finally {
      _isLoadingMonth = false;
      _safeNotify();
    }
  }

  Future<void> loadSelectedDatesAvailability(int roomId) async {
    if (_selectedDates.isEmpty) return;
    _isLoadingDay = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final results = await Future.wait(
        _selectedDates.map(
          (d) => _repository.fetchDayAvailability(roomId, formatDateKey(d)),
        ),
      );
      if (_disposed) return;

      for (final dayRes in results) {
        _bookable = dayRes.bookable;
        _daySlotsByDate[dayRes.date] = dayRes.slots;

        // Bersihkan jam yang ternyata sudah tidak available (mis. setelah 409)
        final availableHours = dayRes.slots
            .where((s) => s.isAvailable)
            .map((s) => s.hour)
            .toSet();
        final selected = _selectedHoursByDate[dayRes.date];
        if (selected != null) {
          selected.removeWhere((h) => !availableHours.contains(h));
        }
      }
    } on ApiException catch (e) {
      if (_disposed) return;
      _errorMessage = e.message;
    } catch (_) {
      if (_disposed) return;
      _errorMessage = 'Gagal memuat slot jam ruangan.';
    } finally {
      _isLoadingDay = false;
      _safeNotify();
    }
  }

  Future<void> refreshAll(int roomId, DateTime visibleMonth) async {
    await loadMonth(roomId, visibleMonth);
    await loadSelectedDatesAvailability(roomId);
  }

  bool isDateSelectable(DateTime date) {
    if (!_bookable) return false;
    final info = getMonthDay(date);
    if (info == null) return false;
    return info.status == RoomMonthDayStatus.open ||
        info.status == RoomMonthDayStatus.limited;
  }

  void toggleDate(DateTime date) {
    if (!isDateSelectable(date)) return;
    final key = formatDateKey(date);
    final existingIdx =
        _selectedDates.indexWhere((d) => formatDateKey(d) == key);

    if (existingIdx >= 0) {
      _selectedDates.removeAt(existingIdx);
      _selectedHoursByDate.remove(key);
    } else {
      _selectedDates.add(DateTime(date.year, date.month, date.day));
      _selectedDates.sort();
      _selectedHoursByDate.putIfAbsent(key, () => <int>{});
    }
    _safeNotify();
  }

  /// Mengembalikan pesan error jika gagal memilih (mis. batas 50 slot), atau null jika sukses.
  String? toggleHour(DateTime date, int hour) {
    if (!_bookable) {
      return 'Ruangan sedang tidak dapat dipinjam.';
    }

    final slots = getDaySlots(date);
    final slot = slots.where((s) => s.hour == hour).firstOrNull;
    if (slot == null || !slot.isAvailable) {
      return null;
    }

    final key = formatDateKey(date);
    final chosen = _selectedHoursByDate.putIfAbsent(key, () => <int>{});

    if (chosen.contains(hour)) {
      chosen.remove(hour);
    } else {
      if (totalSelectedSlots >= maxSlotsPerBooking) {
        return 'Maksimal $maxSlotsPerBooking slot per pemesanan.';
      }
      chosen.add(hour);
    }
    _safeNotify();
    return null;
  }

  Map<DateTime, List<int>> buildScheduleMap() {
    final map = <DateTime, List<int>>{};
    for (final date in _selectedDates) {
      final hours = getSelectedHours(date).toList()..sort();
      if (hours.isNotEmpty) {
        map[date] = hours;
      }
    }
    return map;
  }

  /// Menghasilkan daftar slot per jam dalam format "YYYY-MM-DDTHH:mm" (WIB, tanpa Z).
  List<String> buildSlotStrings() {
    final result = <String>[];
    final seen = <String>{};
    for (final date in _selectedDates) {
      final dateStr = formatDateKey(date);
      final hours = getSelectedHours(date).toList()..sort();
      for (final h in hours) {
        final slot = '${dateStr}T${h.toString().padLeft(2, '0')}:00';
        if (seen.add(slot)) {
          result.add(slot);
        }
      }
    }
    return result;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class RoomBookingController extends ChangeNotifier {
  RoomBookingController({RoomRepository? repository})
      : _repository = repository ?? ApiRoomRepository();

  final RoomRepository _repository;

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _isConflictError = false;
  bool get isConflictError => _isConflictError;

  String? _activeIdempotencyKey;
  String? _lastPayloadSignature;

  @visibleForTesting
  String? get currentIdempotencyKey => _activeIdempotencyKey;

  bool _disposed = false;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  Future<RoomBookingResult?> submitBooking(RoomBookingRequest request) async {
    if (_isSubmitting) return null;

    final signature = jsonEncode(request.toJson());
    if (_activeIdempotencyKey == null || _lastPayloadSignature != signature) {
      _activeIdempotencyKey = generateIdempotencyKey();
      _lastPayloadSignature = signature;
    }

    _isSubmitting = true;
    _errorMessage = null;
    _isConflictError = false;
    _safeNotify();

    try {
      final result = await _repository.createBooking(
        request,
        idempotencyKey: _activeIdempotencyKey,
      );
      if (_disposed) return result;

      // Reset key setelah booking sukses agar booking berikutnya memakai key baru
      _activeIdempotencyKey = null;
      _lastPayloadSignature = null;
      return result;
    } on ApiException catch (e) {
      if (_disposed) return null;
      _isConflictError = e.statusCode == 409;

      if (e.errors != null && e.errors!.isNotEmpty) {
        _errorMessage = e.errors!.values.map((v) => v.toString()).join('\n');
      } else {
        _errorMessage = e.message;
      }

      // Error 4xx (bukan network/5xx): key tidak di-cache backend, reset key
      if (e.statusCode != null && e.statusCode! >= 400 && e.statusCode! < 500) {
        _activeIdempotencyKey = null;
        _lastPayloadSignature = null;
      }
      return null;
    } catch (_) {
      if (_disposed) return null;
      _errorMessage = 'Gagal mengirim pemesanan ruangan. Silakan coba lagi.';
      return null;
    } finally {
      _isSubmitting = false;
      _safeNotify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
