import 'package:flutter/foundation.dart';
import '../../core/utils/haptics_util.dart';

/// Application-wide user preferences for tactile feedback, shake agitation, and export target.
class AppSettingsService extends ChangeNotifier {
  bool _hapticFeedbackEnabled = true;
  bool _shakeToAgitateEnabled = true;
  String _exportAlbum = 'Cheesera';

  bool get hapticFeedbackEnabled => _hapticFeedbackEnabled;
  bool get shakeToAgitateEnabled => _shakeToAgitateEnabled;
  String get exportAlbum => _exportAlbum;

  void setHapticFeedback(bool value) {
    _hapticFeedbackEnabled = value;
    HapticsUtil.enabled = value;
    if (value) {
      HapticsUtil.lightSnap();
    }
    notifyListeners();
  }

  void setShakeToAgitate(bool value) {
    _shakeToAgitateEnabled = value;
    HapticsUtil.selectionTick();
    notifyListeners();
  }

  void setExportAlbum(String album) {
    _exportAlbum = album;
    notifyListeners();
  }
}
