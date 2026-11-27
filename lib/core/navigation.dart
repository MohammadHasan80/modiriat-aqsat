import 'package:flutter/material.dart';

import '../ui/screens/loan_details_screen.dart';

/// Central navigator key so native notification taps (even when the app is
/// reopened from the background / cold start) can push the loan details page.
class AppNavigator {
  AppNavigator._();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static void openLoan(int loanId) {
    navigatorKey.currentState?.pushNamed(AppRoutes.loan, arguments: loanId);
  }
}

class AppRoutes {
  AppRoutes._();
  static const String loan = '/loan';
}

Route<T> glassRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 340),
    reverseTransitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (_, __, ___) => page,
    transitionsBuilder: (_, animation, __, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.fastEaseInToSlowEaseOut,
      );
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.06),
          end: Offset.zero,
        ).animate(curved),
        child: FadeTransition(
          opacity: curved,
          child: child,
        ),
      );
    },
  );
}

void openLoanDetails(BuildContext context, int loanId) {
  Navigator.of(context).push(glassRoute(LoanDetailsScreen(loanId: loanId)));
}
