import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:walkloop/core/config/app_settings_provider.dart';
import 'package:walkloop/core/l10n/app_strings.dart';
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
        SnackBar(content: Text(AppStrings.of(context).clipboardEmpty)),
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
      ref.read(routePlannerProvider.notifier).clearRoutes();
      if (!mounted) {
        return;
      }
      final strings = AppStrings.of(context);
      final hasKey = ref.read(appSettingsProvider).hasOrsApiKey;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hasKey ? strings.apiKeySavedSnack : strings.apiKeyClearedSnack,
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
    final strings = AppStrings.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.settingsTitle),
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
                    ? strings.orsConnectedTitle
                    : strings.demoModeTitle,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                settings.isUsingSavedKey
                    ? strings.usingSavedKeySubtitle
                    : settings.hasOrsApiKey
                        ? strings.usingBuildKeySubtitle
                        : strings.addKeyPromptSubtitle,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            strings.orsApiKeySection,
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
              hintText: strings.orsApiKeyHint,
              suffixIcon: IconButton(
                tooltip: _obscureKey
                    ? strings.showKeyTooltip
                    : strings.hideKeyTooltip,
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
                label: Text(strings.pasteAction),
              ),
              const SizedBox(width: 8),
              if (settings.isUsingSavedKey) ...<Widget>[
                OutlinedButton(
                  onPressed: _isSaving ? null : _clearApiKey,
                  child: Text(strings.clearAction),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _saveApiKey,
                  icon: const Icon(Icons.save, size: 18),
                  label: Text(strings.saveAction),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            strings.orsKeyHelpText,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 12),
          Text(
            strings.defaultSpeedSection,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(
                  strings.defaultSpeedSubtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Text(
                '${settings.defaultWalkingSpeedKmh.toStringAsFixed(1)} ${strings.kmhUnit}',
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
