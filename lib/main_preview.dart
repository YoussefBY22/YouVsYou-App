import 'app/app.dart';
import 'core/platform/platform_services.dart';

/// Plugin-free entry point: `flutter run -t lib/main_preview.dart` (data kept in memory).
Future<void> main() => bootstrap(MemoryPlatformServices(isMobile: false));
