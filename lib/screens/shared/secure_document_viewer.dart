import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'secure_document_viewer_web.dart'
    if (dart.library.io) 'secure_document_viewer_mobile.dart';

class SecureDocumentViewer extends StatefulWidget {
  final String documentUrl;
  final String documentTitle;

  const SecureDocumentViewer({
    super.key,
    required this.documentUrl,
    required this.documentTitle,
  });

  @override
  State<SecureDocumentViewer> createState() => _SecureDocumentViewerState();
}

class _SecureDocumentViewerState extends State<SecureDocumentViewer> {
  WebViewController? _controller;
  bool _isLoading = true;
  String? _errorMessage;
  Widget? _webViewWidget;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _initializeWebIframe();
    } else {
      _initializeWebView();
    }
  }

  void _initializeWebIframe() {
    final viewerUrl =
        'https://docs.google.com/viewer?url=${Uri.encodeComponent(widget.documentUrl)}&embedded=true';

    _webViewWidget = createWebView(viewerUrl);

    setState(() {
      _isLoading = false;
    });
  }

  void _initializeWebView() {
    // For mobile platforms, use WebView
    final viewerUrl =
        'https://docs.google.com/viewer?url=${Uri.encodeComponent(widget.documentUrl)}&embedded=true';

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            setState(() {
              _isLoading = true;
              _errorMessage = null;
            });
          },
          onPageFinished: (String url) {
            setState(() {
              _isLoading = false;
            });
          },
          onWebResourceError: (WebResourceError error) {
            setState(() {
              _isLoading = false;
              _errorMessage = 'Failed to load document: ${error.description}';
            });
          },
          onNavigationRequest: (NavigationRequest request) {
            // Block navigation to prevent accessing the original URL
            if (!request.url.contains('docs.google.com/viewer')) {
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(viewerUrl));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.documentTitle, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Secure Document'),
                  content: const Text(
                    'This document is protected and can only be viewed within the app. '
                    'Downloading, printing, or sharing is not allowed.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          if (_errorMessage != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 64,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () {
                        setState(() {
                          _errorMessage = null;
                          if (kIsWeb) {
                            _initializeWebIframe();
                          } else {
                            _initializeWebView();
                          }
                        });
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          else if (kIsWeb && _webViewWidget != null)
            _webViewWidget!
          else if (!kIsWeb && _controller != null)
            WebViewWidget(controller: _controller!),
          if (_isLoading && _errorMessage == null)
            Container(
              color: Colors.white,
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Loading document...'),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
