import 'package:flutter/material.dart';
import '../tokens.dart';
import 'rs_buttons.dart';

class RsEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  final Widget? secondaryAction;

  const RsEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.secondaryAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(RsSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: RsColors.iceBlueSoft,
                  borderRadius: BorderRadius.circular(RsRadii.xl),
                ),
                child: Icon(icon, size: 36, color: RsColors.volcanic),
              ),
              const SizedBox(height: RsSpacing.lg),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: RsColors.ink,
                ),
              ),
              const SizedBox(height: RsSpacing.sm),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: RsColors.inkMuted,
                ),
              ),
              if (action != null) ...[
                const SizedBox(height: RsSpacing.lg),
                action!,
              ],
              if (secondaryAction != null) ...[
                const SizedBox(height: RsSpacing.sm),
                secondaryAction!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class RsErrorState extends StatelessWidget {
  final String title;
  final String message;
  final bool isOffline;
  final VoidCallback? onRetry;
  final Widget? secondaryAction;

  const RsErrorState({
    super.key,
    this.title = 'Something went wrong',
    required this.message,
    this.isOffline = false,
    this.onRetry,
    this.secondaryAction,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(RsSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isOffline ? RsColors.warningSoft : RsColors.errorSoft,
                borderRadius: BorderRadius.circular(RsRadii.lg),
              ),
              child: Icon(
                isOffline ? Icons.wifi_off_rounded : Icons.error_outline,
                size: 28,
                color: isOffline ? RsColors.warning : RsColors.error,
              ),
            ),
            const SizedBox(height: RsSpacing.md),
            Text(
              isOffline ? 'Connection Unavailable' : title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: RsColors.ink,
              ),
            ),
            const SizedBox(height: RsSpacing.xs),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.4,
                color: RsColors.inkMuted,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: RsSpacing.lg),
              RsPrimaryButton(
                label: 'Try Again',
                icon: Icons.refresh,
                onPressed: onRetry,
              ),
            ],
            if (secondaryAction != null) ...[
              const SizedBox(height: RsSpacing.sm),
              secondaryAction!,
            ],
          ],
        ),
      ),
    );
  }
}

class RsErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  final bool isOffline;

  const RsErrorBanner({
    super.key,
    required this.message,
    this.onRetry,
    this.isOffline = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isOffline ? RsColors.warningSoft : RsColors.errorSoft;
    final fg = isOffline ? const Color(0xFF916114) : RsColors.error;
    return Container(
      padding: const EdgeInsets.all(RsSpacing.md),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(RsRadii.md),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(
            isOffline ? Icons.wifi_off_rounded : Icons.error_outline,
            color: fg,
            size: 20,
          ),
          const SizedBox(width: RsSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
        ],
      ),
    );
  }
}

class RsSuccessBanner extends StatelessWidget {
  final String message;

  const RsSuccessBanner({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(RsSpacing.md),
      decoration: BoxDecoration(
        color: RsColors.successSoft,
        borderRadius: BorderRadius.circular(RsRadii.md),
        border: Border.all(color: RsColors.success.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline,
              color: RsColors.success, size: 20),
          const SizedBox(width: RsSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                color: RsColors.volcanic,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
