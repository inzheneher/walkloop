import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:walkloop/core/config/app_settings_provider.dart';
import 'package:walkloop/core/l10n/app_strings.dart';
import 'package:walkloop/core/models/walk_request.dart';
import 'package:walkloop/core/models/walk_route.dart';
import 'package:walkloop/features/map/presentation/walk_map_view.dart';
import 'package:walkloop/features/route_planner/providers/route_planner_provider.dart';
import 'package:walkloop/features/settings/presentation/settings_screen.dart';
import 'package:walkloop/features/walk_session/presentation/walk_session_screen.dart';
import 'package:walkloop/features/walk_session/providers/walk_session_provider.dart';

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

  Future<void> _onGenerateRoutes() async {
    final routes =
        await ref.read(routePlannerProvider.notifier).generateRoutes();
    if (!mounted || routes.isEmpty) {
      return;
    }
    _fitRoutes(routes);
  }

  void _fitRoutes(List<WalkRoute> routes) {
    final allPoints = <LatLng>[
      for (final route in routes) ...route.points,
    ];
    if (allPoints.length < 2) {
      return;
    }

    final bounds = LatLngBounds.fromPoints(allPoints);
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.fromLTRB(40, 140, 40, 320),
      ),
    );
  }

  void _fitSingleRoute(WalkRoute route) {
    if (route.points.length < 2) {
      return;
    }
    final bounds = LatLngBounds.fromPoints(route.points);
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.fromLTRB(44, 140, 44, 320),
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const SettingsScreen(),
      ),
    );
  }

  void _onStartWalk() {
    final state = ref.read(routePlannerProvider);
    final selected = state.selectedRoute;
    if (selected == null) {
      return;
    }

    ref.read(walkSessionProvider.notifier).startWalk(
          route: selected,
          mode: state.mode,
          startPoint: state.startPoint,
          endPoint: state.endPoint,
          initialPosition: state.currentLocation ?? state.startPoint,
        );

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const WalkSessionScreen(),
      ),
    );
  }

  String _localizeLocationError(String code, AppStrings strings) {
    return switch (code) {
      'location_permission_denied' => strings.locationPermissionDenied,
      'location_unavailable' => strings.locationUnavailable,
      _ => code,
    };
  }

  String _localizeRouteError(String code, AppStrings strings) {
    return switch (code) {
      'select_end_point_first' => strings.selectEndPointError,
      'route_generation_failed' => strings.routeGenerationFailed,
      _ => code,
    };
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(routePlannerProvider);
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(routePlannerProvider.notifier);
    final theme = Theme.of(context);
    final strings = AppStrings.of(context);

    final tapHint = state.mode == WalkMode.loop
        ? strings.tapHintStart
        : state.tapTarget == MapTapTarget.end
            ? strings.tapHintEnd
            : strings.tapHintStart;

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
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: SegmentedButton<WalkMode>(
                                  segments: <ButtonSegment<WalkMode>>[
                                    ButtonSegment<WalkMode>(
                                      value: WalkMode.loop,
                                      label: Text(strings.modeLoop),
                                      icon: const Icon(Icons.loop),
                                    ),
                                    ButtonSegment<WalkMode>(
                                      value: WalkMode.pointToPoint,
                                      label: Text(strings.modePointToPoint),
                                      icon: const Icon(Icons.route),
                                    ),
                                  ],
                                  selected: <WalkMode>{state.mode},
                                  onSelectionChanged: (selection) {
                                    notifier.setMode(selection.first);
                                  },
                                ),
                              ),
                              const SizedBox(width: 4),
                              IconButton(
                                tooltip: strings.settingsTooltip,
                                onPressed: _openSettings,
                                icon: Icon(
                                  Icons.settings,
                                  color: settings.hasOrsApiKey
                                      ? null
                                      : theme.colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (state.mode == WalkMode.pointToPoint)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                ChoiceChip(
                                  label: Text(strings.tapStartChip),
                                  selected:
                                      state.tapTarget == MapTapTarget.start,
                                  onSelected: (_) =>
                                      notifier.setTapTarget(MapTapTarget.start),
                                ),
                                const SizedBox(width: 8),
                                ChoiceChip(
                                  label: Text(strings.tapEndChip),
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
                                _localizeLocationError(
                                  state.locationError!,
                                  strings,
                                ),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onErrorContainer,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: state.isLocating
                                  ? null
                                  : () => _locateAndCenter(),
                              child: Text(strings.retry),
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
            left: 12,
            right: 12,
            bottom: 12,
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      if (state.currentLocation != null &&
                          state.startPoint != state.currentLocation)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FloatingActionButton.extended(
                            heroTag: 'snap_start_gps_fab',
                            onPressed: () {
                              notifier.resetStartToCurrentLocation();
                              _mapController.move(
                                state.currentLocation!,
                                15.0,
                              );
                            },
                            icon: const Icon(Icons.gps_fixed, size: 18),
                            label: const Text('A = GPS'),
                          ),
                        ),
                      FloatingActionButton(
                        heroTag: 'recenter_gps_fab',
                        tooltip: strings.centerOnMe,
                        onPressed: state.isLocating
                            ? null
                            : () => _locateAndCenter(snapStartPoint: false),
                        child: state.isLocating
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2.5),
                              )
                            : const Icon(Icons.my_location),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _PlannerBottomCard(
                    state: state,
                    notifier: notifier,
                    strings: strings,
                    hasOrsApiKey: settings.hasOrsApiKey,
                    routeErrorText: state.routeError == null
                        ? null
                        : _localizeRouteError(state.routeError!, strings),
                    onGenerate: _onGenerateRoutes,
                    onPreviousBatch: () {
                      final batch = notifier.showPreviousRouteBatch();
                      if (batch.isNotEmpty) {
                        _fitRoutes(batch);
                      }
                    },
                    onNextBatch: () {
                      final batch = notifier.showNextRouteBatch();
                      if (batch.isNotEmpty) {
                        _fitRoutes(batch);
                      }
                    },
                    onStartWalk: _onStartWalk,
                    onOpenSettings: _openSettings,
                    onSelectRoute: (route) {
                      notifier.selectRoute(route.id);
                      _fitSingleRoute(route);
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlannerBottomCard extends StatelessWidget {
  const _PlannerBottomCard({
    required this.state,
    required this.notifier,
    required this.strings,
    required this.hasOrsApiKey,
    required this.routeErrorText,
    required this.onGenerate,
    required this.onPreviousBatch,
    required this.onNextBatch,
    required this.onStartWalk,
    required this.onOpenSettings,
    required this.onSelectRoute,
  });

  final RoutePlannerState state;
  final RoutePlannerNotifier notifier;
  final AppStrings strings;
  final bool hasOrsApiKey;
  final String? routeErrorText;
  final VoidCallback onGenerate;
  final VoidCallback onPreviousBatch;
  final VoidCallback onNextBatch;
  final VoidCallback onStartWalk;
  final VoidCallback onOpenSettings;
  final ValueChanged<WalkRoute> onSelectRoute;

  static const List<double> _speedPresets = <double>[3.5, 4.5, 5.0, 6.0];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(20),
      color: theme.colorScheme.surface.withValues(alpha: 0.97),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: SegmentedButton<WalkGoalType>(
                    segments: <ButtonSegment<WalkGoalType>>[
                      ButtonSegment<WalkGoalType>(
                        value: WalkGoalType.distance,
                        label: Text(strings.goalDistance),
                        icon: const Icon(Icons.straighten, size: 18),
                      ),
                      ButtonSegment<WalkGoalType>(
                        value: WalkGoalType.duration,
                        label: Text(strings.goalDuration),
                        icon: const Icon(Icons.schedule, size: 18),
                      ),
                    ],
                    selected: <WalkGoalType>{state.goalType},
                    onSelectionChanged: (selection) {
                      notifier.setGoalType(selection.first);
                    },
                  ),
                ),
                if (!hasOrsApiKey) ...<Widget>[
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: onOpenSettings,
                    borderRadius: BorderRadius.circular(8),
                    child: Tooltip(
                      message: strings.demoTooltip,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'DEMO',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSecondaryContainer,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            if (state.goalType == WalkGoalType.distance)
              _DistanceControls(
                distanceKm: state.targetDistanceKm,
                estimatedMinutes: state.effectiveDurationMinutes,
                strings: strings,
                onChanged: notifier.setTargetDistanceKm,
              )
            else
              _DurationControls(
                durationMinutes: state.targetDurationMinutes,
                walkingSpeedKmh: state.walkingSpeedKmh,
                estimatedKm: state.effectiveDistanceKm,
                speedPresets: _speedPresets,
                strings: strings,
                onDurationChanged: notifier.setTargetDurationMinutes,
                onSpeedChanged: notifier.setWalkingSpeedKmh,
              ),
            if (routeErrorText != null) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                routeErrorText!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            if (state.routes.isNotEmpty) ...<Widget>[
              if (state.totalBatches > 1) ...<Widget>[
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    IconButton(
                      tooltip: strings.previousRoutesTooltip,
                      visualDensity: VisualDensity.compact,
                      onPressed:
                          state.hasPreviousBatch ? onPreviousBatch : null,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text(
                      strings.routeBatchLabel(
                        state.activeHistoryIndex + 1,
                        state.totalBatches,
                      ),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    IconButton(
                      tooltip: strings.nextRoutesTooltip,
                      visualDensity: VisualDensity.compact,
                      onPressed: state.hasNextBatch ? onNextBatch : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ] else
                const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  for (var i = 0; i < state.routes.length; i++) ...<Widget>[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: _RouteVariantCard(
                        route: state.routes[i],
                        title: strings.routeVariantLabel(i + 1),
                        kmUnit: strings.kmUnit,
                        color: WalkMapView.colorForVariant(i),
                        isSelected:
                            state.routes[i].id == state.selectedRoute?.id,
                        durationLabel: strings
                            .formatDuration(state.routes[i].estimatedDuration),
                        onTap: () => onSelectRoute(state.routes[i]),
                      ),
                    ),
                  ],
                ],
              ),
            ],
            const SizedBox(height: 10),
            if (state.routes.isEmpty)
              FilledButton.icon(
                onPressed: state.canGenerate ? onGenerate : null,
                icon: state.isGeneratingRoutes
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.directions_walk),
                label: Text(
                  state.isGeneratingRoutes
                      ? strings.findingRoutes
                      : state.mode == WalkMode.pointToPoint &&
                              state.endPoint == null
                          ? strings.pickPointBFirst
                          : strings.buildThreeRoutes,
                ),
              )
            else
              Row(
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: state.canGenerate ? onGenerate : null,
                    icon: state.isGeneratingRoutes
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh, size: 18),
                    label: Text(strings.regenerateShort),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed:
                          state.isGeneratingRoutes ? null : onStartWalk,
                      icon: const Icon(Icons.play_arrow),
                      label: Text(strings.startWalk),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _DistanceControls extends StatelessWidget {
  const _DistanceControls({
    required this.distanceKm,
    required this.estimatedMinutes,
    required this.strings,
    required this.onChanged,
  });

  final double distanceKm;
  final int estimatedMinutes;
  final AppStrings strings;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              '${distanceKm.toStringAsFixed(1)} ${strings.kmUnit}',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '≈ $estimatedMinutes ${strings.minUnit}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Slider(
          value: distanceKm.clamp(1.0, 20.0),
          min: 1.0,
          max: 20.0,
          divisions: 38,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _DurationControls extends StatelessWidget {
  const _DurationControls({
    required this.durationMinutes,
    required this.walkingSpeedKmh,
    required this.estimatedKm,
    required this.speedPresets,
    required this.strings,
    required this.onDurationChanged,
    required this.onSpeedChanged,
  });

  final int durationMinutes;
  final double walkingSpeedKmh;
  final double estimatedKm;
  final List<double> speedPresets;
  final AppStrings strings;
  final ValueChanged<int> onDurationChanged;
  final ValueChanged<double> onSpeedChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              '$durationMinutes ${strings.minUnit}',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '≈ ${estimatedKm.toStringAsFixed(1)} ${strings.kmUnit}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Slider(
          value: durationMinutes.toDouble().clamp(15.0, 180.0),
          min: 15.0,
          max: 180.0,
          divisions: 33,
          onChanged: (value) => onDurationChanged(value.round()),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              strings.speedLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Wrap(
              spacing: 6,
              children: <Widget>[
                for (final speed in speedPresets)
                  ChoiceChip(
                    label: Text(
                      '${speed.toStringAsFixed(1)} ${strings.kmhUnit}',
                    ),
                    selected: (walkingSpeedKmh - speed).abs() < 0.05,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => onSpeedChanged(speed),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _RouteVariantCard extends StatelessWidget {
  const _RouteVariantCard({
    required this.route,
    required this.title,
    required this.kmUnit,
    required this.color,
    required this.isSelected,
    required this.durationLabel,
    required this.onTap,
  });

  final WalkRoute route;
  final String title;
  final String kmUnit;
  final Color color;
  final bool isSelected;
  final String durationLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: isSelected
              ? color.withValues(alpha: 0.14)
              : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${route.distanceKm.toStringAsFixed(1)} $kmUnit',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              durationLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
