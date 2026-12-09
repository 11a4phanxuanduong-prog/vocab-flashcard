import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/deck.dart';
import '../../data/models/word.dart';
import '../../data/repositories/deck_repository.dart';
import '../../data/repositories/word_repository.dart';
import 'progress_tracker.dart';

/// Một chủ đề nhỏ (ví dụ "Con người & gia đình") gồm các bài học ("Bài 1", "Bài 2"...).
class DeckTopic {
  const DeckTopic(this.name, this.decks);

  final String name;
  final List<Deck> decks;

  int get wordCount => decks.fold(0, (s, d) => s + d.wordCount);
}

/// Một nhóm lớn (ví dụ "Từ vựng A1") gồm nhiều chủ đề.
class DeckGroup {
  const DeckGroup(this.name, this.topics);

  final String name;
  final List<DeckTopic> topics;

  List<Deck> get decks => [for (final t in topics) ...t.decks];
  int get wordCount => topics.fold(0, (s, t) => s + t.wordCount);
}

/// Trạng thái danh sách bộ từ + tìm kiếm (theo tên bộ và theo từ vựng).
class DeckProvider extends ChangeNotifier {
  DeckProvider(this._decks, this._words, {ProgressTracker? tracker})
      : _tracker = tracker;

  final DeckRepository _decks;
  final WordRepository _words;
  final ProgressTracker? _tracker;

  List<Deck> _all = [];
  List<Word> _matchedWords = [];
  String _query = '';
  bool _isLoading = true;
  String? _error;
  Timer? _debounce;
  bool _disposed = false;

  bool get isLoading => _isLoading;
  String? get error => _error;
  String get query => _query;
  List<Word> get matchedWords => _matchedWords;

  /// Các bộ từ khớp với từ khóa (không có từ khóa thì trả về tất cả).
  List<Deck> get decks {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _all;
    return _all
        .where((d) =>
            d.fullName.toLowerCase().contains(q) ||
            d.description.toLowerCase().contains(q))
        .toList();
  }

  /// Các nhóm lớn (theo thứ tự A1 → B2, rồi mở rộng, rồi nhóm khác), mỗi nhóm chia theo chủ đề,
  /// mỗi chủ đề gồm các bài theo thứ tự nạp. Bộ chưa thuộc nhóm nào xem [ungroupedDecks].
  List<DeckGroup> get groups {
    final byGroup = <String, List<Deck>>{};
    for (final d in decks) {
      if (d.groupName.isEmpty) continue;
      byGroup.putIfAbsent(d.groupName, () => []).add(d);
    }
    int rank(String g) {
      final i = ['A1', 'A2', 'B1', 'B2'].indexWhere((l) => g == 'Từ vựng $l');
      if (i >= 0) return i;
      return g == 'Từ vựng mở rộng' ? 90 : 99;
    }

    final names = byGroup.keys.toList()
      ..sort((a, b) {
        final c = rank(a).compareTo(rank(b));
        return c != 0 ? c : a.compareTo(b);
      });

    return [
      for (final n in names)
        DeckGroup(n, _topicsOf(byGroup[n]!)),
    ];
  }

  static List<DeckTopic> _topicsOf(List<Deck> decks) {
    final sorted = [...decks]..sort((a, b) => (a.id ?? 0).compareTo(b.id ?? 0));
    final byTopic = <String, List<Deck>>{};
    for (final d in sorted) {
      byTopic.putIfAbsent(d.topic, () => []).add(d);
    }
    return [for (final e in byTopic.entries) DeckTopic(e.key, e.value)];
  }

  List<Deck> get ungroupedDecks =>
      decks.where((d) => d.groupName.isEmpty).toList();

  String deckName(int id) {
    for (final d in _all) {
      if (d.id == id) return d.fullName;
    }
    return '';
  }

  Deck? deckById(int id) {
    for (final d in _all) {
      if (d.id == id) return d;
    }
    return null;
  }

  Future<void> load() async {
    try {
      _all = await _decks.getAll();
      _matchedWords =
          _query.trim().isEmpty ? [] : await _words.search(_query);
      _error = null;
    } catch (e) {
      _error = 'Không tải được dữ liệu. Vui lòng thử lại.';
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
    _safeNotify();
  }

  Future<bool> addDeck(Deck deck) => _run(() => _decks.insert(deck));

  Future<bool> updateDeck(Deck deck) => _run(() => _decks.update(deck));

  Future<bool> deleteDeck(Deck deck) => _run(() => _decks.delete(deck.id!));

  Future<bool> _run(Future<void> Function() action) async {
    try {
      await action();
      await load();
      _tracker?.bump();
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
