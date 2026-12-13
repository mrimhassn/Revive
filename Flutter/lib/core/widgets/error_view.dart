import 'package:flutter/material.dart';
import '../network/api_exception.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

class ErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;
  const ErrorView({super.key, required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(error is ApiException ? (error as ApiException).message : 'Something went wrong.',
                textAlign: TextAlign.center, style: AppText.body(14, c.textSecondary, h: 21 / 14)),
            const SizedBox(height: 12),
            TextButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}