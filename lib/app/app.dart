import 'package:material_ui/material_ui.dart';
import 'package:walkloop/app/theme.dart';
import 'package:walkloop/core/l10n/app_strings.dart';
import 'package:walkloop/features/route_planner/presentation/route_planner_screen.dart';

class WalkLoopApp extends StatelessWidget {
  const WalkLoopApp({
    this.locale,
    super.key,
  });

  /// Optional override (useful in widget tests). When null, follows device locale
  /// and defaults to English (`en`) for any unsupported language.
  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WalkLoop',
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: AppStrings.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppStrings.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      localeResolutionCallback: (deviceLocale, supportedLocales) {
        if (deviceLocale != null && deviceLocale.languageCode == 'ru') {
          return const Locale('ru');
        }
        return const Locale('en');
      },
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: const RoutePlannerScreen(),
    );
  }
}
