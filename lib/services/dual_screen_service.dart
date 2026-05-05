import 'package:flutter/services.dart';

import '../debug_log.dart';

/// Platform channel to Android Jetpack WindowManager dual-screen mode.
///
/// Dual-screen mode shows content on both displays of a foldable at once
/// (e.g. Pixel Fold, Android 14+). Uses [WindowAreaController] and
/// [presentContentOnWindowArea]. See:
/// https://developer.android.com/develop/ui/compose/layouts/adaptive/foldables/support-foldable-display-modes
class DualScreenService {
  DualScreenService._();

  static const MethodChannel _channel = MethodChannel(
    'com.razrdice.razr_dice/dual_screen',
  );

  /// Raw status from the platform: unsupported, unavailable, available, active, unknown.
  static String get statusKey => 'status';

  /// True when a dual-screen presentation session is active.
  static String get isActiveKey => 'isActive';

  /// Fetches current dual-screen capability and session state (Android only).
  ///
  /// On non-Android or when the API is unavailable, returns [DualScreenStatus] with
  /// [DualScreenStatus.status] = unsupported.
  static Future<DualScreenStatus> getStatus() async {
    try {
      final Map<Object?, Object?>? raw = await _channel
          .invokeMethod<Map<Object?, Object?>>('getDualScreenStatus');
      // #region agent log
      debugLog(
        hypothesisId: 'A',
        location: 'dual_screen_service.dart:getStatus',
        message: 'platform raw',
        data: raw != null
            ? {'status': raw[statusKey], 'isActive': raw[isActiveKey]}
            : null,
      );
      // #endregion
      if (raw == null) return DualScreenStatus.unsupported();
      final String status = raw[statusKey] as String? ?? 'unsupported';
      final bool isActive = raw[isActiveKey] == true;
      return DualScreenStatus(status: status, isActive: isActive);
    } on PlatformException catch (e) {
      // #region agent log
      debugLog(
        hypothesisId: 'A',
        location: 'dual_screen_service.dart:getStatus',
        message: 'PlatformException',
        data: {'code': e.code, 'message': e.message},
      );
      // #endregion
      return DualScreenStatus.unsupported();
    } on MissingPluginException {
      // #region agent log
      debugLog(
        hypothesisId: 'A',
        location: 'dual_screen_service.dart:getStatus',
        message: 'MissingPluginException',
        data: null,
      );
      // #endregion
      return DualScreenStatus.unsupported();
    }
  }

  /// Returns the contents of the dual-screen debug log file (Android only).
  /// Empty string on non-Android or when the file is missing.
  static Future<String> getDebugLog() async {
    try {
      final String? log = await _channel.invokeMethod<String>(
        'getDualScreenDebugLog',
      );
      return log ?? '';
    } on PlatformException {
      return '';
    } on MissingPluginException {
      return '';
    }
  }

  /// Toggles dual-screen mode: starts presentation if not active, closes it if active.
  ///
  /// Returns updated status after the toggle. No-op on unsupported/unavailable.
  static Future<DualScreenStatus> toggle() async {
    try {
      final Map<Object?, Object?>? raw = await _channel
          .invokeMethod<Map<Object?, Object?>>('toggleDualScreen');
      // #region agent log
      debugLog(
        hypothesisId: 'B,C,D',
        location: 'dual_screen_service.dart:toggle',
        message: 'toggle platform raw',
        data: raw != null
            ? {'status': raw[statusKey], 'isActive': raw[isActiveKey]}
            : null,
      );
      // #endregion
      if (raw == null) return DualScreenStatus.unsupported();
      final String status = raw[statusKey] as String? ?? 'unsupported';
      final bool isActive = raw[isActiveKey] == true;
      return DualScreenStatus(status: status, isActive: isActive);
    } on PlatformException catch (e) {
      // #region agent log
      debugLog(
        hypothesisId: 'C',
        location: 'dual_screen_service.dart:toggle',
        message: 'PlatformException',
        data: {'code': e.code, 'message': e.message},
      );
      // #endregion
      return DualScreenStatus.unsupported();
    } on MissingPluginException {
      // #region agent log
      debugLog(
        hypothesisId: 'C',
        location: 'dual_screen_service.dart:toggle',
        message: 'MissingPluginException',
        data: null,
      );
      // #endregion
      return DualScreenStatus.unsupported();
    }
  }
}

/// Current dual-screen capability and session state.
class DualScreenStatus {
  const DualScreenStatus({required this.status, required this.isActive});

  factory DualScreenStatus.unsupported() =>
      const DualScreenStatus(status: 'unsupported', isActive: false);

  /// One of: unsupported, unavailable, available, active, unknown.
  final String status;

  /// True when content is being presented on the second display.
  final bool isActive;

  bool get isSupported => status != 'unsupported' && status != 'unknown';

  bool get canEnable => status == 'available' || status == 'active';

  bool get isDualScreenActive => isActive;
}
