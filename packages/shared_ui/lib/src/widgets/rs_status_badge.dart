import 'package:flutter/material.dart';
import '../tokens.dart';

class RsStatusBadge extends StatelessWidget {
  final String status;

  const RsStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final (bg, fg, label) = switch (normalized) {
      'confirmed' || 'verified' || 'completed' || 'processed' || 'resolved' || 'checked_in' || 'sent' =>
        (RsColors.successSoft, RsColors.success, status.toUpperCase()),
      'pending' || 'pending_payment' || 'held' || 'boarding' || 'in_review' || 'open' || 'armed' =>
        (RsColors.warningSoft, const Color(0xFF916114), status.toUpperCase()),
      'cancelled' || 'rejected' || 'suspended' || 'failed' || 'expired' || 'off' =>
        (RsColors.errorSoft, RsColors.error, status.toUpperCase()),
      _ => (RsColors.iceBlueSoft, RsColors.volcanic, status.toUpperCase()),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(RsRadii.pill),
      ),
      child: Text(
        label.replaceAll('_', ' '),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
