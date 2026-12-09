import 'package:flutter/material.dart';

/// The app palette: three shades plus gain/loss semantics.
///
/// 1. Midnight navy: backgrounds and surfaces.
/// 2. Teal: primary accent (actions, focus, highlights).
/// 3. Indigo: secondary accent (gradients, icons).
/// Gain/loss use emerald/rose so up/down is never confused with the accent.
abstract final class AppColors {
  // Midnight navy.
  static const Color background = Color(0xFF0B1020);
  static const Color surface = Color(0xFF111A2E);
  static const Color surfaceHigh = Color(0xFF172238);
  static const Color surfaceHighest = Color(0xFF1F2B45);
  static const Color outline = Color(0xFF26324D);

  // Teal.
  static const Color teal = Color(0xFF2DD4BF);
  static const Color tealDeep = Color(0xFF0D9488);

  // Indigo.
  static const Color indigo = Color(0xFF818CF8);
  static const Color indigoDeep = Color(0xFF4338CA);

  // Text.
  static const Color text = Color(0xFFE7EBF3);
  static const Color textMuted = Color(0xFF8A96B0);

  // Semantics.
  static const Color gain = Color(0xFF34D399);
  static const Color loss = Color(0xFFFB7185);

  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [tealDeep, indigoDeep],
  );
}

/// Gain/loss colours, available via `Theme.of(context).extension`.
@immutable
class MarketColors extends ThemeExtension<MarketColors> {
  const MarketColors({
    required this.gain,
    required this.loss,
    required this.neutral,
  });

  final Color gain;
  final Color loss;
  final Color neutral;

  static const MarketColors dark = MarketColors(
    gain: AppColors.gain,
    loss: AppColors.loss,
    neutral: AppColors.textMuted,
  );

  static MarketColors of(BuildContext context) =>
      Theme.of(context).extension<MarketColors>() ?? dark;

  /// Colour for a signed amount: gain if > 0, loss if < 0, else neutral.
  Color forChange(num change) => change > 0
      ? gain
      : change < 0
      ? loss
      : neutral;

  /// Translucent row-flash colour for an up or down tick.
  Color flash({required bool up}) => (up ? gain : loss).withValues(alpha: 0.24);

  @override
  MarketColors copyWith({Color? gain, Color? loss, Color? neutral}) =>
      MarketColors(
        gain: gain ?? this.gain,
        loss: loss ?? this.loss,
        neutral: neutral ?? this.neutral,
      );

  @override
  MarketColors lerp(MarketColors? other, double t) {
    if (other == null) return this;
    return MarketColors(
      gain: Color.lerp(gain, other.gain, t)!,
      loss: Color.lerp(loss, other.loss, t)!,
      neutral: Color.lerp(neutral, other.neutral, t)!,
    );
  }
}
