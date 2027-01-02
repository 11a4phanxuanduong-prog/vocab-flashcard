import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vocab_flashcard/app.dart';
import 'package:vocab_flashcard/app_providers.dart';
import 'package:vocab_flashcard/core/constants/app_constants.dart';
import 'package:vocab_flashcard/core/theme/app_colors.dart';
import 'package:vocab_flashcard/data/models/deck.dart';
import 'package:vocab_flashcard/data/repositories/settings_repository.dart';
import 'package:vocab_flashcard/presentation/providers/theme_provider.dart';
import 'package:vocab_flashcard/presentation/screens/settings/settings_screen.dart';
import 'package:vocab_flashcard/presentation/widgets/app_bottom_nav.dart';

import 'support/fakes.dart';

Future<void> _pumpApp(
  WidgetTester tester,
  TestEnv env, {
  bool onboarded = true,
}) async {
  SharedPreferences.setMockInitialValues({if (onboarded) 'onboarding_done': true});
  final themeProvider = ThemeProvider(SettingsRepository());
  await themeProvider.load();

  await tester.pumpWidget(
    MultiProvider(
      providers: buildAppProviders(themeProvider: themeProvider, deps: env.deps()),
      child: const VocabApp(),
    ),
  );
}

Future<void> _openApp(WidgetTester tester, TestEnv env, {bool onboarded = true}) async {
  await _pumpApp(tester, env, onboarded: onboarded);
  await tester.pump(AppConstants.splashDuration);
  await tester.pumpAndSettle();
}

