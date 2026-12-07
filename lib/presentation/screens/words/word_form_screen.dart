import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
    final ok = await context
        .read<TtsService>()
        .speak(_word.text, language: widget.deck.language);
    if (!ok) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Không phát âm được từ này.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Sửa từ vựng' : 'Thêm từ vựng')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppConstants.pagePadding),
          children: [
            TextFormField(
              controller: _word,
              decoration: InputDecoration(
                labelText: 'Từ *',
                suffixIcon: IconButton(
                  tooltip: 'Phát âm',
                  icon: const Icon(Icons.volume_up_outlined),
                  onPressed: _speak,
                ),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Vui lòng nhập từ' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phonetic,
              decoration: const InputDecoration(
                labelText: 'Phiên âm',
                hintText: '/həˈləʊ/',
              ),
            ),
            const SizedBox(height: 16),
            Text('Loại từ', style: textTheme.titleSmall),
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
              decoration: const InputDecoration(labelText: 'Nghĩa *'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Vui lòng nhập nghĩa' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _example,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Câu ví dụ'),
            ),
            const SizedBox(height: 16),
            Text('Hình ảnh minh họa', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            if (_imagePath != null && File(_imagePath!).existsSync())
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(File(_imagePath!), height: 160, fit: BoxFit.cover),
              ),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.image_outlined),
                  label: Text(_imagePath == null ? 'Chọn ảnh' : 'Đổi ảnh'),
                ),
                if (_imagePath != null)
                  TextButton(
                    onPressed: () => setState(() => _imagePath = null),
                    child: const Text('Bỏ ảnh'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _note,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Ghi chú'),
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: Text(_isEdit ? 'Lưu thay đổi' : 'Thêm từ'),
            ),
          ],
        ),
      ),
    );
  }
}
