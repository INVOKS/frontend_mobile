import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/search_result.dart';
import '../repositories/search_repository.dart';

enum SearchState {
  idle,
  loading,
  success,
  empty,
  partialError,
  error,
}

class InvoksSearchController extends ChangeNotifier {
  InvoksSearchController({
    SearchRepository? repository,
    this.debounceDuration = const Duration(milliseconds: 400),
  }) : _repository = repository ?? ApiSearchRepository();

  final SearchRepository _repository;
  final Duration debounceDuration;

  Timer? _debounceTimer;
  int _requestSequence = 0;
  bool _disposed = false;

  String _query = '';
  String get query => _query;

  SearchFilter _filter = SearchFilter.all;
  SearchFilter get filter => _filter;

  SearchState _state = SearchState.idle;
  SearchState get state => _state;

  List<SearchResult> _rooms = const [];
  List<SearchResult> get rooms => List.unmodifiable(_rooms);

  List<SearchResult> _items = const [];
  List<SearchResult> get items => List.unmodifiable(_items);

  List<SearchResult> get results => List.unmodifiable([..._rooms, ..._items]);

  bool get isLoading => _state == SearchState.loading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _partialErrorMessage;
  String? get partialErrorMessage => _partialErrorMessage;

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void updateQuery(String value) {
    _query = value;
    _debounceTimer?.cancel();

    final trimmed = value.trim();
    if (trimmed.length < 2) {
      _requestSequence++;
      _rooms = const [];
      _items = const [];
      _errorMessage = null;
      _partialErrorMessage = null;
      _state = SearchState.idle;
      _safeNotify();
      return;
    }

    _debounceTimer = Timer(debounceDuration, () {
      _performSearch();
    });
  }

  Future<void> updateFilter(SearchFilter newFilter) async {
    if (_filter == newFilter) return;
    _filter = newFilter;

    if (_query.trim().length < 2) {
      _safeNotify();
      return;
    }

    _debounceTimer?.cancel();
    await _performSearch();
  }

  void clearQuery() {
    _debounceTimer?.cancel();
    _requestSequence++;
    _query = '';
    _rooms = const [];
    _items = const [];
    _errorMessage = null;
    _partialErrorMessage = null;
    _state = SearchState.idle;
    _safeNotify();
  }

  Future<void> retry() async {
    if (_query.trim().length < 2) return;
    _debounceTimer?.cancel();
    await _performSearch();
  }

  Future<void> _performSearch() async {
    final trimmed = _query.trim();
    if (trimmed.length < 2) {
      _state = SearchState.idle;
      _safeNotify();
      return;
    }

    final seq = ++_requestSequence;
    _state = SearchState.loading;
    _errorMessage = null;
    _partialErrorMessage = null;
    _safeNotify();

    try {
      final outcome = await _repository.search(
        query: trimmed,
        filter: _filter,
      );

      if (_disposed || seq != _requestSequence) return;

      _rooms = outcome.rooms;
      _items = outcome.items;

      if (outcome.hasPartialError) {
        _partialErrorMessage = 'Sebagian hasil gagal dimuat';
        _state = SearchState.partialError;
      } else if (outcome.isEmpty) {
        _state = SearchState.empty;
      } else {
        _state = SearchState.success;
      }
    } on ApiException catch (e) {
      if (_disposed || seq != _requestSequence) return;
      _rooms = const [];
      _items = const [];
      _errorMessage = e.isUnauthorized
          ? 'Sesi Anda telah berakhir. Silakan login kembali.'
          : e.message;
      _state = SearchState.error;
    } catch (_) {
      if (_disposed || seq != _requestSequence) return;
      _rooms = const [];
      _items = const [];
      _errorMessage = 'Gagal memuat data pencarian. Silakan coba lagi.';
      _state = SearchState.error;
    } finally {
      _safeNotify();
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _disposed = true;
    super.dispose();
  }
}
