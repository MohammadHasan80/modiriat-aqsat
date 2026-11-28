import 'package:flutter/material.dart';

void showGlassSnackBar(
  BuildContext context,
  String message, {
  bool error = false,
  bool long = false,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Row(
        children: [
          Icon(
            error ? Icons.error_outline_outlined : Icons.check_circle_outline,
            size: 20,
            color: error ? const Color(0xFFF97316) : const Color(0xFFEAB308),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(message)),
        ],
      ),
      duration: long ? const Duration(seconds: 5) : const Duration(seconds: 3),
    ),
  );
}
