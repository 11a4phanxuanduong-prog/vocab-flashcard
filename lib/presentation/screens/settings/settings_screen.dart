import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/utils/format.dart';
import '../../../data/models/reminder_config.dart';
import '../../../data/services/oxford_importer.dart';
import '../../providers/deck_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/sync_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/confirm_dialog.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt')),
      body: Center(
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
          child: ListView(
            padding: const EdgeInsets.all(AppConstants.pagePadding),
            children: [
              const _ProfileTile(),
              const SizedBox(height: 16),
              _section(theme, 'Giao diện'),
              const _ThemeSection(),
              const SizedBox(height: 16),
              _section(theme, 'Nhắc học'),
              const _ReminderSection(),
              const SizedBox(height: 16),
              _section(theme, 'Dữ liệu từ vựng'),
              const _DataSection(),
              const _DataCredits(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.fact_check_outlined),
                title: const Text('Nguồn dữ liệu học tập'),
                subtitle: const Text('Nguồn gốc và giấy phép của từ vựng'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).pushNamed(AppRoutes.dataSources),
              ),
              const SizedBox(height: 16),
              _section(theme, 'Tài khoản và đám mây'),
              const _AccountSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(ThemeData theme, String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(title, style: theme.textTheme.titleMedium),
      );
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final auth = context.watch<AuthProvider>();
    final avatar = settings.avatarPath;
    final hasAvatar = avatar != null && File(avatar).existsSync();
    final name = settings.displayName.isNotEmpty
        ? settings.displayName
        : (auth.user?.displayName ?? '');

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundImage: hasAvatar ? FileImage(File(avatar)) : null,
          child: hasAvatar ? null : const Icon(Icons.person),
        ),
        title: Text(name.isEmpty ? 'Hồ sơ cá nhân' : name),
        subtitle: Text('Mục tiêu: ${settings.dailyGoal} từ/ngày'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).pushNamed(AppRoutes.profile),
      ),
    );
  }
}

class _ThemeSection extends StatelessWidget {
  const _ThemeSection();

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    return SegmentedButton<ThemeMode>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(value: ThemeMode.system, label: Text('Hệ thống')),
        ButtonSegment(value: ThemeMode.light, label: Text('Sáng')),
        ButtonSegment(value: ThemeMode.dark, label: Text('Tối')),
      ],
      selected: {themeProvider.mode},
      onSelectionChanged: (s) => themeProvider.setMode(s.first),
    );
  }
}

class _ReminderSection extends StatelessWidget {
  const _ReminderSection();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final cfg = settings.reminders;
    final messenger = ScaffoldMessenger.of(context);

    Future<void> apply(ReminderConfig newConfig) async {
      final granted = await settings.updateReminders(newConfig);
      if (!granted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Bạn chưa cấp quyền thông báo. Hãy bật trong Cài đặt hệ thống.'),
          ),
        );
      }
    }

    final time =
        '${cfg.hour.toString().padLeft(2, '0')}:${cfg.minute.toString().padLeft(2, '0')}';

    return Card(
      child: Column(
        children: [
          SwitchListTile(
            title: const Text('Nhắc học hằng ngày'),
            subtitle: const Text('Vào giờ bạn đặt'),
            value: cfg.dailyEnabled,
            onChanged: (v) => apply(cfg.copyWith(dailyEnabled: v)),
          ),
          SwitchListTile(
            title: const Text('Nhắc khi có từ đến hạn ôn'),
            value: cfg.dueEnabled,
            onChanged: (v) => apply(cfg.copyWith(dueEnabled: v)),
          ),
          SwitchListTile(
            title: const Text('Thông báo chuỗi ngày học'),
            subtitle: const Text(
              'Báo chuỗi ngày liên tiếp khi học xong, nhắc lúc 21:00 nếu hôm nay chưa học '
              'và báo khi mất chuỗi',
            ),
            value: cfg.streakEnabled,
            onChanged: (v) => apply(cfg.copyWith(streakEnabled: v)),
          ),
          ListTile(
            enabled: cfg.dailyEnabled || cfg.dueEnabled,
            leading: const Icon(Icons.schedule),
            title: const Text('Giờ nhắc'),
            trailing: Text(time, style: Theme.of(context).textTheme.titleMedium),
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(hour: cfg.hour, minute: cfg.minute),
              );
              if (picked != null) {
                await apply(cfg.copyWith(hour: picked.hour, minute: picked.minute));
              }
            },
          ),
        ],
      ),
    );
  }
}

