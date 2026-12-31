import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/locale_provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/services/image_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _name;

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsProvider>();
    final auth = context.read<AuthProvider>();
    _name = TextEditingController(
      text: settings.displayName.isNotEmpty
          ? settings.displayName
          : (auth.user?.displayName ?? ''),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final settings = context.read<SettingsProvider>();
    final path = await context.read<ImageService>().pickAndSave(prefix: 'avatar');
    if (path != null) await settings.setAvatarPath(path);
  }

  Future<void> _save() async {
    final settings = context.read<SettingsProvider>();
    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final tr = messenger.context.tr;

    await settings.setDisplayName(_name.text);
    String message = tr('Đã lưu hồ sơ', 'Profile saved');
    if (auth.isSignedIn) {
      final error = await auth.updateDisplayName(_name.text);
      if (error != null) message = tr('Đã lưu trên máy, nhưng chưa cập nhật tài khoản: $error', 'Saved on this device, but the account was not updated: $error');
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);

    final avatar = settings.avatarPath;
    final hasAvatar = avatar != null && File(avatar).existsSync();

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Hồ sơ cá nhân', 'Profile'))),
      body: Center(
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
          child: ListView(
            padding: const EdgeInsets.all(AppConstants.pagePadding),
            children: [
              Center(
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 52,
                      backgroundImage: hasAvatar ? FileImage(File(avatar)) : null,
                      child: hasAvatar ? null : const Icon(Icons.person, size: 52),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: theme.colorScheme.primary,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: Icon(Icons.camera_alt,
                              size: 18, color: theme.colorScheme.onPrimary),
                          onPressed: _pickAvatar,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (hasAvatar)
                Center(
                  child: TextButton(
                    onPressed: () => settings.setAvatarPath(null),
                    child: Text(context.tr('Xóa ảnh đại diện', 'Remove photo')),
                  ),
                ),
              const SizedBox(height: 16),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: context.tr('Tên hiển thị', 'Display name')),
              ),
              if (auth.user?.email != null) ...[
                const SizedBox(height: 12),
                InputDecorator(
                  decoration: const InputDecoration(labelText: 'Email'),
                  child: Text(auth.user!.email!),
                ),
              ],
              const SizedBox(height: 24),
              Text(context.tr('Mục tiêu học mỗi ngày', 'Daily goal'), style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    icon: const Icon(Icons.remove),
                    onPressed: () => settings.setDailyGoal(settings.dailyGoal - 1),
                  ),
                  SizedBox(
                    width: 120,
                    child: Text(
                      context.tr('${settings.dailyGoal} từ', '${settings.dailyGoal} words'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  IconButton.filledTonal(
                    icon: const Icon(Icons.add),
                    onPressed: () => settings.setDailyGoal(settings.dailyGoal + 1),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (final g in const [5, 10, 20, 30, 50])
                    ChoiceChip(
                      label: Text('$g'),
                      selected: settings.dailyGoal == g,
                      onSelected: (_) => settings.setDailyGoal(g),
                    ),
                ],
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: Text(context.tr('Lưu hồ sơ', 'Save profile')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