Future<void> _scrollSettingsTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    300,
    scrollable: find
        .descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable))
        .first,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Splash chuyển sang Trang chủ với thanh tab 4 mục', (tester) async {
    final env = TestEnv();
    await _pumpApp(tester, env);

    expect(find.text(AppConstants.appName), findsOneWidget);

    await tester.pump(AppConstants.splashDuration);
    await tester.pumpAndSettle();

    expect(find.byType(AppBottomNav), findsOneWidget);
    expect(find.text('Trang chủ'), findsOneWidget);
    expect(find.text('Học'), findsOneWidget);
    expect(find.text('Thống kê'), findsOneWidget);
    expect(find.text('Cài đặt'), findsOneWidget);
    expect(find.textContaining('Chuỗi'), findsWidgets);
  });

  testWidgets('Lần mở đầu tiên hiện 3 màn giới thiệu rồi vào ứng dụng', (tester) async {
    final env = TestEnv();
    await _openApp(tester, env, onboarded: false);

    expect(find.text('Học từ mới mỗi ngày'), findsOneWidget);
    await tester.tap(find.text('Tiếp'));
    await tester.pumpAndSettle();
    expect(find.text('Luyện tập với quiz vui'), findsOneWidget);
    await tester.tap(find.text('Tiếp'));
    await tester.pumpAndSettle();
    expect(find.text('Theo dõi tiến độ'), findsOneWidget);

    await tester.tap(find.text('Bắt đầu'));
    await tester.pumpAndSettle();
    expect(find.byType(AppBottomNav), findsOneWidget);
  });

  testWidgets('Tab Học hiện bộ từ của người dùng và nhóm Oxford', (tester) async {
    final env = TestEnv(
      decks: [Deck(id: 1, name: 'Bộ thử nghiệm', createdAt: DateTime(2026, 1, 1))],
    );
    await _openApp(tester, env);

    await tester.tap(find.text('Học'));
    await tester.pumpAndSettle();

    expect(find.text('Bộ thử nghiệm'), findsOneWidget);
    expect(find.text('Ôn tập'), findsOneWidget);
    expect(find.text('Quiz'), findsOneWidget);

    // Quiz: chọn "Bộ của tôi" thì bộ đầu tiên được chọn sẵn làm phạm vi.
    await tester.tap(find.text('Quiz'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Bộ của tôi'));
    await tester.pumpAndSettle();
    final chip = tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Bộ thử nghiệm'));
    expect(chip.selected, isTrue);
  });

  testWidgets('Thêm từ mới vào bộ của mình', (tester) async {
    final deck = Deck(id: 1, name: 'Bộ thử nghiệm', createdAt: DateTime(2026, 1, 1));
    final env = TestEnv(decks: [deck]);
    await _openApp(tester, env);
    await tester.tap(find.text('Học'));
    await tester.pumpAndSettle();
    // Bộ còn trống: chạm vào mở thẳng danh sách từ để thêm.
    await tester.tap(find.text('Bộ thử nghiệm'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FloatingActionButton, 'Thêm từ'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Từ *'), 'apple');
    await tester.enterText(find.widgetWithText(TextFormField, 'Nghĩa *'), 'quả táo');
    final save = find.widgetWithText(FilledButton, 'Thêm từ');
    await tester.scrollUntilVisible(save, 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Chọn ảnh'), findsOneWidget);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(env.words.items.map((w) => (w.word, w.meaning)), [('apple', 'quả táo')]);
  });

  testWidgets('Có thể chuyển giữa các tab', (tester) async {
    final env = TestEnv();
    await _openApp(tester, env);

    await tester.tap(find.text('Thống kê'));
    await tester.pumpAndSettle();
    expect(find.text('Số từ đã học'), findsOneWidget);

    await tester.tap(find.text('Cài đặt'));
    await tester.pumpAndSettle();
    await _scrollSettingsTo(tester, find.text('Nhắc học hằng ngày'));
    expect(find.text('Nhắc học hằng ngày'), findsOneWidget);
  });

  testWidgets('Không còn khóa PIN: vào thẳng ứng dụng sau khi đăng nhập', (tester) async {
    final env = TestEnv();
    await _openApp(tester, env);

    expect(find.text('Nhập mã PIN'), findsNothing);
    expect(find.byType(AppBottomNav), findsOneWidget);
  });

  testWidgets('Chưa đăng nhập thì bị giữ ở màn hình đăng nhập', (tester) async {
    final env = TestEnv(signedIn: false);
    await _openApp(tester, env);

    expect(find.text('Chào mừng trở lại'), findsOneWidget);
    expect(find.text('Tiếp tục với Google'), findsOneWidget);
    expect(find.text('Đăng nhập'), findsOneWidget);
    expect(find.byType(AppBottomNav), findsNothing);
    expect(find.byType(TextFormField), findsNWidgets(2));
  });

  testWidgets('Đăng nhập Google thành công thì vào ứng dụng', (tester) async {
    final env = TestEnv(signedIn: false);
    await _openApp(tester, env);

    await tester.ensureVisible(find.text('Tiếp tục với Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tiếp tục với Google'));
    await tester.pumpAndSettle();

    expect(env.auth.googleCalls, 1);
    expect(find.byType(AppBottomNav), findsOneWidget);
  });

  testWidgets('Đăng nhập Google thất bại thì hiện lỗi và không vào được', (tester) async {
    final env = TestEnv(signedIn: false);
    env.auth = FakeAuthService(signedIn: false, failWith: 'Bạn đã hủy đăng nhập Google.');
    await _openApp(tester, env);

    await tester.ensureVisible(find.text('Tiếp tục với Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tiếp tục với Google'));
    await tester.pumpAndSettle();

    expect(find.text('Bạn đã hủy đăng nhập Google.'), findsOneWidget);
    expect(find.byType(AppBottomNav), findsNothing);
  });

  testWidgets('Đăng nhập bằng email và mật khẩu', (tester) async {
    final env = TestEnv(signedIn: false);
    await _openApp(tester, env);

    // Bỏ trống thì báo lỗi, không đăng nhập.
    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();
    expect(find.text('Hãy nhập email'), findsOneWidget);
    expect(find.byType(AppBottomNav), findsNothing);

    await tester.enterText(find.byType(TextFormField).at(0), 'hocvien@gmail.com');
    await tester.enterText(find.byType(TextFormField).at(1), '123456');
    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();

    expect(find.byType(AppBottomNav), findsOneWidget);
  });

  testWidgets('Quên mật khẩu: kiểm tra email rồi gửi liên kết đặt lại', (tester) async {
    final env = TestEnv(signedIn: false);
    await _openApp(tester, env);

    await tester.enterText(find.byType(TextFormField).at(0), 'hocvien');
    await tester.tap(find.text('Quên mật khẩu?'));
    await tester.pumpAndSettle();

    // Email đã gõ ở màn đăng nhập được điền sẵn; sai định dạng thì không gửi.
    final field = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextFormField),
    );
    expect(find.descendant(of: field, matching: find.text('hocvien')), findsOneWidget);
    await tester.tap(find.text('Gửi liên kết'));
    await tester.pumpAndSettle();
    expect(find.text('Email không hợp lệ'), findsOneWidget);
    expect(env.auth.resetEmails, isEmpty);

    await tester.enterText(field, 'hocvien@gmail.com');
    await tester.tap(find.text('Gửi liên kết'));
    await tester.pumpAndSettle();
    expect(env.auth.resetEmails, ['hocvien@gmail.com']);
    expect(find.textContaining('Nếu hocvien@gmail.com đã đăng ký'), findsOneWidget);

    await tester.tap(find.text('Đóng'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(AppBottomNav), findsNothing);
  });

  testWidgets('Quên mật khẩu: gửi lỗi thì báo trong hộp thoại', (tester) async {
    final env = TestEnv(signedIn: false);
    env.auth = FakeAuthService(signedIn: false, failWith: 'Không có kết nối mạng.');
    await _openApp(tester, env);

    await tester.tap(find.text('Quên mật khẩu?'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextFormField)),
      'hocvien@gmail.com',
    );
    await tester.tap(find.text('Gửi liên kết'));
    await tester.pumpAndSettle();
    expect(find.text('Không có kết nối mạng.'), findsOneWidget);
    expect(find.text('Gửi liên kết'), findsOneWidget);
  });

  testWidgets('Tạo tài khoản mới bằng email', (tester) async {
    final env = TestEnv(signedIn: false);
    await _openApp(tester, env);

    await tester.ensureVisible(find.text('Đăng ký'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đăng ký'));
    await tester.pumpAndSettle();
    expect(find.text('Tạo tài khoản'), findsWidgets);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Học Viên');
    await tester.enterText(fields.at(1), 'moi@gmail.com');
    await tester.enterText(fields.at(2), '123456');
    await tester.enterText(fields.at(3), '654321');
    final create = find.widgetWithText(FilledButton, 'Tạo tài khoản');
    await tester.ensureVisible(create);
    await tester.pumpAndSettle();
    await tester.tap(create);
    await tester.pumpAndSettle();
    expect(find.text('Mật khẩu không khớp'), findsOneWidget);

    await tester.enterText(fields.at(3), '123456');
    await tester.ensureVisible(create);
    await tester.pumpAndSettle();
    await tester.tap(create);
    await tester.pumpAndSettle();
    expect(find.byType(AppBottomNav), findsOneWidget);
  });

  testWidgets('Chưa cấu hình Firebase thì báo rõ trên màn hình đăng nhập', (tester) async {
    final env = TestEnv(signedIn: false, authAvailable: false);
    await _openApp(tester, env);

    expect(find.textContaining('chưa được cấu hình Firebase'), findsOneWidget);
    expect(find.byType(AppBottomNav), findsNothing);
  });

  testWidgets('Đăng xuất hiện hộp thoại xác nhận, Hủy thì ở lại', (tester) async {
    final env = TestEnv();
    await _openApp(tester, env);

    await tester.tap(find.text('Cài đặt'));
    await tester.pumpAndSettle();
    await _scrollSettingsTo(tester, find.text('Đăng xuất'));
    await tester.tap(find.text('Đăng xuất'));
    await tester.pumpAndSettle();

    expect(find.text('Bạn có chắc muốn đăng xuất không?'), findsOneWidget);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();

    expect(find.text('Bạn có chắc muốn đăng xuất không?'), findsNothing);
    expect(find.byType(AppBottomNav), findsOneWidget);
  });

  testWidgets('Đăng xuất thì quay về màn hình đăng nhập', (tester) async {
    final env = TestEnv();
    await _openApp(tester, env);

    await tester.tap(find.text('Cài đặt'));
    await tester.pumpAndSettle();
    await _scrollSettingsTo(tester, find.text('Đăng xuất'));
    await tester.tap(find.text('Đăng xuất'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Đăng xuất'));
    await tester.pumpAndSettle();

    expect(find.text('Tiếp tục với Google'), findsOneWidget);
    expect(find.byType(AppBottomNav), findsNothing);
  });

  testWidgets('Đổi ngôn ngữ sang English thì giao diện đổi theo', (tester) async {
    final env = TestEnv();
    await _openApp(tester, env);

    await tester.tap(find.text('Cài đặt'));
    await tester.pumpAndSettle();
    final scheduled = env.reminders.rescheduleCount;
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    // Thông báo đã lên lịch phải được đặt lại theo ngôn ngữ mới.
    expect(env.reminders.rescheduleCount, scheduled + 1);

    expect(find.text('Settings'), findsWidgets);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Learn'), findsOneWidget);
    expect(find.text('Statistics'), findsOneWidget);
    expect(find.text('Trang chủ'), findsNothing);
  });

  testWidgets('Đổi màu chủ đề và chế độ tối', (tester) async {
    final env = TestEnv();
    await _openApp(tester, env);

    await tester.tap(find.text('Cài đặt'));
    await tester.pumpAndSettle();
    await _scrollSettingsTo(tester, find.text('Chế độ tối'));

    final app = find.byType(MaterialApp);
    expect(tester.widget<MaterialApp>(app).theme!.colorScheme.primary,
        AppPalette.purple.color);

    await tester.ensureVisible(find.text('Cam'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cam'));
    await tester.pumpAndSettle();
    expect(tester.widget<MaterialApp>(app).theme!.colorScheme.primary,
        AppPalette.orange.color);

    await tester.tap(find.text('Chế độ tối'));
    await tester.pumpAndSettle();
    expect(tester.widget<MaterialApp>(app).themeMode, ThemeMode.dark);
  });

  test('ThemeProvider lưu và đọc lại chế độ giao diện và màu chủ đề', () async {
    SharedPreferences.setMockInitialValues({});
    final first = ThemeProvider(SettingsRepository());
    await first.setMode(ThemeMode.dark);
    await first.setPalette(AppPalette.green);

    final second = ThemeProvider(SettingsRepository());
    await second.load();
    expect(second.mode, ThemeMode.dark);
    expect(second.palette, AppPalette.green);
  });
}
