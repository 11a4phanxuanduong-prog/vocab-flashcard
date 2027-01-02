import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../data/models/reminder_config.dart';
import '../../../data/services/oxford_importer.dart';
import '../../providers/auth_provider.dart';
import '../../providers/deck_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/sync_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/confirm_dialog.dart';
import 'legal_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                Text(
                  context.tr('Cài đặt', 'Settings'),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 28),
                ),
                const SizedBox(height: 14),
                const _AccountCard(),
                const _Label('LANGUAGE', 'NGÔN NGỮ'),
                const _LanguageSection(),
                const _Label('APPEARANCE', 'GIAO DIỆN'),
                const _AppearanceCard(),
                const _Label('NOTIFICATIONS', 'THÔNG BÁO'),
                const _NotificationCard(),
                const _Label('DATA & BACKUP', 'DỮ LIỆU VÀ SAO LƯU'),
                const _DataCard(),
                const _Label('OTHER', 'KHÁC'),
                const _OtherCard(),
                const SizedBox(height: 18),
                const _LogoutButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.en, this.vi);

  final String en;
  final String vi;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 0, 8),
        child: Text(
          context.tr(vi, en),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      );
}

class _IconBox extends StatelessWidget {
  const _IconBox(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 19, color: scheme.primary),
    );
  }
}

/// Một dòng cài đặt: ô icon, tiêu đề, phụ đề và widget bên phải.
class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Row(
            children: [
              _IconBox(icon),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodyLarge
                          ?.copyWith(fontWeight: FontWeight.w700, fontSize: 14.5),
                    ),
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          subtitle!,
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ),
    );
  }
}

Widget _chevron(BuildContext context) => Icon(
      Icons.chevron_right_rounded,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );

Widget _group(List<Widget> rows) => Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            rows[i],
            if (i < rows.length - 1) const Divider(indent: 66, endIndent: 16),
          ],
        ],
      ),
    );

// ---------------------------------------------------------------- Tài khoản

class _AccountCard extends StatelessWidget {
  const _AccountCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<SettingsProvider>();
    final auth = context.watch<AuthProvider>();
    final avatar = settings.avatarPath;
    final hasAvatar = avatar != null && File(avatar).existsSync();
    final name = settings.displayName.isNotEmpty
        ? settings.displayName
        : (auth.user?.displayName ?? '');
    final email = auth.user?.email ?? '';
    final shown = name.isEmpty ? context.tr('Người học', 'Learner') : name;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 29,
                  backgroundColor: theme.colorScheme.primary,
                  backgroundImage: hasAvatar ? FileImage(File(avatar)) : null,
                  child: hasAvatar
                      ? null
                      : Text(
                          shown.characters.first.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 22,
                          ),
                        ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(shown,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(fontSize: 18)),
                      if (email.isNotEmpty)
                        Text(
                          email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
                foregroundColor: theme.colorScheme.primary,
                side: BorderSide(color: theme.colorScheme.primary, width: 1.5),
              ),
              onPressed: () => Navigator.of(context).pushNamed(AppRoutes.profile),
              icon: const Icon(Icons.person_outline_rounded, size: 18),
              label: Text(context.tr('Sửa hồ sơ', 'Edit profile')),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------- Ngôn ngữ

class _LanguageSection extends StatelessWidget {
  const _LanguageSection();

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    Widget option(String code, String name, String sub) => _ChoiceCard(
          selected: locale.locale.languageCode == code,
          onTap: () => locale.setLanguage(code),
          leading: code.toUpperCase(),
          title: name,
          subtitle: sub,
        );
    return Column(
      children: [
        option('en', 'English', context.tr('Tiếng Anh', 'English')),
        const SizedBox(height: 8),
        option('vi', 'Tiếng Việt', context.tr('Tiếng Việt', 'Vietnamese')),
      ],
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.selected,
    required this.onTap,
    required this.leading,
    required this.title,
    required this.subtitle,
  });

