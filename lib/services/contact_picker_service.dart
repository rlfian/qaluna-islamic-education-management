import 'package:flutter/services.dart';

/// Opens the system contact picker (Android and iOS). Only the chosen number is shared
/// with the app, so no contacts permission is requested.
class ContactPickerService {
  static const _channel = MethodChannel('qaluna/contact_picker');

  /// Returns null when the user cancels.
  static Future<({String name, String phone})?> pickPhone() async {
    final picked = await _channel.invokeMapMethod<String, String?>('pickPhone');
    if (picked == null) return null;
    return (name: picked['name'] ?? '', phone: picked['phone'] ?? '');
  }
}
