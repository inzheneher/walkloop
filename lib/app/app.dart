import 'package:material_ui/material_ui.dart';
import 'package:walkloop/app/theme.dart';
import 'package:walkloop/features/route_planner/presentation/route_planner_screen.dart';

class WalkLoopApp extends StatelessWidget {
  const WalkLoopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WalkLoop',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: const RoutePlannerScreen(),
    );
  }
}
