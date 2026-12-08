import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/booking_history.dart';
import '../models/item_booking_history.dart';
import '../repositories/booking_history_repository.dart';
import '../views/widgets/booking_filter_dropdown.dart';

enum BookingHistoryLoadState { idle, loading, success, empty, error }

class BookingHistoryController extends ChangeNotifier {
  @visibleForTesting
  static BookingHistoryRepository Function()? testRepositoryFactory;

  BookingHistoryController({BookingHistoryRepository? repository})
      : _repository = repository ??
            (testRepositoryFactory != null
                ? testRepositoryFactory!()
                : ApiBookingHistoryRepository());

  final BookingHistoryRepository _repository;

  int _selectedTabIndex = 0;
  int get selectedTabIndex => _selectedTabIndex;

  BookingHistoryFilter _selectedFilter = BookingHistoryFilter.all;
  BookingHistoryFilter get selectedFilter => _selectedFilter;

  BookingHistoryLoadState _roomState = BookingHistoryLoadState.idle;
  BookingHistoryLoadState get roomState => _roomState;

  BookingHistoryLoadState _itemState = BookingHistoryLoadState.idle;
  BookingHistoryLoadState get itemState => _itemState;

  List<BookingHistory> _rooms = const [];
  List<BookingHistory> get rooms => List.unmodifiable(_rooms);

  List<ItemBookingHistory> _items = const [];
  List<ItemBookingHistory> get items => List.unmodifiable(_items);

  String? _roomError;
  String? get roomError => _roomError;

  String? _itemError;
  String? get itemError => _itemError;

  int _roomSeq = 0;
  int _itemSeq = 0;
  bool _disposed = false;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  List<BookingHistory> get filteredRooms {
    if (_selectedFilter == BookingHistoryFilter.all) return _rooms;
    final wantUpcoming = _selectedFilter == BookingHistoryFilter.upcoming;
    return _rooms
        .where((b) => b.statusInfo.isUpcomingBucket == wantUpcoming)
        .toList();
  }

  List<ItemBookingHistory> get filteredItems {
    if (_selectedFilter == BookingHistoryFilter.all) return _items;
    final wantUpcoming = _selectedFilter == BookingHistoryFilter.upcoming;
    return _items
        .where((b) => b.statusInfo.isUpcomingBucket == wantUpcoming)
        .toList();
  }

  void updateRoomInList(BookingHistory updated) {
    final idx = _rooms.indexWhere((b) => b.id == updated.id);
    if (idx < 0) return;
    final next = List<BookingHistory>.from(_rooms);
    next[idx] = updated;
    _rooms = next;
    _safeNotify();
  }

  void updateItemInList(ItemBookingHistory updated) {
    final idx = _items.indexWhere((b) => b.id == updated.id);
    if (idx < 0) return;
    final next = List<ItemBookingHistory>.from(_items);
    next[idx] = updated;
    _items = next;
    _safeNotify();
  }

  Future<void> selectTab(int index) async {
    _selectedTabIndex = index;
    _selectedFilter = BookingHistoryFilter.all;
    _safeNotify();

    if (index == 0) {
      await loadRooms();
    } else {
      await loadItems();
    }
  }

  void setFilter(BookingHistoryFilter filter) {
    _selectedFilter = filter;
    _safeNotify();
  }

  Future<void> loadRooms({bool force = false}) async {
    if (!force &&
        (_roomState == BookingHistoryLoadState.loading ||
            _roomState == BookingHistoryLoadState.success ||
            _roomState == BookingHistoryLoadState.empty)) {
      return;
    }

    final seq = ++_roomSeq;
    _roomState = BookingHistoryLoadState.loading;
    _roomError = null;
    _safeNotify();

    try {
      final result = await _repository.fetchRoomBookings();
      if (_disposed || seq != _roomSeq) return;
      _rooms = result;
      _roomState = result.isEmpty
          ? BookingHistoryLoadState.empty
          : BookingHistoryLoadState.success;
      _safeNotify();
    } on ApiException catch (e) {
      if (_disposed || seq != _roomSeq) return;
      _roomError = e.message;
      _roomState = BookingHistoryLoadState.error;
      _safeNotify();
    } catch (_) {
      if (_disposed || seq != _roomSeq) return;
      _roomError = 'Gagal memuat riwayat peminjaman ruangan.';
      _roomState = BookingHistoryLoadState.error;
      _safeNotify();
    }
  }

  Future<void> loadItems({bool force = false}) async {
    if (!force &&
        (_itemState == BookingHistoryLoadState.loading ||
            _itemState == BookingHistoryLoadState.success ||
            _itemState == BookingHistoryLoadState.empty)) {
      return;
    }

    final seq = ++_itemSeq;
    _itemState = BookingHistoryLoadState.loading;
    _itemError = null;
    _safeNotify();

    try {
      final result = await _repository.fetchItemBorrowings();
      if (_disposed || seq != _itemSeq) return;
      _items = result;
      _itemState = result.isEmpty
          ? BookingHistoryLoadState.empty
          : BookingHistoryLoadState.success;
      _safeNotify();
    } on ApiException catch (e) {
      if (_disposed || seq != _itemSeq) return;
      _itemError = e.message;
      _itemState = BookingHistoryLoadState.error;
      _safeNotify();
    } catch (_) {
      if (_disposed || seq != _itemSeq) return;
      _itemError = 'Gagal memuat riwayat peminjaman barang.';
      _itemState = BookingHistoryLoadState.error;
      _safeNotify();
    }
  }

