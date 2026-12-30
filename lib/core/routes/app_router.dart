import 'package:flutter/material.dart';

import '../../presentation/screens/auth/login_screen.dart';
import '../../presentation/screens/auth/signup_screen.dart';
import '../../presentation/screens/onboarding/onboarding_screen.dart';
import '../../presentation/screens/decks/deck_detail_screen.dart';
import '../../presentation/screens/decks/deck_form_screen.dart';
import '../../presentation/screens/main/main_shell.dart';
import '../../presentation/screens/quiz/quiz_screen.dart';
import '../../presentation/screens/quiz/quiz_session_screen.dart';
import '../../presentation/screens/review/review_screen.dart';
import '../../presentation/screens/settings/data_sources_screen.dart';
import '../../presentation/screens/settings/profile_screen.dart';
import '../../presentation/screens/splash/splash_screen.dart';
import '../../presentation/screens/study/flashcard_screen.dart';
import '../../presentation/screens/words/word_form_screen.dart';
import '../constants/app_constants.dart';
import 'app_routes.dart';
import 'route_args.dart';

class AppRouter {
  AppRouter._();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.main:
        return _fade(const MainShell(), settings);
      case AppRoutes.login:
        return _fade(const LoginScreen(), settings);
      case AppRoutes.signup:
        return _page(const SignUpScreen(), settings);
      case AppRoutes.onboarding:
        return _fade(const OnboardingScreen(), settings);
      case AppRoutes.deckDetail:
        final args = settings.arguments as DeckDetailArgs;
        return _page(
          DeckDetailScreen(deck: args.deck, initialQuery: args.initialQuery),
          settings,
        );
      case AppRoutes.deckForm:
        final args = settings.arguments as DeckFormArgs?;
        return _page(DeckFormScreen(deck: args?.deck), settings);
      case AppRoutes.wordForm:
        final args = settings.arguments as WordFormArgs;
        return _page(
          WordFormScreen(deck: args.deck, word: args.word),
          settings,
        );
      case AppRoutes.flashcard:
        final args = settings.arguments as FlashcardArgs;
        return _page(
          FlashcardScreen(title: args.title, deck: args.deck, mode: args.mode),
          settings,
        );
      case AppRoutes.quiz:
        return _page(const QuizScreen(), settings);
      case AppRoutes.review:
        return _page(const ReviewScreen(), settings);
      case AppRoutes.quizSession:
        return _page(const QuizSessionScreen(), settings);
      case AppRoutes.profile:
        return _page(const ProfileScreen(), settings);
      case AppRoutes.dataSources:
        return _page(const DataSourcesScreen(), settings);
      case AppRoutes.splash:
      default:
        return _page(const SplashScreen(), settings);
    }
  }

  static MaterialPageRoute<T> _page<T>(Widget page, RouteSettings settings) {
    return MaterialPageRoute<T>(settings: settings, builder: (_) => page);
  }

  static PageRouteBuilder<T> _fade<T>(Widget page, RouteSettings settings) {
    return PageRouteBuilder<T>(
      settings: settings,
      transitionDuration: AppConstants.pageTransition,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          FadeTransition(opacity: animation, child: child),
    );
  }
}
