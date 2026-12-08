import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/home_favorites.dart';
import '../repositories/home_repository.dart';

enum HomeSectionState { idle, loading, success, empty, error }

class HomeController extends ChangeNotifier {
  @visibleForTesting
  static HomeRepository Function()? testRepositoryFactory;

  HomeController({HomeRepository? repository})
      : _repository = repository ??
            (testRepositoryFactory != null
                ? testRepositoryFactory!()
                : ApiHomeRepository());

  final HomeRepository _repository;

  HomeSectionState _roomState = HomeSectionState.idle;
  HomeSectionState get roomState => _roomState;

  HomeSectionState _itemState = HomeSectionState.idle;
  HomeSectionState get itemState => _itemState;

  List<FavoriteRoom> _rooms = const [];
  List<FavoriteRoom> get rooms => List.unmodifiable(_rooms);

  List<FavoriteItem> _items = const [];
  List<FavoriteItem> get items => List.unmodifiable(_items);

  bool get hasRankedRooms => _rooms.any((r) => r.bookingCount > 0);

  bool get hasRankedItems => _items.any((i) => i.borrowCount > 0);

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  int _requestSeq = 0;
  bool _disposed = false;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> loadFavorites({int limit = 3}) async {
    final seq = ++_requestSeq;
    _roomState = HomeSectionState.loading;
    _itemState = HomeSectionState.loading;
    _errorMessage = null;
    _safeNotify();

    try {
      final result = await _repository.fetchFavorites(limit: limit);
      if (_disposed || seq != _requestSeq) return;

      _rooms = result.rooms;
      _items = result.items;
      _roomState =
          _rooms.isEmpty ? HomeSectionState.empty : HomeSectionState.success;
      _itemState =
          _items.isEmpty ? HomeSectionState.empty : HomeSectionState.success;
      _safeNotify();
    } on ApiException catch (e) {
      if (_disposed || seq != _requestSeq) return;
      _errorMessage = e.message;
      _roomState = HomeSectionState.error;
      _itemState = HomeSectionState.error;
      _safeNotify();
    } catch (_) {
      if (_disposed || seq != _requestSeq) return;
      _errorMessage = 'Gagal memuat data beranda.';
      _roomState = HomeSectionState.error;
      _itemState = HomeSectionState.error;
      _safeNotify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
