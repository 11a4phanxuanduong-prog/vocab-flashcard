import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';
import 'auth_widgets.dart';

/// Hộp thoại quên mật khẩu: nhập email để nhận liên kết đặt lại mật khẩu.
class ForgotPasswordDialog extends StatefulWidget {
  const ForgotPasswordDialog({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<ForgotPasswordDialog> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final auth = context.read<AuthProvider>();
    if (auth.busy || !(_form.currentState?.validate() ?? false)) return;
    setState(() => _error = null);
    final error = await auth.sendPasswordReset(_email.text);
    if (!mounted) return;
    setState(() {
      _error = error;
      _sent = error == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().busy;
    final theme = Theme.of(context);

    return AlertDialog(
      scrollable: true,
      title: Text(context.tr('Đặt lại mật khẩu', 'Reset password')),
      content: _sent
          ? Text(
              context.tr(
                'Nếu ${_email.text.trim()} đã đăng ký, bạn sẽ nhận được email chứa liên kết '
                    'đặt lại mật khẩu. Hãy kiểm tra cả mục Thư rác.',
                'If ${_email.text.trim()} is registered, you will receive an email with a link '
                    'to reset your password. Check your spam folder too.',
              ),
            )
          : Form(
              key: _form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr(
                      'Nhập email đã đăng ký để nhận liên kết đặt lại mật khẩu.',
                      'Enter your registered email to receive a reset link.',
                    ),
                  ),
                  const SizedBox(height: 16),
                  AuthField(
                    controller: _email,
                    label: 'Email',
                    icon: Icons.mail_outline_rounded,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    action: TextInputAction.done,
                    onSubmitted: (_) => _send(),
                    validator: (v) => validateEmail(context, v),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                  ],
                ],
              ),
            ),
      actions: _sent
          ? [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(context.tr('Đóng', 'Close')),
              ),
            ]
          : [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(context.tr('Hủy', 'Cancel')),
              ),
              TextButton(
                onPressed: busy ? null : _send,
                child: Text(context.tr('Gửi liên kết', 'Send link')),
              ),
            ],
    );
  }
}
