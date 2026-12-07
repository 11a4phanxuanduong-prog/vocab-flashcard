import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../providers/auth_provider.dart';
import 'auth_widgets.dart';

/// Màn hình đăng nhập bắt buộc: chỉ có đăng nhập bằng tài khoản Google.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String? _error;

  Future<void> _google() async {
    final auth = context.read<AuthProvider>();
    final navigator = Navigator.of(context);
    setState(() => _error = null);
    final error = await auth.signInWithGoogle();
    if (!mounted) return;
    if (error == null) {
      navigator.pushNamedAndRemoveUntil(AppRoutes.main, (_) => false);
    } else {
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);

    return AuthScaffold(
      title: 'Đăng nhập',
      children: [
        Text(
          'Đăng nhập bằng tài khoản Google để sử dụng ứng dụng.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 24),
        if (auth.busy)
          const Center(child: CircularProgressIndicator())
        else
          GoogleSignInButton(onPressed: _google),
        if (!auth.isAvailable) ...[
          const SizedBox(height: 16),
          Card(
            color: theme.colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Ứng dụng chưa được cấu hình Firebase nên chưa đăng nhập được. '
                'Xem README.md, mục "Cấu hình Firebase và đăng nhập Google".',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ),
        ],
        // Khi chưa cấu hình Firebase, thẻ thông báo phía trên đã giải thích nên không lặp lại lỗi.
        if (_error != null && auth.isAvailable) ...[
          const SizedBox(height: 12),
          Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: theme.colorScheme.error)),
        ],
      ],
    );
  }
}
