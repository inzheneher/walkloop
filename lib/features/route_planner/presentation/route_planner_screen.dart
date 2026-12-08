import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:walkloop/core/models/walk_request.dart';
import 'package:walkloop/features/map/presentation/walk_map_view.dart';
import 'package:walkloop/features/route_planner/providers/route_planner_provider.dart';

class RoutePlannerScreen extends ConsumerStatefulWidget {
  const RoutePlannerScreen({super.key});

  @override
  ConsumerState<RoutePlannerScreen> createState() => _RoutePlannerScreenState();
}

class _RoutePlannerScreenState extends ConsumerState<RoutePlannerScreen> {
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_locateAndCenter);
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _locateAndCenter({bool snapStartPoint = true}) async {
    final point = await ref
        .read(routePlannerProvider.notifier)
        .loadCurrentLocation(snapStartPoint: snapStartPoint);
    if (!mounted || point == null) {
      return;
    }
    _mapController.move(point, 15.0);
  }

  String _formatCoord(LatLng point) {
    return '${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(routePlannerProvider);
    final notifier = ref.read(routePlannerProvider.notifier);
    final theme = Theme.of(context);

    final tapHint = state.mode == WalkMode.loop
        ? 'Нажмите на карту, чтобы переставить старт A'
        : state.tapTarget == MapTapTarget.end
            ? 'Нажмите на карту, чтобы выбрать финиш B'
            : 'Нажмите на карту, чтобы переставить старт A';

    return Scaffold(
      body: Stack(
        children: <Widget>[
          WalkMapView(
            mapController: _mapController,
            initialCenter: state.startPoint,
            startPoint: state.startPoint,
            endPoint: state.endPoint,
            currentLocation: state.currentLocation,
            mode: state.mode,
            routes: state.routes,
            selectedRouteId: state.selectedRouteId,
            onTap: notifier.onMapTap,
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Material(
                    elevation: 3,
                    borderRadius: BorderRadius.circular(16),
                    color: theme.colorScheme.surface.withValues(alpha: 0.95),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          SegmentedButton<WalkMode>(
                            segments: const <ButtonSegment<WalkMode>>[
                              ButtonSegment<WalkMode>(
                                value: WalkMode.loop,
                                label: Text('Петля A → A'),
                                icon: Icon(Icons.loop),
                              ),
                              ButtonSegment<WalkMode>(
                                value: WalkMode.pointToPoint,
                                label: Text('Из A в B'),
                                icon: Icon(Icons.route),
                              ),
                            ],
                            selected: <WalkMode>{state.mode},
                            onSelectionChanged: (selection) {
                              notifier.setMode(selection.first);
                            },
                          ),
                          const SizedBox(height: 8),
                          if (state.mode == WalkMode.pointToPoint)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                ChoiceChip(
                                  label: const Text('Ставить старт A'),
                                  selected:
                                      state.tapTarget == MapTapTarget.start,
                                  onSelected: (_) =>
                                      notifier.setTapTarget(MapTapTarget.start),
                                ),
                                const SizedBox(width: 8),
                                ChoiceChip(
                                  label: const Text('Ставить финиш B'),
                                  selected: state.tapTarget == MapTapTarget.end,
                                  onSelected: (_) =>
                                      notifier.setTapTarget(MapTapTarget.end),
                                ),
                              ],
                            )
                          else
                            Text(
                              tapHint,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (state.locationError != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Material(
                      elevation: 2,
                      borderRadius: BorderRadius.circular(12),
                      color: theme.colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              Icons.location_off,
                              size: 18,
                              color: theme.colorScheme.onErrorContainer,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                state.locationError!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onErrorContainer,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: state.isLocating
                                  ? null
                                  : () => _locateAndCenter(),
                              child: const Text('Повторить'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Positioned(
            right: 16,
            bottom: 112,
            child: FloatingActionButton(
              heroTag: 'recenter_gps_fab',
              tooltip: 'Центрировать на мне',
              onPressed: state.isLocating
                  ? null
                  : () => _locateAndCenter(snapStartPoint: false),
              child: state.isLocating
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Icon(Icons.my_location),
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: SafeArea(
              top: false,
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(16),
                color: theme.colorScheme.surface.withValues(alpha: 0.96),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Старт A: ${_formatCoord(state.startPoint)}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (state.mode == WalkMode.pointToPoint)
                              Text(
                                state.endPoint != null
                                    ? 'Финиш B: ${_formatCoord(state.endPoint!)}'
                                    : 'Финиш B: не выбран (нажмите на карту)',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (state.currentLocation != null &&
                          state.startPoint != state.currentLocation)
                        TextButton.icon(
                          onPressed: () {
                            notifier.resetStartToCurrentLocation();
                            _mapController.move(state.currentLocation!, 15.0);
                          },
                          icon: const Icon(Icons.gps_fixed, size: 18),
                          label: const Text('A = GPS'),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
