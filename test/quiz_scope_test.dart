import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:vocab_flashcard/data/models/deck.dart';
import 'package:vocab_flashcard/data/models/quiz_models.dart';
import 'package:vocab_flashcard/data/models/word.dart';
import 'package:vocab_flashcard/presentation/providers/progress_tracker.dart';
import 'package:vocab_flashcard/presentation/providers/quiz_provider.dart';

import 'support/fakes.dart';

Deck _deck(int id, String group, String topic) => Deck(
      id: id,
      name: 'Bài 1',
      topic: topic,
      groupName: group,
      createdAt: DateTime(2026, 1, 1),
    );

Word _w(int deckId, String word) =>
    Word(deckId: deckId, word: word, meaning: 'nghĩa $word', createdAt: DateTime(2026, 1, 1));

void main() {
  Future<(QuizProvider, TestEnv)> setup() async {
    final env = TestEnv(decks: [
      _deck(1, 'Từ vựng A1', 'Động vật'),
      _deck(2, 'Từ vựng A1', 'Thời gian'),
      _deck(3, 'Từ vựng B1', 'Động vật'),
    ]);
    await env.words.insert(_w(1, 'dog'));
    await env.words.insert(_w(2, 'monday'));
    await env.words.insert(_w(3, 'whale'));
    final quiz = QuizProvider(
      quizRepository: env.quizRepository,
      studyRepository: env.studyRepository,
      tracker: ProgressTracker(),
      reminders: env.reminders,
      random: Random(1),
    )
      ..setMode(QuizMode.typeWord)
      ..setCount(5);
    return (quiz, env);
  }

  Set<String> askedWords(QuizProvider q) => q.questions.map((e) => e.word.word).toSet();

  test('cả nhóm cấp độ', () async {
    final (quiz, _) = await setup();
    quiz.setGroup('Từ vựng A1');
    expect(quiz.deckName, 'Từ vựng A1');
    expect(await quiz.start(), isTrue);
    expect(askedWords(quiz), {'dog', 'monday'});
  });

  test('thu hẹp theo chủ đề trong nhóm', () async {
    final (quiz, _) = await setup();
    quiz.setGroup('Từ vựng A1', topicName: 'Động vật');
    expect(quiz.deckName, 'Từ vựng A1 › Động vật');
    expect(await quiz.start(), isTrue);
    expect(askedWords(quiz), {'dog'});
  });

  test('chọn lại tất cả hoặc một bộ thì bỏ phạm vi nhóm', () async {
    final (quiz, _) = await setup();
    quiz.setGroup('Từ vựng B1');
    quiz.setDeck(2, 'Bộ 2');
    expect(quiz.groupName, isNull);
    expect(await quiz.start(), isTrue);
    expect(askedWords(quiz), {'monday'});

    quiz.setDeck(null, 'Tất cả bộ từ');
    expect(await quiz.start(), isTrue);
    expect(askedWords(quiz), {'dog', 'monday', 'whale'});
  });
}
