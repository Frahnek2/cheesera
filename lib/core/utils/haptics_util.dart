import 'package:flutter/services.dart';

/// Provides tactile micro-haptic feedback matching analog dials and camera clicks.
/// All calls are silently no-op when disabled in settings or when platform channels
/// are unavailable (e.g. unit tests).
class HapticsUtil {
  HapticsUtil._();

  static bool enabled = true;

  /// Subtle click for slider ticks, stepping, and dial rotation.
  static void selectionTick() {
    if (!enabled) return;
    try {
      HapticFeedback.selectionClick();
    } catch (_) {}
  }

  /// Light mechanical snap when switching presets or locking into neutral.
  static void lightSnap() {
    if (!enabled) return;
    try {
      HapticFeedback.lightImpact();
    } catch (_) {}
  }

  /// Medium mechanical shutter / shutter press feel.
  static void shutterClick() {
    if (!enabled) return;
    try {
      HapticFeedback.mediumImpact();
    } catch (_) {}
  }

  /// Heavy impact when successfully exporting or completing a major action.
  static void heavyAffirmation() {
    if (!enabled) return;
    try {
      HapticFeedback.heavyImpact();
    } catch (_) {}
  }
}