  Future<void> refreshCurrentTab() async {
    if (_selectedTabIndex == 0) {
      await loadRooms(force: true);
    } else {
      await loadItems(force: true);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class BookingHistoryDetailController extends ChangeNotifier {
  BookingHistoryDetailController({BookingHistoryRepository? repository})
      : _repository = repository ??
            (BookingHistoryController.testRepositoryFactory != null
                ? BookingHistoryController.testRepositoryFactory!()
                : ApiBookingHistoryRepository());

  final BookingHistoryRepository _repository;

  BookingHistoryLoadState _state = BookingHistoryLoadState.idle;
  BookingHistoryLoadState get state => _state;

  BookingHistory? _roomBooking;
  BookingHistory? get roomBooking => _roomBooking;

  ItemBookingHistory? _itemBorrowing;
  ItemBookingHistory? get itemBorrowing => _itemBorrowing;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _isCancelling = false;
  bool get isCancelling => _isCancelling;

  String? _cancelError;
  String? get cancelError => _cancelError;

  bool get canCancel {
    if (_roomBooking != null) return _roomBooking!.canCancel;
    if (_itemBorrowing != null) return _itemBorrowing!.canCancel;
    return false;
  }

  bool _disposed = false;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> loadRoomBooking(int id, {BookingHistory? initial}) async {
    if (initial != null) {
      _roomBooking = initial;
      _state = BookingHistoryLoadState.success;
      _errorMessage = null;
      _safeNotify();
    } else {
      _state = BookingHistoryLoadState.loading;
      _errorMessage = null;
      _safeNotify();
    }

    if (id <= 0) return;

    try {
      final fresh = await _repository.fetchRoomBookingById(id);
      if (_disposed) return;
      _roomBooking = fresh;
      _state = BookingHistoryLoadState.success;
      _errorMessage = null;
      _safeNotify();
    } on ApiException catch (e) {
      if (_disposed) return;
      if (_roomBooking == null) {
        _errorMessage = e.message;
        _state = BookingHistoryLoadState.error;
        _safeNotify();
      }
    } catch (_) {
      if (_disposed) return;
      if (_roomBooking == null) {
        _errorMessage = 'Gagal memuat detail peminjaman ruangan.';
        _state = BookingHistoryLoadState.error;
        _safeNotify();
      }
    }
  }

  Future<void> loadItemBorrowing(int id, {ItemBookingHistory? initial}) async {
    if (initial != null) {
      _itemBorrowing = initial;
      _state = BookingHistoryLoadState.success;
      _errorMessage = null;
      _safeNotify();
    } else {
      _state = BookingHistoryLoadState.loading;
      _errorMessage = null;
      _safeNotify();
    }

    if (id <= 0) return;

    try {
      final fresh = await _repository.fetchItemBorrowingById(id);
      if (_disposed) return;
      _itemBorrowing = fresh;
      _state = BookingHistoryLoadState.success;
      _errorMessage = null;
      _safeNotify();
    } on ApiException catch (e) {
      if (_disposed) return;
      if (_itemBorrowing == null) {
        _errorMessage = e.message;
        _state = BookingHistoryLoadState.error;
        _safeNotify();
      }
    } catch (_) {
      if (_disposed) return;
      if (_itemBorrowing == null) {
        _errorMessage = 'Gagal memuat detail peminjaman barang.';
        _state = BookingHistoryLoadState.error;
        _safeNotify();
      }
    }
  }

  Future<String?> cancelRoomBooking(
    int id, {
    void Function(BookingHistory)? onUpdated,
  }) async {
    if (_isCancelling) return null;
    _isCancelling = true;
    _cancelError = null;
    _safeNotify();

    try {
      final updated = await _repository.cancelRoomBooking(id);
      if (_disposed) return 'Peminjaman ruangan berhasil dibatalkan';
      _roomBooking = updated;
      onUpdated?.call(updated);
      return 'Peminjaman ruangan berhasil dibatalkan';
    } on ApiException catch (e) {
      if (_disposed) return null;
      _cancelError = e.message;
      if (e.statusCode == 400) {
        try {
          final fresh = await _repository.fetchRoomBookingById(id);
          if (!_disposed) {
            _roomBooking = fresh;
            onUpdated?.call(fresh);
          }
        } catch (_) {}
      }
      return null;
    } catch (_) {
      if (_disposed) return null;
      _cancelError =
          'Gagal membatalkan peminjaman ruangan. Periksa koneksi Anda dan coba lagi.';
      return null;
    } finally {
      _isCancelling = false;
      _safeNotify();
    }
  }

  Future<String?> cancelItemBorrowing(
    int id, {
    void Function(ItemBookingHistory)? onUpdated,
  }) async {
    if (_isCancelling) return null;
    _isCancelling = true;
    _cancelError = null;
    _safeNotify();

    try {
      final updated = await _repository.cancelItemBorrowing(id);
      if (_disposed) return 'Peminjaman barang berhasil dibatalkan';
      _itemBorrowing = updated;
      onUpdated?.call(updated);
      return 'Peminjaman barang berhasil dibatalkan';
    } on ApiException catch (e) {
      if (_disposed) return null;
      _cancelError = e.message;
      if (e.statusCode == 400) {
        try {
          final fresh = await _repository.fetchItemBorrowingById(id);
          if (!_disposed) {
            _itemBorrowing = fresh;
            onUpdated?.call(fresh);
          }
        } catch (_) {}
      }
      return null;
    } catch (_) {
      if (_disposed) return null;
      _cancelError =
          'Gagal membatalkan peminjaman barang. Periksa koneksi Anda dan coba lagi.';
      return null;
    } finally {
      _isCancelling = false;
      _safeNotify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
