import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens a web page outside the app. Completes with false when nothing on
/// the device could open it.
typedef UrlOpener = Future<bool> Function(Uri url);

/// The default [UrlOpener]: hands [url] to the system browser.
Future<bool> openExternalUrl(Uri url) async {
  try {
    return await launchUrl(url, mode: LaunchMode.externalApplication);
  } on PlatformException {
    return false;
  }
}
