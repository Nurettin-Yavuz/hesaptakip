import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Temaya göre Android ana ekran uygulama logosunu dinamik olarak değiştirir.
/// iOS, Web veya test ortamlarında güvenli şekilde sessiz geçer.
abstract final class AppIconService {
  static const MethodChannel _channel = MethodChannel('hesaptakip/app_icon');

  static Future<void> syncThemeIcon(bool isDark) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<bool>('setThemeIcon', {'isDark': isDark});
    } on MissingPluginException {
      // Test veya desteklenmeyen platformlarda sessiz geç.
    } catch (_) {
      // Başlatıcı ikonu güncellenemezse uygulama akışını bozma.
    }
  }
}
