// lib/core/constants/app_colors.dart

import 'package:flutter/material.dart';

/// Centralized color palette for TravelMate.
/// Primary brand color: #0759C8 (royal blue)
abstract final class AppColors {
  // ── Brand ──────────────────────────────────────────────────────────────────
  static const Color primary = Color(0xFF0759C8);
  static const Color primaryLight = Color(0xFF3D82E8);
  static const Color primaryDark = Color(0xFF044099);
  static const Color primaryContainer = Color(0xFFD6E4FF);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onPrimaryContainer = Color(0xFF001A41);

  // ── Secondary ──────────────────────────────────────────────────────────────
  static const Color secondary = Color(0xFF0098A6);
  static const Color secondaryContainer = Color(0xFFB2EBF2);
  static const Color onSecondary = Color(0xFFFFFFFF);

  // ── Accent ─────────────────────────────────────────────────────────────────
  static const Color accent = Color(0xFFFF6F00);
  static const Color accentLight = Color(0xFFFFAB40);

  // ── Neutral / Surface ──────────────────────────────────────────────────────
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF4F6FB);
  static const Color background = Color(0xFFF7F9FD);
  static const Color onBackground = Color(0xFF1A1C1E);

  // ── Text ───────────────────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF1A1C1E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);
  static const Color textOnDark = Color(0xFFFFFFFF);

  // ── Semantic ───────────────────────────────────────────────────────────────
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // ── Gradient ───────────────────────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, primaryLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0x00000000), Color(0xCC000000)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // ── Misc ───────────────────────────────────────────────────────────────────
  static const Color divider = Color(0xFFE5E7EB);
  static const Color shadow = Color(0x1A0759C8);
  static const Color shimmerBase = Color(0xFFE5E7EB);
  static const Color shimmerHighlight = Color(0xFFF9FAFB);
}
