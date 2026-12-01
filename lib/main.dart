import 'app/app.dart';
import 'platform_impl/platform_bridge.dart';
import 'platform_impl/real_services.dart';

/// Production entry point (Android, iOS, Windows, macOS, Linux).
Future<void> main() async {
  final platform = RealPlatformServices();
  await bootstrap(platform, attach: (state) => PlatformBridge(platform).attach(state));
}
