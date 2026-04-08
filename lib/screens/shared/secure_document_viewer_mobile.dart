import 'package:flutter/widgets.dart';

Widget createWebView(String url) {
  // This should never be called on mobile as WebView is handled differently
  return const SizedBox.shrink();
}
