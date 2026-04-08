// Stub for non-web platforms
class PlatformViewRegistry {
  void registerViewFactory(String viewId, dynamic Function(int) factory) {
    throw UnsupportedError('Platform views are not supported on this platform');
  }
}

final platformViewRegistry = PlatformViewRegistry();
