import 'package:material_ui/material_ui.dart';

/// Placeholder entry screen — will host the interactive map, route planner
/// controls, and transition into active walk mode (Phase 1–3).
class RoutePlannerScreen extends StatelessWidget {
  const RoutePlannerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('WalkLoop'),
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'WalkLoop scaffold is ready.\nNext step: Phase 1 — OpenStreetMap & GPS location.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
