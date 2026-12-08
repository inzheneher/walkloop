import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:walkloop/core/config/app_settings_provider.dart';
import 'package:walkloop/features/route_planner/providers/route_planner_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final TextEditingController _apiKeyController;
  bool _obscureKey = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final initialKey = ref.read(appSettingsProvider).savedOrsApiKey;
    _apiKeyController = TextEditingController(text: initialKey);
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text == null || text.isEmpty) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Буфер обмена пуст')),
      );
      return;
    }
    _apiKeyController.text = text;
    setState(() {});
  }

  Future<void> _saveApiKey() async {
    setState(() => _isSaving = true);
    try {
      await ref
          .read(appSettingsProvider.notifier)
          .saveOrsApiKey(_apiKeyController.text);
      // Clear cached demo routes so the next generation uses the updated key.
      ref.read(routePlannerProvider.notifier).clearRoutes();
      if (!mounted) {
        return;
      }
      final hasKey = ref.read(appSettingsProvider).hasOrsApiKey;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hasKey
                ? 'API-ключ сохранён. Теперь строятся реальные маршруты!'
                : 'Ключ очищен. Включён демо-режим.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _clearApiKey() async {
    _apiKeyController.clear();
    await _saveApiKey();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Настройки'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Card(
            color: settings.hasOrsApiKey
                ? theme.colorScheme.primaryContainer
                : theme.colorScheme.secondaryContainer,
            child: ListTile(
              leading: Icon(
                settings.hasOrsApiKey
                    ? Icons.check_circle_outline
                    : Icons.info_outline,
              ),
              title: Text(
                settings.hasOrsApiKey
                    ? 'OpenRouteService подключён'
                    : 'Демо-режим (ключ не задан)',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                settings.isUsingSavedKey
                    ? 'Используется ключ, сохранённый в приложении'
                    : settings.hasOrsApiKey
                        ? 'Используется ключ из параметров сборки (--dart-define)'
                        : 'Добавьте бесплатный ключ ORS ниже для маршрутов по реальным улицам',
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'OpenRouteService API-ключ',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _apiKeyController,
            obscureText: _obscureKey,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              labelText: 'ORS API Key',
              hintText: 'Вставьте токен OpenRouteService',
              suffixIcon: IconButton(
                tooltip: _obscureKey ? 'Показать ключ' : 'Скрыть ключ',
                icon: Icon(
                  _obscureKey ? Icons.visibility : Icons.visibility_off,
                ),
                onPressed: () => setState(() => _obscureKey = !_obscureKey),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              OutlinedButton.icon(
                onPressed: _isSaving ? null : _pasteFromClipboard,
                icon: const Icon(Icons.content_paste, size: 18),
                label: const Text('Вставить'),
              ),
              const SizedBox(width: 8),
              if (settings.isUsingSavedKey) ...<Widget>[
                OutlinedButton(
                  onPressed: _isSaving ? null : _clearApiKey,
                  child: const Text('Очистить'),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _saveApiKey,
                  icon: const Icon(Icons.save, size: 18),
                  label: const Text('Сохранить'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Бесплатный ключ (2000 маршрутов/день) можно получить на '
            'openrouteservice.org → Log In → Tokens → Create Token. '
            'Ключ хранится только локально на вашем устройстве.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 12),
          Text(
            'Скорость ходьбы по умолчанию',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'Используется при расчёте времени прогулки',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                '${settings.defaultWalkingSpeedKmh.toStringAsFixed(1)} км/ч',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          Slider(
            value: settings.defaultWalkingSpeedKmh.clamp(3.0, 7.0),
            min: 3.0,
            max: 7.0,
            divisions: 8,
            onChanged: (value) async {
              await ref
                  .read(appSettingsProvider.notifier)
                  .saveDefaultWalkingSpeedKmh(value);
              ref.read(routePlannerProvider.notifier).setWalkingSpeedKmh(value);
            },
          ),
        ],
      ),
    );
  }
}
