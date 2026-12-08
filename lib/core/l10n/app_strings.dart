import 'package:material_ui/material_ui.dart';

/// App localization strings with English (`en`) as default fallback
/// and Russian (`ru`) when the device locale is Russian.
class AppStrings {
  const AppStrings(this.locale);

  final Locale locale;

  bool get isRu => locale.languageCode == 'ru';

  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
  ];

  static const LocalizationsDelegate<AppStrings> delegate =
      _AppStringsDelegate();

  static AppStrings of(BuildContext context) {
    return Localizations.of<AppStrings>(context, AppStrings) ??
        const AppStrings(Locale('en'));
  }

  // Common units & formatting
  String get kmUnit => isRu ? 'км' : 'km';
  String get minUnit => isRu ? 'мин' : 'min';
  String get hourUnit => isRu ? 'ч' : 'h';
  String get kmhUnit => isRu ? 'км/ч' : 'km/h';

  String formatDuration(Duration duration) {
    final totalMinutes = duration.inMinutes.clamp(1, 999);
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    if (hours == 0) {
      return '$mins $minUnit';
    }
    if (mins == 0) {
      return '$hours $hourUnit';
    }
    return '$hours $hourUnit $mins $minUnit';
  }

  String routeVariantLabel(int oneBasedIndex) =>
      isRu ? 'Вариант $oneBasedIndex' : 'Option $oneBasedIndex';

  // Map controls
  String get zoomIn => isRu ? 'Приблизить' : 'Zoom in';
  String get zoomOut => isRu ? 'Отдалить' : 'Zoom out';
  String get resetNorth => isRu ? 'Ориентация на север' : 'Reset north';
  String get previousRoutesTooltip =>
      isRu ? 'Предыдущие варианты' : 'Previous batch';
  String get nextRoutesTooltip =>
      isRu ? 'Следующие варианты' : 'Next batch';
  String routeBatchLabel(int current, int total) =>
      isRu ? 'Набор $current / $total' : 'Set $current / $total';

  // Route planner screen
  String get modeLoop => isRu ? 'Петля A → A' : 'Loop A → A';
  String get modePointToPoint => isRu ? 'Из A в B' : 'A to B';
  String get tapStartChip => isRu ? 'Ставить старт A' : 'Set start A';
  String get tapEndChip => isRu ? 'Ставить финиш B' : 'Set finish B';
  String get tapHintStart => isRu
      ? 'Нажмите на карту, чтобы переставить старт A'
      : 'Tap the map to move start A';
  String get tapHintEnd => isRu
      ? 'Нажмите на карту, чтобы выбрать финиш B'
      : 'Tap the map to pick finish B';
  String get settingsTooltip => isRu ? 'Настройки' : 'Settings';
  String get retry => isRu ? 'Повторить' : 'Retry';
  String get centerOnMe => isRu ? 'Центрировать на мне' : 'Center on me';
  String get goalDistance => isRu ? 'Дистанция' : 'Distance';
  String get goalDuration => isRu ? 'Время' : 'Duration';
  String get speedLabel => isRu ? 'Скорость:' : 'Speed:';
  String get demoTooltip => isRu
      ? 'Нажмите, чтобы добавить API-ключ ORS'
      : 'Tap to add an ORS API key';
  String get findingRoutes =>
      isRu ? 'Подбираем маршруты...' : 'Finding routes...';
  String get pickPointBFirst =>
      isRu ? 'Выберите точку B на карте' : 'Pick point B on the map';
  String get buildThreeRoutes =>
      isRu ? 'Построить 3 маршрута' : 'Build 3 routes';
  String get regenerateShort => isRu ? 'Другие' : 'Refresh';
  String get startWalk => isRu ? 'Начать прогулку' : 'Start walk';

  // Errors
  String get locationPermissionDenied => isRu
      ? 'Нет доступа к геолокации. Вы можете выбрать точку старта тапом по карте.'
      : 'Location permission denied. You can still tap the map to place start A.';
  String get locationUnavailable => isRu
      ? 'Не удалось определить GPS. Вы можете выбрать точку старта тапом по карте.'
      : 'Could not get GPS fix. You can still tap the map to place start A.';
  String get selectEndPointError => isRu
      ? 'Сначала выберите точку финиша B на карте.'
      : 'Pick destination point B on the map first.';
  String get routeGenerationFailed => isRu
      ? 'Не удалось построить маршруты. Попробуйте ещё раз.'
      : 'Could not generate routes. Please try again.';
  String get gpsSignalLost => isRu
      ? 'Потерян сигнал GPS. Ожидание координат...'
      : 'GPS signal lost. Waiting for location...';

  // Walk session screen
  String get finishWalkDialogTitle =>
      isRu ? 'Завершить прогулку?' : 'Finish walk?';
  String get walkedLabel => isRu ? 'Пройдено' : 'Walked';
  String get timeLabel => isRu ? 'Время' : 'Time';
  String get routeLabel => isRu ? 'Маршрут' : 'Route';
  String get continueAction => isRu ? 'Продолжить' : 'Continue';
  String get finishAction => isRu ? 'Завершить' : 'Finish';
  String get backToMap => isRu ? 'Вернуться к карте' : 'Back to map';
  String get finishWalkButton =>
      isRu ? 'Завершить прогулку' : 'Finish walk';

  // Settings screen
  String get settingsTitle => isRu ? 'Настройки' : 'Settings';
  String get orsConnectedTitle =>
      isRu ? 'OpenRouteService подключён' : 'OpenRouteService connected';
  String get demoModeTitle =>
      isRu ? 'Демо-режим (ключ не задан)' : 'Demo mode (no API key)';
  String get usingSavedKeySubtitle => isRu
      ? 'Используется ключ, сохранённый в приложении'
      : 'Using the API key saved on this device';
  String get usingBuildKeySubtitle => isRu
      ? 'Используется ключ из параметров сборки (--dart-define)'
      : 'Using the key passed at build time (--dart-define)';
  String get addKeyPromptSubtitle => isRu
      ? 'Добавьте бесплатный ключ ORS ниже для маршрутов по реальным улицам'
      : 'Add a free ORS key below for real street walking routes';
  String get orsApiKeySection =>
      isRu ? 'OpenRouteService API-ключ' : 'OpenRouteService API key';
  String get orsApiKeyHint => isRu
      ? 'Вставьте токен OpenRouteService'
      : 'Paste your OpenRouteService token';
  String get showKeyTooltip => isRu ? 'Показать ключ' : 'Show key';
  String get hideKeyTooltip => isRu ? 'Скрыть ключ' : 'Hide key';
  String get pasteAction => isRu ? 'Вставить' : 'Paste';
  String get clearAction => isRu ? 'Очистить' : 'Clear';
  String get saveAction => isRu ? 'Сохранить' : 'Save';
  String get clipboardEmpty =>
      isRu ? 'Буфер обмена пуст' : 'Clipboard is empty';
  String get apiKeySavedSnack => isRu
      ? 'API-ключ сохранён. Теперь строятся реальные маршруты!'
      : 'API key saved. Real street routing is now enabled!';
  String get apiKeyClearedSnack => isRu
      ? 'Ключ очищен. Включён демо-режим.'
      : 'API key cleared. Switched to demo mode.';
  String get orsKeyHelpText => isRu
      ? 'Бесплатный ключ (2000 маршрутов/день) можно получить на '
          'openrouteservice.org → Log In → Tokens → Create Token. '
          'Ключ хранится только локально на вашем устройстве.'
      : 'Get a free key (2,000 routes/day) at '
          'openrouteservice.org → Log In → Tokens → Create Token. '
          'Your key is stored locally on this device only.';
  String get defaultSpeedSection =>
      isRu ? 'Скорость ходьбы по умолчанию' : 'Default walking speed';
  String get defaultSpeedSubtitle => isRu
      ? 'Используется при расчёте времени прогулки'
      : 'Used to estimate walk duration';
}

class _AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const _AppStringsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'en' || locale.languageCode == 'ru';

  @override
  Future<AppStrings> load(Locale locale) async => AppStrings(locale);

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppStrings> old) => false;
}
