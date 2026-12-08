import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../room/viewmodels/room_controller.dart'
    show formatDateKey, formatMonthKey;
import '../models/inventory_item.dart';
import '../repositories/inventory_repository.dart';

export '../../room/viewmodels/room_controller.dart'
    show formatDateKey, formatMonthKey;

enum InventoryLoadState { idle, loading, success, empty, error }

class InventoryListController extends ChangeNotifier {
  InventoryListController({InventoryRepository? repository})
      : _repository = repository ?? ApiInventoryRepository();

  final InventoryRepository _repository;

  InventoryLoadState _state = InventoryLoadState.idle;
  InventoryLoadState get state => _state;

  List<ItemCategory> _categories = const [];
  List<ItemCategory> get categories => List.unmodifiable(_categories);

  int? _selectedCategoryId;
  int? get selectedCategoryId => _selectedCategoryId;

  List<InventoryItem> _items = const [];
  List<InventoryItem> get items => List.unmodifiable(_items);

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  int _requestSeq = 0;
  bool _disposed = false;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> loadInitial() async {
    final seq = ++_requestSeq;
    _state = InventoryLoadState.loading;
    _errorMessage = null;
    _safeNotify();

    try {
      final categories = await _repository.fetchCategories();
      if (_disposed || seq != _requestSeq) return;

      _categories = categories;
      if (categories.isEmpty) {
        _items = const [];
        _state = InventoryLoadState.empty;
        _safeNotify();
        return;
      }

      _selectedCategoryId ??= categories.first.id;
      await _fetchItemsForSelection(seq);
    } on ApiException catch (e) {
      if (_disposed || seq != _requestSeq) return;
      _errorMessage = e.message;
      _state = InventoryLoadState.error;
      _safeNotify();
    } catch (_) {
      if (_disposed || seq != _requestSeq) return;
      _errorMessage = 'Gagal memuat kategori barang.';
      _state = InventoryLoadState.error;
      _safeNotify();
    }
  }

  Future<void> selectCategory(int categoryId) async {
    if (_selectedCategoryId == categoryId &&
        _state == InventoryLoadState.success) {
      return;
    }
    _selectedCategoryId = categoryId;
    final seq = ++_requestSeq;
    _state = InventoryLoadState.loading;
    _errorMessage = null;
    _safeNotify();

    await _fetchItemsForSelection(seq);
  }

  Future<void> retry() async {
    if (_categories.isEmpty) {
      await loadInitial();
      return;
    }
    final seq = ++_requestSeq;
    _state = InventoryLoadState.loading;
    _errorMessage = null;
    _safeNotify();
    await _fetchItemsForSelection(seq);
  }

