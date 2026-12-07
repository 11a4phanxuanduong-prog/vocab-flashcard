import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/word.dart';
import '../../data/repositories/word_repository.dart';

/// Trạng thái danh sách từ vựng của MỘT bộ từ: tìm kiếm + lọc mức độ thuộc/yêu thích.
class WordProvider extends ChangeNotifier {
  WordProvider(
    this._repository,
    this.deckId, {
    String initialQuery = '',
    this.onChanged,
  }) : _query = initialQuery;

  final WordRepository _repository;
  final int deckId;

  /// Gọi sau khi thêm/sửa/xóa để màn hình danh sách bộ từ cập nhật số từ.
  final VoidCallback? onChanged;

  List<Word> _words = [];
  String _query;
  int? _mastery;
  bool _favoriteOnly = false;
  bool _isLoading = true;
  String? _error;
  Timer? _debounce;
  bool _disposed = false;

  List<Word> get words => _words;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int? get mastery => _mastery;
  bool get favoriteOnly => _favoriteOnly;
  bool get hasFilter =>
      _query.trim().isNotEmpty || _mastery != null || _favoriteOnly;

  Future<void> load() async {
    try {
      _words = await _repository.getByDeck(
        deckId,
        query: _query,
        mastery: _mastery,
        favoriteOnly: _favoriteOnly,
      );
      _error = null;
    } catch (e) {
      _error = 'Không tải được danh sách từ. Vui lòng thử lại.';
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> retry() {
    _isLoading = true;
    _error = null;
    _safeNotify();
    return load();
  }

  void setQuery(String value) {
    _query = value;
    _debounce?.cancel();
    _debounce = Timer(AppConstants.searchDebounce, load);
  }

  /// [value] = null nghĩa là "Tất cả".
  void setMastery(int? value) {
    _mastery = value;
    _safeNotify();
    load();
  }

  void toggleFavoriteOnly() {
    _favoriteOnly = !_favoriteOnly;
    _safeNotify();
    load();
  }

  Future<bool> add(Word word) => _run(() => _repository.insert(word));

  Future<bool> update(Word word) => _run(() => _repository.update(word));

  Future<bool> delete(Word word) => _run(() => _repository.delete(word.id!));

  Future<bool> toggleFavorite(Word word) =>
      _run(() => _repository.setFavorite(word.id!, !word.isFavorite));

  Future<bool> _run(Future<void> Function() action) async {
    try {
      await action();
      await load();
      onChanged?.call();
      return true;
    } catch (_) {
      return false;
    }
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }
}