class _AccountSection extends StatelessWidget {
  const _AccountSection();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final sync = context.watch<SyncProvider>();
    final settings = context.watch<SettingsProvider>();
    final theme = Theme.of(context);

    if (!auth.isAvailable) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Chưa cấu hình Firebase nên ứng dụng đang chạy ngoại tuyến '
            '(dữ liệu chỉ lưu trên máy). Xem README.md, mục "Cấu hình Firebase" '
            'để bật đăng nhập và đồng bộ.',
            style: theme.textTheme.bodyMedium,
          ),
        ),
      );
    }

    final user = auth.user;
    final last = settings.lastBackup;

    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.account_circle_outlined),
            title: Text(user?.email ?? 'Chưa đăng nhập'),
            subtitle: Text(
              last == null
                  ? 'Chưa sao lưu lần nào'
                  : 'Sao lưu gần nhất: ${formatDateTime(last)}',
            ),
          ),
          if (sync.busy) const LinearProgressIndicator(),
          ListTile(
            leading: const Icon(Icons.cloud_upload_outlined),
            title: const Text('Sao lưu lên đám mây'),
            enabled: !sync.busy,
            onTap: () async {
              final messenger = ScaffoldMessenger.of(context);
              final message = await sync.backup();
              messenger.showSnackBar(SnackBar(content: Text(message)));
            },
          ),
          ListTile(
            leading: const Icon(Icons.cloud_download_outlined),
            title: const Text('Khôi phục từ đám mây'),
            subtitle: const Text('Thay thế bộ từ hiện có trên máy'),
            enabled: !sync.busy,
            onTap: () async {
              final messenger = ScaffoldMessenger.of(context);
              final ok = await showConfirmDialog(
                context,
                title: 'Khôi phục dữ liệu?',
                message:
                    'Toàn bộ bộ từ và từ vựng trên máy sẽ bị thay bằng bản sao lưu trên đám mây.',
                confirmLabel: 'Khôi phục',
              );
              if (!ok) return;
              final message = await sync.restore();
              messenger.showSnackBar(SnackBar(content: Text(message)));
            },
          ),
          ListTile(
            leading: Icon(Icons.logout, color: theme.colorScheme.error),
            title: const Text('Đăng xuất'),
            onTap: () async {
              final navigator = Navigator.of(context);
              final ok = await showConfirmDialog(
                context,
                title: 'Đăng xuất?',
                message: 'Dữ liệu trên máy vẫn được giữ lại.',
                confirmLabel: 'Đăng xuất',
              );
              if (!ok) return;
              await auth.signOut();
              navigator.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
            },
          ),
        ],
      ),
    );
  }
}


class _DataSection extends StatefulWidget {
  const _DataSection();

  @override
  State<_DataSection> createState() => _DataSectionState();
}

class _DataSectionState extends State<_DataSection> {
  bool _busy = false;

  Future<void> _import() async {
    final importer = Provider.of<OxfordImporter>(context, listen: false);
    final decks = context.read<DeckProvider>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final added = await importer.importNow();
      await decks.load();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            added == 0
                ? 'Các bộ Oxford 3000 đã có sẵn trên máy.'
                : 'Đã thêm $added từ vào các bộ Oxford 3000.',
          ),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Không nạp được dữ liệu. Vui lòng thử lại.')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          if (_busy) const LinearProgressIndicator(),
          ListTile(
            leading: const Icon(Icons.library_add_outlined),
            title: const Text('Nạp bộ từ Oxford 3000'),
            subtitle: const Text(
              'Thêm lại các bài học theo cấp A1–B2 (bài nào đã có sẽ được bỏ qua)',
            ),
            enabled: !_busy,
            onTap: _import,
          ),
        ],
      ),
    );
  }
}


/// Ghi nguồn dữ liệu (bắt buộc theo giấy phép CC BY-SA 4.0 của từ điển thichhoc).
class _DataCredits extends StatelessWidget {
  const _DataCredits();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        'Danh sách từ: Oxford 3000 (Oxford University Press). '
        'Phiên âm: Từ điển Anh–Việt thichhoc.com (thichhoc-dict), giấy phép CC BY-SA 4.0, '
        'https://github.com/thichhoc-org/thichhoc-dict, '
        'nguồn gốc WordNet 3.1 (Princeton), CMUdict (CMU), Wiktionary; đã chỉnh sửa. '
        'Nghĩa tiếng Việt và câu ví dụ do AI tạo, có đối chiếu với từ điển trên '
        'và chưa được kiểm duyệt đầy đủ.',
        style: theme.textTheme.bodySmall,
      ),
    );
  }
}
