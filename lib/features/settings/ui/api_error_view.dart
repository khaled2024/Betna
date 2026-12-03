import 'package:flutter/cupertino.dart';

import '../../../core/api/api_keys.dart';
import '../../../core/ui/motion.dart';
import '../logic/app_copy.dart';

/// Friendly error with a retry button.
class ApiErrorView extends StatelessWidget {
  const ApiErrorView({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final missingKey = error is ApiException && (error as ApiException).missingKey;
    final copy = currentAppCopy();
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 40, 32, 32),
      child: Column(
        children: [
          EmojiIcon(missingKey ? '🔑' : '😕', size: 56),
          const SizedBox(height: 12),
          Text(
            error is ApiException ? error.toString() : copy.problemRetry,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.5),
          ),
          const SizedBox(height: 16),
          CupertinoButton(onPressed: onRetry, child: Text(copy.tryAgain)),
        ],
      ),
    );
  }
}
