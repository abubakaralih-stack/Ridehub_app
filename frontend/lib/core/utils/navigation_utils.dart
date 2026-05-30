import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class NavigationUtils {
  static void navigateTo(BuildContext context, String routeName) {
    GoRouter.of(context).push(routeName);
  }

  static void navigateToReplacement(BuildContext context, String routeName) {
    GoRouter.of(context).go(routeName);
  }

  static void navigateToAndRemoveUntil(BuildContext context, String routeName) {
    // For now, we'll do the same as replacement.
    GoRouter.of(context).go(routeName);
  }
}