  Future<void> _fetchItemsForSelection(int seq) async {
    try {
      final items = await _repository.fetchItems(
        categoryId: _selectedCategoryId,
      );
      if (_disposed || seq != _requestSeq) return;

      _items = items;
      _state =
          items.isEmpty ? InventoryLoadState.empty : InventoryLoadState.success;
      _safeNotify();
    } on ApiException catch (e) {
      if (_disposed || seq != _requestSeq) return;
      _errorMessage = e.message;
      _state = InventoryLoadState.error;
      _safeNotify();
    } catch (_) {
      if (_disposed || seq != _requestSeq) return;
      _errorMessage = 'Gagal memuat daftar barang.';
      _state = InventoryLoadState.error;
      _safeNotify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class InventoryDetailController extends ChangeNotifier {
  InventoryDetailController({InventoryRepository? repository})
      : _repository = repository ?? ApiInventoryRepository();

  final InventoryRepository _repository;

  InventoryLoadState _state = InventoryLoadState.idle;
  InventoryLoadState get state => _state;

  InventoryItem? _item;
  InventoryItem? get item => _item;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _disposed = false;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> loadItem(int? itemId, {InventoryItem? initialItem}) async {
    if (initialItem != null) {
      _item = initialItem;
      _state = InventoryLoadState.success;
      _errorMessage = null;
      _safeNotify();
    } else {
      _state = InventoryLoadState.loading;
      _errorMessage = null;
      _safeNotify();
    }

    final resolvedId = itemId ?? initialItem?.numericId ?? 0;
    if (resolvedId <= 0) {
      if (_item == null) {
        _errorMessage = 'ID barang tidak valid.';
        _state = InventoryLoadState.error;
        _safeNotify();
      }
      return;
    }

    try {
      final fresh = await _repository.fetchItemById(resolvedId);
      if (_disposed) return;
      _item = fresh;
      _state = InventoryLoadState.success;
      _errorMessage = null;
      _safeNotify();
    } on ApiException catch (e) {
      if (_disposed) return;
      if (_item == null) {
        _errorMessage = e.message;
        _state = InventoryLoadState.error;
        _safeNotify();
      }
    } catch (_) {
      if (_disposed) return;
      if (_item == null) {
        _errorMessage = 'Gagal memuat detail barang.';
        _state = InventoryLoadState.error;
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

class InventoryScheduleController extends ChangeNotifier {
  InventoryScheduleController({InventoryRepository? repository})
      : _repository = repository ?? ApiInventoryRepository();

  static const int maxSlotsPerUnit = 50;
  static const int maxAdvanceMonths = 12;

  final InventoryRepository _repository;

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

  void seedInitialSchedule(Map<DateTime, List<int>>? initialSchedule) {
    if (initialSchedule == null || initialSchedule.isEmpty) return;
    _selectedDates.clear();
    _selectedHoursByDate.clear();

    for (final entry in initialSchedule.entries) {
      final date = DateTime(entry.key.year, entry.key.month, entry.key.day);
      final key = formatDateKey(date);
      final validHours = entry.value
          .where((h) => h >= 7 && h <= 18)
          .toSet();
      if (validHours.isEmpty) continue;
      if (!_selectedDates.any((d) => formatDateKey(d) == key)) {
        _selectedDates.add(date);
      }
      _selectedHoursByDate[key] = validHours;
    }
    _selectedDates.sort();
  }

  Future<void> loadMonth(int unitId, DateTime month) async {
    _isLoadingMonth = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final result = await _repository.fetchUnitMonthAvailability(
        unitId,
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
      _errorMessage = 'Gagal memuat kalender ketersediaan unit.';
    } finally {
      _isLoadingMonth = false;
      _safeNotify();
    }
  }

  Future<void> loadSelectedDatesAvailability(int unitId) async {
    if (_selectedDates.isEmpty) return;
    _isLoadingDay = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final results = await Future.wait(
        _selectedDates.map(
          (d) => _repository.fetchUnitDayAvailability(unitId, formatDateKey(d)),
        ),
      );
      if (_disposed) return;

      for (final dayRes in results) {
        _bookable = dayRes.bookable;
        _daySlotsByDate[dayRes.date] = dayRes.slots;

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
      _errorMessage = 'Gagal memuat slot jam unit.';
    } finally {
      _isLoadingDay = false;
      _safeNotify();
    }
  }

  Future<void> refreshAll(int unitId, DateTime visibleMonth) async {
    await loadMonth(unitId, visibleMonth);
    await loadSelectedDatesAvailability(unitId);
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
      return 'Unit sedang tidak dapat dipinjam.';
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
      if (totalSelectedSlots >= maxSlotsPerUnit) {
        return 'Maksimal $maxSlotsPerUnit slot per unit.';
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

class InventoryBorrowingController extends ChangeNotifier {
  InventoryBorrowingController({InventoryRepository? repository})
      : _repository = repository ?? ApiInventoryRepository();

  final InventoryRepository _repository;

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _isConflictError = false;
  bool get isConflictError => _isConflictError;

  bool _isOverdueConflict = false;
  bool get isOverdueConflict => _isOverdueConflict;

  String? _activeIdempotencyKey;
  String? _lastPayloadSignature;

  @visibleForTesting
  String? get currentIdempotencyKey => _activeIdempotencyKey;

  bool _disposed = false;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  Future<ItemBorrowingResult?> submitBorrowing(
    ItemBorrowingRequest request,
  ) async {
    if (_isSubmitting) return null;

    if (request.activityName.trim().isEmpty ||
        request.picName.trim().isEmpty ||
        request.picPhone.trim().isEmpty ||
        request.units.isEmpty ||
        request.units.any((u) => u.slots.isEmpty)) {
      _errorMessage =
          'Nama kegiatan, PIC, no telepon, serta minimal 1 unit dan 1 slot wajib diisi.';
      _isConflictError = false;
      _isOverdueConflict = false;
      _safeNotify();
      return null;
    }

    final signature = jsonEncode(request.toJson());
    if (_activeIdempotencyKey == null || _lastPayloadSignature != signature) {
      _activeIdempotencyKey = generateIdempotencyKey();
      _lastPayloadSignature = signature;
    }

    _isSubmitting = true;
    _errorMessage = null;
    _isConflictError = false;
    _isOverdueConflict = false;
    _safeNotify();

    try {
      final result = await _repository.createBorrowing(
        request,
        idempotencyKey: _activeIdempotencyKey,
      );
      if (_disposed) return result;

      _activeIdempotencyKey = null;
      _lastPayloadSignature = null;
      return result;
    } on ApiException catch (e) {
      if (_disposed) return null;
      _isConflictError = e.statusCode == 409;
      final lowerMsg = e.message.toLowerCase();
      _isOverdueConflict = _isConflictError &&
          (lowerMsg.contains('terlambat') ||
              lowerMsg.contains('belum dikembalikan'));

      if (e.errors != null && e.errors!.isNotEmpty) {
        _errorMessage = e.errors!.values.map((v) => v.toString()).join('\n');
      } else {
        _errorMessage = e.message;
      }

      if (e.statusCode != null && e.statusCode! >= 400 && e.statusCode! < 500) {
        _activeIdempotencyKey = null;
        _lastPayloadSignature = null;
      }
      return null;
    } catch (_) {
      if (_disposed) return null;
      _errorMessage =
          'Gagal mengirim peminjaman barang. Periksa koneksi Anda dan coba lagi.';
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
