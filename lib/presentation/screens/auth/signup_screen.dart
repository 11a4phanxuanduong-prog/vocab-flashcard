import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';
import 'auth_widgets.dart';

/// Tạo tài khoản mới bằng email và mật khẩu.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _hide = true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final auth = context.read<AuthProvider>();
    final navigator = Navigator.of(context);
    setState(() => _error = null);
    final error = await auth.signUpWithEmail(_email.text, _password.text, _name.text);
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
      showBack: true,
      title: context.tr('Tạo tài khoản', 'Create account'),
      subtitle: context.tr(
        'Bắt đầu hành trình học từ vựng của bạn.',
        'Start your vocabulary journey.',
      ),
      footer: AuthSwitchLink(
        question: context.tr('Đã có tài khoản?', 'Already have an account?'),
        action: context.tr('Đăng nhập', 'Log in'),
        onTap: () => Navigator.of(context).maybePop(),
      ),
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              AuthField(
                controller: _name,
                label: context.tr('Họ và tên', 'Full name'),
                icon: Icons.person_outline_rounded,
                autofillHints: const [AutofillHints.name],
                validator: (v) => (v ?? '').trim().isEmpty
                    ? context.tr('Hãy nhập tên', 'Enter your name')
                    : null,
              ),
              const SizedBox(height: 16),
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
                validator: (v) => validatePassword(context, v),
                suffix: IconButton(
                  tooltip: context.tr('Hiện/ẩn mật khẩu', 'Show/hide password'),
                  icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                  onPressed: () => setState(() => _hide = !_hide),
                ),
              ),
              const SizedBox(height: 16),
              AuthField(
                controller: _confirm,
                label: context.tr('Nhập lại mật khẩu', 'Confirm password'),
                icon: Icons.lock_outline_rounded,
                obscure: _hide,
                action: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                validator: (v) => v == _password.text
                    ? null
                    : context.tr('Mật khẩu không khớp', 'Passwords do not match'),
              ),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
        ],
        const SizedBox(height: 20),
        if (auth.busy)
          const Center(child: CircularProgressIndicator())
        else
          FilledButton(
            onPressed: _submit,
            child: Text(context.tr('Tạo tài khoản', 'Create account')),
          ),
      ],
    );
  }
}
