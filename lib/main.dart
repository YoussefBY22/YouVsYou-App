import 'app/app.dart';
import 'features/settings/emailjs.dart';
import 'platform_impl/real_services.dart';
import 'state/platform_bridge.dart';

/// Production entry point (Android, Windows).
Future<void> main() async {
  final platform = RealPlatformServices();
  PlatformBridge.emailSender = (app, subject, message) => EmailJs.send(app, subject: subject, message: message);
  await bootstrap(platform, attach: (state) => PlatformBridge(platform).attach(state));
}
