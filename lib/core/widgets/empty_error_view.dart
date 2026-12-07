import 'package:flutter/material.dart';
import 'package:mobile_pos/core/theme/app_theme.dart';

class EmptyErrorView extends StatelessWidget {
  const EmptyErrorView({
    super.key,
    required this.message,
    this.title,
    this.isError = false,
    this.onRetry,
  });

  final String? title;
  final String message;
  final bool isError;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final atlas = AtlasColors.of(context);
    final accent = isError ? atlas.danger : atlas.textMuted;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: atlas.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isError ? atlas.danger.withValues(alpha: 0.35) : atlas.border,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.inbox_outlined,
            size: 32,
            color: accent,
          ),
          if (title != null) ...[
            const SizedBox(height: 10),
            Text(
              title!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: atlas.textPrimary,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: atlas.textSecondary),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Coba Lagi'),
            ),
          ],
        ],
      ),
    );
  }
}
