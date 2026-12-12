import 'package:flutter/material.dart';
import '../tokens.dart';

class RsDemoBanner extends StatelessWidget {
  final VoidCallback? onExitDemo;
  final String label;

  const RsDemoBanner({
    super.key,
    this.onExitDemo,
    this.label = 'DEMO MODE • Simulated Local Data (Not Live)',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: const BoxDecoration(
        color: RsColors.volcanic,
        border: Border(
          bottom: BorderSide(color: RsColors.signalOrange, width: 2),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.science_outlined,
              size: 16, color: RsColors.signalOrange),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
          ),
          if (onExitDemo != null)
            TextButton(
              onPressed: onExitDemo,
              style: TextButton.styleFrom(
                foregroundColor: RsColors.iceBlue,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                minimumSize: const Size(0, 28),
              ),
              child: const Text('Use Live API', style: TextStyle(fontSize: 12)),
            ),
        ],
      ),
    );
  }
}
