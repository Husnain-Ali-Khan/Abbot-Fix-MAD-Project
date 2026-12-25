import 'package:flutter/material.dart';

/// Shared loading UI: a clear spinner + label so a slow step reads
/// as "loading", never as a hang.
///
/// [AppLoadingIndicator] is the reusable spinner.
/// [LoadingOverlay] covers a screen while a task runs.
/// [pushWithLoading] shows a brief loading dialog while moving to
/// the next screen, so a slow navigation still feels responsive.
class AppLoadingIndicator extends StatelessWidget {
  const AppLoadingIndicator({super.key, this.label, this.color});

  final String? label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 44,
          width: 44,
          child: CircularProgressIndicator(
            strokeWidth: 4,
            color: color ?? Theme.of(context).colorScheme.primary,
          ),
        ),
        if (label != null) ...[
          const SizedBox(height: 14),
          Text(
            label!,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color ?? Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ],
    );
  }
}

class LoadingOverlay extends StatelessWidget {
  const LoadingOverlay({super.key, this.label = 'Loading...'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black54,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: AppLoadingIndicator(label: label),
        ),
      ),
    );
  }
}

/// Push [page] after briefly showing a loading dialog. The dialog
/// stays up for at least [minDelay] so the user sees "Loading..."
/// instead of a frozen screen, then the new screen opens.
Future<T?> pushWithLoading<T>(
  BuildContext context,
  Widget page, {
  String label = 'Loading...',
  Duration minDelay = const Duration(milliseconds: 350),
}) async {
  // ignore: use_build_context_synchronously
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black45,
    builder: (_) => PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(20),
            ),
            child: AppLoadingIndicator(label: label),
          ),
        ),
      ),
    ),
  );
  await Future<void>.delayed(minDelay);
  if (!context.mounted) return null;
  // ignore: use_build_context_synchronously
  Navigator.of(context, rootNavigator: true).pop();
  if (!context.mounted) return null;
  return Navigator.of(context).push<T>(
    MaterialPageRoute(builder: (_) => page),
  );
}
