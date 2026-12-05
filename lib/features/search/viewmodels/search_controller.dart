import 'package:flutter/foundation.dart';

import '../models/search_result.dart';
import '../repositories/search_repository.dart';

class InvoksSearchController extends ChangeNotifier {
  InvoksSearchController({SearchRepository? repository})
      : _repository = repository ?? DummySearchRepository();

  final SearchRepository _repository;

  String _query = '';
  String get query => _query;

  SearchFilter _filter = SearchFilter.all;
  SearchFilter get filter => _filter;

  List<SearchResult> _results = [];
  List<SearchResult> get results => List.unmodifiable(_results);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Future<void> initialize() async {
    await _performSearch();
  }

  Future<void> updateQuery(String value) async {
    _query = value;
    await _performSearch();
  }

  Future<void> updateFilter(SearchFilter newFilter) async {
    if (_filter == newFilter) return;
    _filter = newFilter;
    await _performSearch();
  }

  Future<void> clearQuery() async {
    _query = '';
    await _performSearch();
  }

  Future<void> _performSearch() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _results = await _repository.search(
        query: _query,
        filter: _filter,
      );
    } catch (_) {
      _results = [];
      _errorMessage = 'Gagal memuat data pencarian. Silakan coba lagi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