  final bool selected;
  final VoidCallback onTap;
  final String leading;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      label: title,
      child: Material(
        color: selected ? scheme.primaryContainer : scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outline,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? scheme.primary : scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    leading,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      color: selected ? Colors.white : scheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: theme.textTheme.bodyLarge
                              ?.copyWith(fontWeight: FontWeight.w800, fontSize: 14.5)),
                      Text(subtitle,
                          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
                    ],
                  ),
                ),
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? scheme.primary : Colors.transparent,
                    border: Border.all(
                      color: selected ? scheme.primary : const Color(0xFFCBD5E1),
                      width: 2,
                    ),
                  ),
                  child: selected
                      ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------- Giao diện

class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tp = context.watch<ThemeProvider>();
    final vi = context.watch<LocaleProvider>().isVietnamese;
    final isDark = tp.mode == ThemeMode.dark;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.tr('Màu chủ đề', 'Theme color'),
                style: theme.textTheme.titleMedium?.copyWith(fontSize: 15)),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final p in AppPalette.values)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: p == AppPalette.values.last ? 0 : 8),
                      child: _PaletteCard(
                        palette: p,
                        label: vi ? p.labelVi : p.labelEn,
                        selected: tp.palette == p,
                        onTap: () => tp.setPalette(p),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Text(context.tr('Chế độ', 'Mode'),
                style: theme.textTheme.titleMedium?.copyWith(fontSize: 15)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _ModeButton(
                    icon: Icons.light_mode_outlined,
                    label: context.tr('Chế độ sáng', 'Light mode'),
                    selected: !isDark,
                    onTap: () => tp.setMode(ThemeMode.light),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ModeButton(
                    icon: Icons.dark_mode_outlined,
                    label: context.tr('Chế độ tối', 'Dark mode'),
                    selected: isDark,
                    onTap: () => tp.setMode(ThemeMode.dark),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PaletteCard extends StatelessWidget {
  const _PaletteCard({
    required this.palette,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final AppPalette palette;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: Material(
        color: selected
            ? Color.alphaBlend(
                palette.color.withValues(alpha: 0.10), scheme.surfaceContainerLowest)
            : scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? palette.color : scheme.outline,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(color: palette.color, shape: BoxShape.circle),
                  child: selected
                      ? const Icon(Icons.check_rounded, size: 18, color: Colors.white)
                      : null,
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                    color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = selected ? Colors.white : scheme.onSurface;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: Material(
        color: selected ? scheme.primary : scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: selected ? scheme.primary : scheme.outline),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 13),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: selected ? Colors.white : scheme.onSurfaceVariant),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: fg),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------- Thông báo

class _NotificationCard extends StatelessWidget {
  const _NotificationCard();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final cfg = settings.reminders;
    final messenger = ScaffoldMessenger.of(context);
    final denied = context.tr(
      'Bạn chưa cấp quyền thông báo. Hãy bật trong Cài đặt hệ thống.',
      'Notification permission was not granted. Enable it in system settings.',
    );

    Future<void> apply(ReminderConfig c) async {
      final granted = await settings.updateReminders(c);
      if (!granted) messenger.showSnackBar(SnackBar(content: Text(denied)));
    }

    final master = cfg.dueEnabled || cfg.streakEnabled;
    final time =
        '${cfg.hour.toString().padLeft(2, '0')}:${cfg.minute.toString().padLeft(2, '0')}';

    return _group([
      _Row(
        icon: Icons.notifications_none_rounded,
        title: context.tr('Thông báo', 'Notifications'),
        subtitle: context.tr(
          'Chuỗi ngày học và từ đến hạn ôn',
          'Streak and due-word alerts',
        ),
        trailing: Switch(
          value: master,
          onChanged: (v) => apply(cfg.copyWith(dueEnabled: v, streakEnabled: v)),
        ),
      ),
      _Row(
        icon: Icons.alarm_rounded,
        title: context.tr('Nhắc học hằng ngày', 'Daily learning reminder'),
        subtitle: context.tr('Mỗi ngày vào giờ bạn đặt', 'Every day at your time'),
        trailing: Switch(
          value: cfg.dailyEnabled,
          onChanged: (v) => apply(cfg.copyWith(dailyEnabled: v)),
        ),
      ),
      _Row(
        icon: Icons.schedule_rounded,
        title: context.tr('Giờ nhắc', 'Reminder time'),
        enabled: cfg.dailyEnabled || cfg.dueEnabled,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              time,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            _chevron(context),
          ],
        ),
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
    ]);
  }
}

// ------------------------------------------------------- Dữ liệu và sao lưu

class _DataCard extends StatefulWidget {
  const _DataCard();

  @override
  State<_DataCard> createState() => _DataCardState();
}

class _DataCardState extends State<_DataCard> {
  bool _busy = false;

  Future<void> _import() async {
    final importer = Provider.of<OxfordImporter>(context, listen: false);
    final decks = context.read<DeckProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final done = context.tr('Các bộ Oxford 3000 đã có sẵn trên máy.',
        'The Oxford 3000 lessons are already on this device.');
    final fail = context.tr('Không nạp được dữ liệu. Vui lòng thử lại.',
        'Could not import the data. Please try again.');
    setState(() => _busy = true);
    try {
      final added = await importer.importNow();
      await decks.load();
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(
        content: Text(added == 0
            ? done
            : context.tr('Đã thêm $added từ vào các bài Oxford 3000.',
                'Added $added words to the Oxford 3000 lessons.')),
      ));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(fail)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final sync = context.watch<SyncProvider>();
    final settings = context.watch<SettingsProvider>();
    final last = settings.lastBackup;
    final canCloud = auth.isAvailable && auth.isSignedIn;
    final busy = _busy || sync.busy;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          if (busy) const LinearProgressIndicator(minHeight: 3),
          _Row(
            icon: Icons.cloud_upload_outlined,
            title: context.tr('Sao lưu lên đám mây', 'Back up to the cloud'),
            subtitle: !auth.isAvailable
                ? context.tr('Chưa cấu hình Firebase', 'Firebase is not configured')
                : (last == null
                    ? context.tr('Chưa sao lưu lần nào', 'Never backed up')
                    : context.tr('Gần nhất: ${formatDateTime(last)}',
                        'Last: ${formatDateTime(last)}')),
            enabled: canCloud && !busy,
            trailing: _chevron(context),
            onTap: () async {
              final messenger = ScaffoldMessenger.of(context);
              final message = await sync.backup(
                confirmOverwrite: (existing) async {
                  if (!context.mounted) return false;
                  final at = existing.at;
                  final when = at == null ? '' : ' (${formatDateTime(at)})';
                  return showConfirmDialog(
                    context,
                    title: context.tr('Ghi đè bản sao lưu cũ?', 'Overwrite the existing backup?'),
                    message: context.tr(
                      'Trên đám mây đã có một bản sao lưu$when mà máy này chưa có. '
                          'Nếu tiếp tục, bản đó sẽ bị thay thế và không lấy lại được. '
                          'Muốn giữ tiến độ cũ, hãy bấm Hủy rồi chọn "Khôi phục từ đám mây".',
                      'The cloud already has a backup$when that is not on this device. '
                          'If you continue, it will be replaced and cannot be recovered. '
                          'To keep your old progress, cancel and choose "Restore from the cloud".',
                    ),
                    confirmLabel: context.tr('Ghi đè', 'Overwrite'),
                  );
                },
              );
              if (message == null) return;
              messenger.showSnackBar(SnackBar(content: Text(message)));
            },
          ),
          const Divider(indent: 66, endIndent: 16),
          _Row(
            icon: Icons.cloud_download_outlined,
            title: context.tr('Khôi phục từ đám mây', 'Restore from the cloud'),
            subtitle: context.tr('Thay thế bộ từ hiện có trên máy',
                'Replaces the decks on this device'),
            enabled: canCloud && !busy,
            trailing: _chevron(context),
            onTap: () async {
              final messenger = ScaffoldMessenger.of(context);
              final ok = await showConfirmDialog(
                context,
                title: context.tr('Khôi phục dữ liệu?', 'Restore data?'),
                message: context.tr(
                  'Toàn bộ bộ từ, từ vựng, lịch sử học và quiz trên máy sẽ bị thay bằng bản sao lưu trên đám mây.',
                  'All decks, words, study and quiz history on this device will be replaced by the cloud backup.',
                ),
                confirmLabel: context.tr('Khôi phục', 'Restore'),
              );
              if (!ok) return;
              final message = await sync.restore();
              if (message == null) return;
              messenger.showSnackBar(SnackBar(content: Text(message)));
            },
          ),
          const Divider(indent: 66, endIndent: 16),
          _Row(
            icon: Icons.library_add_outlined,
            title: context.tr('Nạp bộ từ Oxford 3000', 'Import Oxford 3000'),
            subtitle: context.tr(
              'Thêm lại các bài cấp A1–B2 (bài đã có sẽ được bỏ qua)',
              'Re-add the A1–B2 lessons (existing ones are skipped)',
            ),
            enabled: !busy,
            trailing: _chevron(context),
            onTap: _import,
          ),
          const Divider(indent: 66, endIndent: 16),
          _Row(
            icon: Icons.fact_check_outlined,
            title: context.tr('Nguồn dữ liệu học tập', 'Data sources'),
            subtitle: context.tr('Nguồn gốc và giấy phép của từ vựng',
                'Origin and licences of the vocabulary'),
            trailing: _chevron(context),
            onTap: () => Navigator.of(context).pushNamed(AppRoutes.dataSources),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------- Khác

class _OtherCard extends StatelessWidget {
  const _OtherCard();

  @override
  Widget build(BuildContext context) {
    void open(LegalPage p) => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => LegalScreen(page: p)),
        );

    return _group([
      _Row(
        icon: Icons.shield_outlined,
        title: context.tr('Chính sách quyền riêng tư', 'Privacy Policy'),
        trailing: _chevron(context),
        onTap: () => open(LegalPage.privacy),
      ),
      _Row(
        icon: Icons.description_outlined,
        title: context.tr('Điều khoản sử dụng', 'Terms and Conditions'),
        trailing: _chevron(context),
        onTap: () => open(LegalPage.terms),
      ),
      _Row(
        icon: Icons.info_outline_rounded,
        title: context.tr('Giới thiệu VocabUp', 'About VocabUp'),
        subtitle: context.tr('Phiên bản 1.0.0', 'Version 1.0.0'),
        trailing: _chevron(context),
        onTap: () => showAboutDialog(
          context: context,
          applicationName: AppConstants.appName,
          applicationVersion: '1.0.0',
          applicationIcon: const Icon(Icons.menu_book_rounded, size: 36),
          children: [
            Text(context.tr(
              'Ứng dụng học từ vựng tiếng Anh bằng flashcard và thuật toán lặp lại '
                  'ngắt quãng SM-2. Đồ án môn học.',
              'An English vocabulary app using flashcards and the SM-2 spaced repetition '
                  'algorithm. A course project.',
            )),
          ],
        ),
      ),
    ]);
  }
}

// ------------------------------------------------------------------ Đăng xuất

class _LogoutButton extends StatelessWidget {
  const _LogoutButton();

  Future<void> _logout(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final navigator = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => const _LogoutDialog(),
    );
    if (ok != true) return;
    await auth.signOut();
    navigator.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      label: context.tr('Đăng xuất', 'Log Out'),
      child: Material(
        color: dark ? const Color(0xFF3B1D2A) : const Color(0xFFFFF1F2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: dark ? const Color(0xFF7F2A44) : const Color(0xFFFECDD3),
            width: 1.5,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _logout(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 15),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.logout_rounded, size: 19, color: AppColors.danger),
                const SizedBox(width: 8),
                Text(
                  context.tr('Đăng xuất', 'Log Out'),
                  style: const TextStyle(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LogoutDialog extends StatelessWidget {
  const _LogoutDialog();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 40),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: Color(0xFFFFF1F2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.logout_rounded, color: AppColors.danger, size: 26),
            ),
            const SizedBox(height: 14),
            Text(
              context.tr('Đăng xuất', 'Log Out'),
              style: theme.textTheme.titleLarge?.copyWith(fontSize: 20),
            ),
            const SizedBox(height: 8),
            Text(
              context.tr(
                'Bạn có chắc muốn đăng xuất không?',
                'Are you sure you want to log out?',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(context.tr('Hủy', 'Cancel')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: AppColors.danger,
                    ),
                    onPressed: () => Navigator.of(context).pop(true),
                    child: Text(context.tr('Đăng xuất', 'Log Out')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
