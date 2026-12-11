import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:selfie_alarm/core/theme/app_colors.dart';
import 'package:selfie_alarm/core/theme/app_spacing.dart';
import 'package:selfie_alarm/core/theme/app_theme.dart';
import 'package:selfie_alarm/core/widgets/app_button.dart';
import 'package:selfie_alarm/core/widgets/app_day_chip.dart';
import 'package:selfie_alarm/core/widgets/app_switch.dart';
import 'package:selfie_alarm/core/widgets/design_system_gallery_screen.dart';

void main() {
  group('AppTheme & Design System', () {
    test('dark theme uses exact design palette tokens', () {
      final theme = AppTheme.dark();
      expect(theme.brightness, Brightness.dark);
      expect(theme.scaffoldBackgroundColor, AppColors.background);
      expect(theme.colorScheme.primary, AppColors.accent);
      expect(theme.colorScheme.onPrimary, AppColors.onAccent);
      expect(theme.colorScheme.surface, AppColors.surface);
      expect(theme.colorScheme.error, AppColors.error);
    });

    testWidgets('AppButton meets 56dp CTA height and triggers callback',
        (tester) async {
      var pressed = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Center(
              child: AppButton(
                label: 'Take selfie',
                onPressed: () => pressed = true,
              ),
            ),
          ),
        ),
      );

      final size = tester.getSize(find.byType(AppButton));
      expect(size.height, greaterThanOrEqualTo(AppSpacing.primaryCtaHeight));

      await tester.tap(find.text('Take selfie'));
      expect(pressed, isTrue);
    });

    testWidgets('AppDayChip meets 48dp touch target and toggles',
        (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Center(
              child: AppDayChip(
                label: 'M',
                selected: true,
                onTap: () => tapped = true,
              ),
            ),
          ),
        ),
      );

      final size = tester.getSize(find.byType(AppDayChip));
      expect(size.width, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
      expect(size.height, greaterThanOrEqualTo(AppSpacing.minTouchTarget));

      await tester.tap(find.byType(AppDayChip));
      expect(tapped, isTrue);
    });

    testWidgets('AppSwitch toggles value on tap', (tester) async {
      var value = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => AppSwitch(
                value: value,
                onChanged: (v) => setState(() => value = v),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(value, isTrue);
    });

    testWidgets('DesignSystemGalleryScreen renders key tokens and controls',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: const DesignSystemGalleryScreen(),
        ),
      );

      expect(find.text('Design System'), findsOneWidget);
      expect(find.text('06:30'), findsOneWidget);
      expect(find.text('Take selfie'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Hold for Emergency Off'),
        200,
        scrollable: find.byType(Scrollable),
      );
      expect(find.text('Hold for Emergency Off'), findsOneWidget);
    });
  });
}
