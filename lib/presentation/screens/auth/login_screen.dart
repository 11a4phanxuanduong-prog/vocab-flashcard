import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';
import 'auth_widgets.dart';
import 'forgot_password_dialog.dart';

/// Màn hình đăng nhập: email và mật khẩu, hoặc tài khoản Google.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hide = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _finish(Future<String?> Function(AuthProvider) run) async {
    final auth = context.read<AuthProvider>();
    final navigator = Navigator.of(context);
    setState(() => _error = null);
    final error = await run(auth);
    if (!mounted) return;
    if (error == null) {
      navigator.pushNamedAndRemoveUntil(AppRoutes.main, (_) => false);
    } else {
      setState(() => _error = error);
    }
  }

  void _submit() {
    if (!(_form.currentState?.validate() ?? false)) return;
    _finish((a) => a.signInWithEmail(_email.text, _password.text));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);

    return AuthScaffold(
      title: context.tr('Chào mừng trở lại', 'Welcome back'),
      subtitle: context.tr(
        'Đăng nhập để tiếp tục học từ vựng.',
        'Log in to keep learning vocabulary.',
      ),
      footer: AuthSwitchLink(
        question: context.tr('Chưa có tài khoản?', "Don't have an account?"),
        action: context.tr('Đăng ký', 'Sign up'),
        onTap: () => Navigator.of(context).pushNamed(AppRoutes.signup),
      ),
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              AuthField(
                controller: _email,
                label: 'Email',
                icon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: (v) => validateEmail(context, v),
              ),
              const SizedBox(height: 16),
              AuthField(
                controller: _password,
                label: context.tr('Mật khẩu', 'Password'),
                icon: Icons.lock_outline_rounded,
                obscure: _hide,
                action: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                validator: (v) => validatePassword(context, v),
                suffix: IconButton(
                  tooltip: context.tr('Hiện/ẩn mật khẩu', 'Show/hide password'),
                  icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                  onPressed: () => setState(() => _hide = !_hide),
                ),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: auth.busy
                ? null
                : () => showDialog<void>(
                      context: context,
                      builder: (_) => ForgotPasswordDialog(initialEmail: _email.text.trim()),
                    ),
            child: Text(context.tr('Quên mật khẩu?', 'Forgot password?')),
          ),
        ),
        if (_error != null && auth.isAvailable) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
        ],
        const SizedBox(height: 12),
        if (auth.busy)
          const Center(child: CircularProgressIndicator())
        else ...[
          FilledButton(
            onPressed: _submit,
            child: Text(context.tr('Đăng nhập', 'Log in')),
          ),
          const SizedBox(height: 16),
          const OrDivider(),
          const SizedBox(height: 16),
          GoogleSignInButton(onPressed: () => _finish((a) => a.signInWithGoogle())),
        ],
        if (!auth.isAvailable) ...[
          const SizedBox(height: 16),
          Card(
            color: theme.colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                context.tr(
                  'Ứng dụng chưa được cấu hình Firebase nên chưa đăng nhập được. '
                      'Xem README.md, mục "Cấu hình Firebase và đăng nhập Google".',
                  'Firebase is not configured, so sign-in is unavailable. '
                      'See README.md, "Firebase setup".',
                ),
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
