import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';

/// Ba màn giới thiệu: Học, Luyện tập, Tiến độ. Chỉ hiện ở lần mở đầu tiên.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _icons = [
    Icons.style_rounded,
    Icons.quiz_rounded,
    Icons.insights_rounded,
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final repo = context.read<SettingsRepository>();
    final needsLogin = context.read<AuthProvider>().requiresLogin;
    final navigator = Navigator.of(context);
    await repo.setOnboardingDone();
    navigator.pushReplacementNamed(needsLogin ? AppRoutes.login : AppRoutes.main);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final titles = [
      context.tr('Học từ mới mỗi ngày', 'Learn new words every day'),
      context.tr('Luyện tập với quiz vui', 'Practice with fun quizzes'),
      context.tr('Theo dõi tiến độ', 'Track your progress'),
    ];
    final bodies = [
      context.tr(
        'Hơn 3.000 từ Oxford chia theo cấp độ và chủ đề, mỗi bài chỉ khoảng 10 từ.',
        'Over 3,000 Oxford words grouped by level and topic, about 10 words per lesson.',
      ),
      context.tr(
        'Lật thẻ, nghe phát âm và làm quiz để nhớ từ lâu hơn.',
        'Flip cards, listen to pronunciation and take quizzes to remember longer.',
      ),
      context.tr(
        'Giữ chuỗi ngày học và xem mình tiến bộ qua biểu đồ.',
        'Keep your streak going and watch your progress in charts.',
      ),
    ];
    final last = _page == 2;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 12, 0),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 150),
                  opacity: last ? 0 : 1,
                  child: TextButton(
                    onPressed: last ? null : _finish,
                    child: Text(
                      context.tr('Bỏ qua', 'Skip'),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: 3,
                onPageChanged: (i) => setState(() => _page = i),
                // Màn hình thấp hoặc chữ to thì cuộn được thay vì tràn.
                itemBuilder: (context, i) => Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      children: [
                      _Illustration(icon: _icons[i]),
                      const SizedBox(height: 36),
                      Text(
                        titles[i],
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontSize: 26),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        bodies[i],
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.45,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 3; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _page ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page ? scheme.primary : scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              child: FilledButton(
                onPressed: last
                    ? _finish
                    : () => _controller.nextPage(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOut,
                        ),
                child: Text(
                  last
                      ? context.tr('Bắt đầu', 'Get started')
                      : context.tr('Tiếp', 'Next'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Illustration extends StatelessWidget {
  const _Illustration({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 260,
      height: 260,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 260,
            height: 260,
            decoration: BoxDecoration(
              color: scheme.primaryContainer.withValues(alpha: 0.55),
              shape: BoxShape.circle,
            ),
          ),
          Container(
            width: 190,
            height: 190,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              shape: BoxShape.circle,
            ),
          ),
          Transform.rotate(
            angle: -0.12,
            child: Container(
              width: 128,
              height: 138,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
          Container(
            width: 132,
            height: 144,
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: scheme.primary.withValues(alpha: 0.35),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 64),
          ),
          Positioned(
            right: 40,
            top: 44,
            child: _Dot(color: const Color(0xFFC6F5E9), size: 34),
          ),
          Positioned(
            left: 36,
            bottom: 56,
            child: _Dot(color: scheme.primary.withValues(alpha: 0.5), size: 20),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}
