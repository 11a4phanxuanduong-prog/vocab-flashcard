import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vocab_flashcard/app.dart';
import 'package:vocab_flashcard/app_providers.dart';
import 'package:vocab_flashcard/core/constants/app_constants.dart';
import 'package:vocab_flashcard/data/models/deck.dart';
import 'package:vocab_flashcard/data/repositories/settings_repository.dart';
import 'package:vocab_flashcard/presentation/screens/settings/settings_screen.dart';
import 'package:vocab_flashcard/presentation/providers/theme_provider.dart';

import 'support/fakes.dart';

Future<void> _pumpApp(WidgetTester tester, TestEnv env) async {
  SharedPreferences.setMockInitialValues({});
  final themeProvider = ThemeProvider(SettingsRepository());
  await themeProvider.load();

  await tester.pumpWidget(
    MultiProvider(
      providers: buildAppProviders(themeProvider: themeProvider, deps: env.deps()),
      child: const VocabApp(),
    ),
  );
}

void main() {
  testWidgets('Splash chuyển sang khung chính và hiện danh sách bộ từ',
      (tester) async {
    final env = TestEnv(
      decks: [Deck(id: 1, name: 'Bộ thử nghiệm', createdAt: DateTime(2026, 1, 1))],
    );
    await _pumpApp(tester, env);

    expect(find.text(AppConstants.appName), findsOneWidget);

    await tester.pump(AppConstants.splashDuration);
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Bộ thử nghiệm'), findsOneWidget);
  });

  testWidgets('Có thể chuyển giữa các tab', (tester) async {
    final env = TestEnv();
    await _pumpApp(tester, env);
    await tester.pump(AppConstants.splashDuration);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Thống kê').last);
    await tester.pumpAndSettle();
    expect(find.text('Số từ đã học'), findsOneWidget);

    await tester.tap(find.text('Cài đặt').last);
    await tester.pumpAndSettle();
    expect(find.text('Nhắc học'), findsOneWidget);
  });

  testWidgets('Không còn khóa PIN: vào thẳng ứng dụng sau khi đăng nhập', (tester) async {
    final env = TestEnv();
    await _pumpApp(tester, env);
    await tester.pump(AppConstants.splashDuration);
    await tester.pumpAndSettle();

    expect(find.text('Nhập mã PIN'), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('Chưa đăng nhập thì bị giữ ở màn hình đăng nhập Google', (tester) async {
    final env = TestEnv(signedIn: false);
    await _pumpApp(tester, env);
    await tester.pump(AppConstants.splashDuration);
    await tester.pumpAndSettle();

    expect(find.text('Đăng nhập'), findsOneWidget);
    expect(find.text('Tiếp tục với Google'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    // Không có đăng nhập bằng email/mật khẩu hay đăng ký.
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Chưa có tài khoản? Đăng ký'), findsNothing);
  });

  testWidgets('Đăng nhập Google thành công thì vào ứng dụng', (tester) async {
    final env = TestEnv(signedIn: false);
    await _pumpApp(tester, env);
    await tester.pump(AppConstants.splashDuration);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tiếp tục với Google'));
    await tester.pumpAndSettle();

    expect(env.auth.googleCalls, 1);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('Đăng nhập Google thất bại thì hiện lỗi và không vào được', (tester) async {
    final env = TestEnv(signedIn: false);
    env.auth = FakeAuthService(signedIn: false, failWith: 'Bạn đã hủy đăng nhập Google.');
    await _pumpApp(tester, env);
    await tester.pump(AppConstants.splashDuration);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tiếp tục với Google'));
    await tester.pumpAndSettle();

    expect(find.text('Bạn đã hủy đăng nhập Google.'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('Chưa cấu hình Firebase thì báo rõ trên màn hình đăng nhập', (tester) async {
    final env = TestEnv(signedIn: false, authAvailable: false);
    await _pumpApp(tester, env);
    await tester.pump(AppConstants.splashDuration);
    await tester.pumpAndSettle();

    expect(find.textContaining('chưa được cấu hình Firebase'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('Đăng xuất thì quay về màn hình đăng nhập', (tester) async {
    final env = TestEnv();
    await _pumpApp(tester, env);
    await tester.pump(AppConstants.splashDuration);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cài đặt').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Đăng xuất'),
      300,
      scrollable: find
          .descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable))
          .first,
    );
    await tester.ensureVisible(find.text('Đăng xuất'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đăng xuất'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đăng xuất').last);
    await tester.pumpAndSettle();

    expect(find.text('Tiếp tục với Google'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  test('ThemeProvider lưu và đọc lại chế độ giao diện', () async {
    SharedPreferences.setMockInitialValues({});
    final first = ThemeProvider(SettingsRepository());
    await first.setMode(ThemeMode.dark);

    final second = ThemeProvider(SettingsRepository());
    await second.load();
    expect(second.mode, ThemeMode.dark);
  });
}
