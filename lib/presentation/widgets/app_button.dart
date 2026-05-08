import 'package:flutter/material.dart';
import 'app_loader.dart';

/// Primary and secondary buttons. Reusable across screens.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.loading = false,
    this.primary = true,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool primary;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final child = loading ? const AppLoadingSpinner(size: 20) : Text(label);

    if (primary) {
      return SizedBox(
        width: expand ? double.infinity : null,
        child: ElevatedButton(
          onPressed: loading ? null : onPressed,
          child: child,
        ),
      );
    }
    return SizedBox(
      width: expand ? double.infinity : null,
      child: OutlinedButton(
        onPressed: loading ? null : onPressed,
        child: child,
      ),
    );
  }
}
