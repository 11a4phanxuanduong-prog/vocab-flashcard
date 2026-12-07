import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/deck.dart';
import '../../providers/deck_provider.dart';

/// Thêm hoặc sửa bộ từ. [deck] = null nghĩa là thêm mới.
class DeckFormScreen extends StatefulWidget {
  const DeckFormScreen({super.key, this.deck});

  final Deck? deck;

  @override
  State<DeckFormScreen> createState() => _DeckFormScreenState();
}

class _DeckFormScreenState extends State<DeckFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late int _colorIndex;
  late String _language;
  bool _saving = false;

  bool get _isEdit => widget.deck != null;

  @override
  void initState() {
    super.initState();
    final d = widget.deck;
    _name = TextEditingController(text: d?.name ?? '');
    _description = TextEditingController(text: d?.description ?? '');
    _colorIndex = d?.colorIndex ?? 0;
    _language = d?.language ?? 'en-US';
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final provider = context.read<DeckProvider>();
    final base = widget.deck ?? Deck(name: '', createdAt: DateTime.now());
    final deck = base.copyWith(
      name: _name.text.trim(),
      description: _description.text.trim(),
      colorIndex: _colorIndex,
      language: _language,
    );

    final ok = _isEdit
        ? await provider.updateDeck(deck)
        : await provider.addDeck(deck);

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không lưu được. Vui lòng thử lại.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Sửa bộ từ' : 'Thêm bộ từ')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppConstants.pagePadding),
          children: [
            TextFormField(
              controller: _name,
              maxLength: 50,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Tên bộ từ *'),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Vui lòng nhập tên bộ từ'
                  : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _description,
              maxLines: 3,
              maxLength: 200,
              decoration: const InputDecoration(labelText: 'Mô tả'),
            ),
            const SizedBox(height: 16),
            Text('Màu sắc', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (var i = 0; i < AppColors.deckPalette.length; i++)
                  InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => setState(() => _colorIndex = i),
                    child: CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.deckPalette[i],
                      child: _colorIndex == i
                          ? const Icon(Icons.check, color: Colors.white)
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Ngôn ngữ (dùng cho phát âm)', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final lang in AppConstants.languages)
                  ChoiceChip(
                    label: Text(lang.label),
                    selected: _language == lang.code,
                    onSelected: (_) => setState(() => _language = lang.code),
                  ),
              ],
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text(_isEdit ? 'Lưu thay đổi' : 'Tạo bộ từ'),
            ),
          ],
        ),
      ),
    );
  }
}
