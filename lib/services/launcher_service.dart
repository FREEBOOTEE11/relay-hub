import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class LauncherService {
  static const _shareChannel = MethodChannel('com.relayhub/share');

  static Future<void> copyText(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
  }

  static Future<String> readClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    return data?.text ?? '';
  }

  static Future<bool> openExternalUrl(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return false;
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static Future<void> shareText(String text, {String? subject}) async {
    await SharePlus.instance.share(
      ShareParams(text: text, subject: subject),
    );
  }

  /// Checks if the app was launched via Android Share Sheet (ACTION_SEND).
  static Future<String?> getInitialSharedText() async {
    try {
      return await _shareChannel.invokeMethod<String>('getInitialSharedText');
    } catch (_) {
      return null;
    }
  }

  /// Listens for new Android Share Sheet intents while the app is open.
  static void listenForSharedText(void Function(String text) onText) {
    _shareChannel.setMethodCallHandler((call) async {
      if (call.method == 'onSharedText' && call.arguments is String) {
        final text = (call.arguments as String).trim();
        if (text.isNotEmpty) {
          onText(text);
        }
      }
    });
  }
}
