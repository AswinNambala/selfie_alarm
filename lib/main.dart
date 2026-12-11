import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'core/widgets/design_system_gallery_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: SelfieAlarmApp()));
}

class SelfieAlarmApp extends StatelessWidget {
  const SelfieAlarmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Selfie Alarm',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: const DesignSystemGalleryScreen(),
    );
  }
}
