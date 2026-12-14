import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routes/app_routes.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';
import '../auth/auth_widgets.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _scale = Tween<double>(begin: 0.8, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _controller.forward();
    _route();
  }

  /// Lần đầu: giới thiệu. Sau đó: chưa đăng nhập thì sang đăng nhập, rồi vào ứng dụng.
  Future<void> _route() async {
    final repo = context.read<SettingsRepository>();
    final auth = context.read<AuthProvider>();
    final navigator = Navigator.of(context);
    var onboarded = true;
    try {
      onboarded = await repo.getOnboardingDone();
    } catch (_) {}
    await Future<void>.delayed(AppConstants.splashDuration);
    if (!mounted) return;
    final target = !onboarded
        ? AppRoutes.onboarding
        : (auth.requiresLogin ? AppRoutes.login : AppRoutes.main);
    navigator.pushReplacementNamed(target);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            top: -120,
            left: -100,
            child: _Glow(size: 380, color: scheme.primary.withValues(alpha: 0.14)),
          ),
          Positioned(
            bottom: -110,
            right: -90,
            child: _Glow(size: 320, color: const Color(0xFFC6F5E9).withValues(alpha: 0.7)),
          ),
          Center(
            child: FadeTransition(
              opacity: _fade,
              child: ScaleTransition(
                scale: _scale,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const BrandMark(size: 96),
                    const SizedBox(height: 22),
                    Text(
                      AppConstants.appName,
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontSize: 32),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      context.tr('Học từ vựng, nhớ thật lâu', 'Learn words. Remember them.'),
                      style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 15),
                    ),
                    const SizedBox(height: 36),
                    const SizedBox(
                      width: 26,
                      height: 26,
                      child: CircularProgressIndicator(strokeWidth: 3),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}
