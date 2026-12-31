import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/locale_provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/models/deck.dart';
import '../../../data/models/word.dart';
import '../../../data/services/image_service.dart';
import '../../../data/services/tts_service.dart';

/// Thêm hoặc sửa từ vựng. [word] = null nghĩa là thêm mới.
///
/// Màn hình chỉ thu thập dữ liệu và trả về [Word] qua Navigator.pop;
/// việc lưu vào CSDL do WordProvider ở màn hình danh sách đảm nhiệm.
class WordFormScreen extends StatefulWidget {
  const WordFormScreen({super.key, required this.deck, this.word});

  final Deck deck;
  final Word? word;

  @override
  State<WordFormScreen> createState() => _WordFormScreenState();
}

class _WordFormScreenState extends State<WordFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _word;
  late final TextEditingController _phonetic;
  late final TextEditingController _meaning;
  late final TextEditingController _example;
  late final TextEditingController _note;
  String _pos = '';
  String? _imagePath;

  bool get _isEdit => widget.word != null;

  @override
  void initState() {
    super.initState();
    final w = widget.word;
    _word = TextEditingController(text: w?.word ?? '');
    _phonetic = TextEditingController(text: w?.phonetic ?? '');
    _meaning = TextEditingController(text: w?.meaning ?? '');
    _example = TextEditingController(text: w?.example ?? '');
    _note = TextEditingController(text: w?.note ?? '');
    _pos = w?.partOfSpeech ?? '';
    _imagePath = w?.imagePath;
  }

  @override
  void dispose() {
    _word.dispose();
    _phonetic.dispose();
    _meaning.dispose();
    _example.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final base = widget.word ??
        Word(
          deckId: widget.deck.id!,
          word: '',
          meaning: '',
          createdAt: DateTime.now(),
        );
    final word = base.copyWith(
      word: _word.text.trim(),
      phonetic: _phonetic.text.trim(),
      partOfSpeech: _pos,
      meaning: _meaning.text.trim(),
      example: _example.text.trim(),
      note: _note.text.trim(),
      imagePath: _imagePath,
      clearImage: _imagePath == null,
    );
    Navigator.of(context).pop(word);
  }

  Future<void> _pickImage() async {
    final path = await context.read<ImageService>().pickAndSave(prefix: 'word');
    if (path != null && mounted) setState(() => _imagePath = path);
  }

  Future<void> _speak() async {
    final messenger = ScaffoldMessenger.of(context);
    final tr = messenger.context.tr;
    final ok = await context
        .read<TtsService>()
        .speak(_word.text, language: widget.deck.language);
    if (!ok) {
      messenger.showSnackBar(
        SnackBar(content: Text(tr('Không phát âm được từ này.', 'Could not pronounce this word.'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? context.tr('Sửa từ vựng', 'Edit word') : context.tr('Thêm từ vựng', 'Add word'))),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppConstants.pagePadding),
          children: [
            TextFormField(
              controller: _word,
              decoration: InputDecoration(
                labelText: context.tr('Từ *', 'Word *'),
                suffixIcon: IconButton(
                  tooltip: context.tr('Phát âm', 'Pronounce'),
                  icon: const Icon(Icons.volume_up_outlined),
                  onPressed: _speak,
                ),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? context.tr('Vui lòng nhập từ', 'Please enter a word') : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phonetic,
              decoration: InputDecoration(
                labelText: context.tr('Phiên âm', 'Phonetic'),
                hintText: '/həˈləʊ/',
              ),
            ),
            const SizedBox(height: 16),
            Text(context.tr('Loại từ', 'Part of speech'), style: textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final pos in AppConstants.partsOfSpeech)
                  ChoiceChip(
                    label: Text(pos),
                    selected: _pos == pos,
                    onSelected: (selected) =>
                        setState(() => _pos = selected ? pos : ''),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _meaning,
              maxLines: 2,
              decoration: InputDecoration(labelText: context.tr('Nghĩa *', 'Meaning *')),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? context.tr('Vui lòng nhập nghĩa', 'Please enter the meaning') : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _example,
              maxLines: 3,
              decoration: InputDecoration(labelText: context.tr('Câu ví dụ', 'Example sentence')),
            ),
            const SizedBox(height: 16),
            Text(context.tr('Hình ảnh minh họa', 'Illustration'), style: textTheme.titleSmall),
            const SizedBox(height: 8),
            if (_imagePath != null && File(_imagePath!).existsSync())
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(File(_imagePath!), height: 160, fit: BoxFit.cover),
              ),
            Row(
              children: [
                // Nút trong giao diện chung rộng hết hàng nên phải có Expanded.
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.image_outlined),
                    label: Text(_imagePath == null ? context.tr('Chọn ảnh', 'Choose image') : context.tr('Đổi ảnh', 'Change image')),
                  ),
                ),
                if (_imagePath != null)
                  TextButton(
                    onPressed: () => setState(() => _imagePath = null),
                    child: Text(context.tr('Bỏ ảnh', 'Remove')),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _note,
              maxLines: 3,
              decoration: InputDecoration(labelText: context.tr('Ghi chú', 'Note')),
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: Text(_isEdit ? context.tr('Lưu thay đổi', 'Save changes') : context.tr('Thêm từ', 'Add word')),
            ),
          ],
        ),
      ),
    );
  }
}
