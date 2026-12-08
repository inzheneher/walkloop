import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:walkloop/core/models/walk_route.dart';
import 'package:walkloop/features/map/presentation/walk_map_view.dart';
import 'package:walkloop/features/walk_session/providers/walk_session_provider.dart';

class WalkSessionScreen extends ConsumerStatefulWidget {
  const WalkSessionScreen({super.key});

  @override
  ConsumerState<WalkSessionScreen> createState() => _WalkSessionScreenState();
}

class _WalkSessionScreenState extends ConsumerState<WalkSessionScreen> {
  final MapController _mapController = MapController();

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  String _formatElapsed(Duration elapsed) {
    final hours = elapsed.inHours;
    final minutes = elapsed.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = elapsed.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }

  Future<void> _confirmAndFinish() async {
    final session = ref.read(walkSessionProvider);
    if (session.elapsed.inSeconds < 15 && session.walkedDistanceMeters < 20) {
      ref.read(walkSessionProvider.notifier).stopWalk();
      if (mounted) {
        Navigator.of(context).pop();
      }
      return;
    }

    final shouldFinish = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Завершить прогулку?'),
          content: Text(
            'Пройдено: ${session.walkedDistanceKm.toStringAsFixed(2)} км\n'
            'Время: ${_formatElapsed(session.elapsed)}',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Продолжить'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Завершить'),
            ),
          ],
        );
      },
    );

    if (shouldFinish == true && mounted) {
      ref.read(walkSessionProvider.notifier).stopWalk();
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<WalkSessionState>(walkSessionProvider, (previous, next) {
      final pos = next.currentPosition;
      if (next.followUser && pos != null && pos != previous?.currentPosition) {
        _mapController.move(pos, _mapController.camera.zoom);
      }
    });

    final session = ref.watch(walkSessionProvider);
    final notifier = ref.read(walkSessionProvider.notifier);
    final theme = Theme.of(context);
    final route = session.activeRoute;
    final startPoint = session.startPoint;

    if (!session.isActive || route == null || startPoint == null) {
      return Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Вернуться к карте'),
          ),
        ),
      );
    }

    final center = session.currentPosition ?? startPoint;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _confirmAndFinish();
        }
      },
      child: Scaffold(
        body: Stack(
          children: <Widget>[
            WalkMapView(
              mapController: _mapController,
              initialCenter: center,
              initialZoom: 16.0,
              startPoint: startPoint,
              endPoint: session.endPoint,
              currentLocation: session.currentPosition,
              userHeadingDegrees: session.headingDegrees,
              mode: session.mode,
              routes: <WalkRoute>[route],
              selectedRouteId: route.id,
              walkedTrail: session.walkedTrail,
              onUserPan: () => notifier.setFollowUser(false),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Material(
                      elevation: 4,
                      borderRadius: BorderRadius.circular(18),
                      color: theme.colorScheme.surface.withValues(alpha: 0.95),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                _MetricColumn(
                                  label: 'Время',
                                  value: _formatElapsed(session.elapsed),
                                ),
                                _MetricColumn(
                                  label: 'Пройдено',
                                  value:
                                      '${session.walkedDistanceKm.toStringAsFixed(2)} км',
                                ),
                                _MetricColumn(
                                  label: 'Маршрут',
                                  value:
                                      '${route.distanceKm.toStringAsFixed(1)} км',
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: session.progress,
                                minHeight: 6,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (session.trackingError != null) ...<Widget>[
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
                          child: Text(
                            session.trackingError!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onErrorContainer,
                            ),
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
              bottom: 92,
              child: FloatingActionButton(
                heroTag: 'walk_follow_user_fab',
                tooltip: 'Центрировать на мне',
                backgroundColor: session.followUser
                    ? theme.colorScheme.primaryContainer
                    : theme.colorScheme.surface,
                onPressed: () {
                  notifier.setFollowUser(true);
                  final target = session.currentPosition ?? startPoint;
                  _mapController.move(target, 16.5);
                },
                child: Icon(
                  session.followUser ? Icons.gps_fixed : Icons.my_location,
                  color: session.followUser
                      ? theme.colorScheme.onPrimaryContainer
                      : theme.colorScheme.onSurface,
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: SafeArea(
                top: false,
                child: FilledButton.tonalIcon(
                  onPressed: _confirmAndFinish,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: theme.colorScheme.errorContainer,
                    foregroundColor: theme.colorScheme.onErrorContainer,
                  ),
                  icon: const Icon(Icons.stop_circle_outlined),
                  label: const Text('Завершить прогулку'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
