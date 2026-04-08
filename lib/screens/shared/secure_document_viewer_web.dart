import 'dart:html' as html;
import 'dart:ui_web' as ui_web;
import 'package:flutter/widgets.dart';

Widget createWebView(String url) {
  final viewId = 'secure-doc-viewer-${DateTime.now().millisecondsSinceEpoch}';

  // ignore: undefined_prefixed_name
  ui_web.platformViewRegistry.registerViewFactory(viewId, (int viewIdInt) {
    final iframe = html.IFrameElement()
      ..src = url
      ..style.border = 'none'
      ..style.width = '100%'
      ..style.height = '100%'
      ..allow = 'fullscreen'
      ..setAttribute('sandbox', 'allow-scripts allow-same-origin');

    // Prevent right-click and context menu
    iframe.onContextMenu.listen((event) {
      event.preventDefault();
    });

    return iframe;
  });

  return HtmlElementView(viewType: viewId);
}
