import 'package:flutter/material.dart';

/// A minimum height rather than a fixed height lets scaled labels grow safely.
ButtonStyle plannerButtonStyle(BuildContext context) =>
    FilledButton.styleFrom(
      minimumSize: const Size(48, 52),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      elevation: 2,
      animationDuration: const Duration(milliseconds: 180),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    ).copyWith(
      elevation: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? 0
            : states.contains(WidgetState.pressed)
            ? 1
            : 2,
      ),
    );
