import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/user_settings.dart';
import '../services/preferences_manager.dart';
import '../widgets/section_card.dart';

class SettingsScreen extends StatefulWidget {
  final PreferencesManager prefsManager;

  const SettingsScreen({super.key, required this.prefsManager});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late PreferencesManager _prefsManager;
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  final TextEditingController _categoryController = TextEditingController();

  final List<String> _languages = ['Українська', 'English', 'Polski', 'Deutsch'];
  final List<int> _frequencies = [1, 2, 4, 8, 12, 24];

  static const Map<String, Map<String, String>> _translations = {
    'Українська': {
      'title': 'Менеджер налаштувань',
      'export_tooltip': 'Експортувати налаштування',
      'reset_tooltip': 'Скинути до типових',
      'profile': 'Профіль користувача',
      'name': "Ім'я",
      'email': 'Email',
      'age_prefix': 'Вік:',
      'years': 'років',
      'change_age': 'Змінити вік',
      'pick_age_title': 'Оберіть вік',
      'done': 'Готово',
      'reg_date': 'Дата реєстрації:',
      'appearance': 'Вигляд інтерфейсу',
      'theme': 'Тема оформлення:',
      'light': 'Світла',
      'dark': 'Темна',
      'system': 'Системна',
      'font_size': 'Розмір шрифту:',
      'language': 'Мова інтерфейсу:',
      'compact': 'Компактний режим',
      'compact_sub': 'Зменшені відступи елементів',
      'notifications': 'Сповіщення',
      'push': 'Push-сповіщення',
      'email_notif': 'Email-розсилка',
      'sounds': 'Звукові сигнали',
      'freq': 'Частота нагадувань:',
      'every': 'Кожні',
      'hours': 'год.',
      'categories': 'Улюблені категорії',
      'add': 'Додати',
      'new_category': 'Нова категорія',
      'category_hint': 'Наприклад: Спорт, Музика...',
      'cancel': 'Скасувати',
      'category_added': 'Категорію додано',
      'category_removed': 'Категорію видалено',
      'reset': 'Скинути до типових',
      'reset_title': 'Скинути налаштування?',
      'reset_body':
          'Усі збережені дані профілю, теми та категорій повернуться до стандартних значень.',
      'reset_confirm': 'Скинути',
      'reset_done': 'Налаштування скинуто до типових',
      'export': 'Експортувати JSON',
      'export_title': 'Експорт JSON',
      'copy': 'Копіювати',
      'copied': 'JSON скопійовано в буфер обміну',
      'close': 'Закрити',
      'saved': 'Автозбереження виконано',
    },
    'English': {
      'title': 'Settings Manager',
      'export_tooltip': 'Export settings',
      'reset_tooltip': 'Reset to defaults',
      'profile': 'User Profile',
      'name': 'Name',
      'email': 'Email',
      'age_prefix': 'Age:',
      'years': 'years',
      'change_age': 'Change age',
      'pick_age_title': 'Select age',
      'done': 'Done',
      'reg_date': 'Registration date:',
      'appearance': 'Appearance',
      'theme': 'Theme mode:',
      'light': 'Light',
      'dark': 'Dark',
      'system': 'System',
      'font_size': 'Font size:',
      'language': 'Interface language:',
      'compact': 'Compact mode',
      'compact_sub': 'Reduced spacing between elements',
      'notifications': 'Notifications',
      'push': 'Push notifications',
      'email_notif': 'Email notifications',
      'sounds': 'Sound effects',
      'freq': 'Reminder frequency:',
      'every': 'Every',
      'hours': 'h.',
      'categories': 'Favorite Categories',
      'add': 'Add',
      'new_category': 'New category',
      'category_hint': 'For example: Sports, Music...',
      'cancel': 'Cancel',
      'category_added': 'Category added',
      'category_removed': 'Category removed',
      'reset': 'Reset to defaults',
      'reset_title': 'Reset settings?',
      'reset_body':
          'All saved profile, theme, and category settings will be restored to defaults.',
      'reset_confirm': 'Reset',
      'reset_done': 'Settings reset to defaults',
      'export': 'Export JSON',
      'export_title': 'Export JSON',
      'copy': 'Copy',
      'copied': 'JSON copied to clipboard',
      'close': 'Close',
      'saved': 'Auto-saved',
    },
    'Polski': {
      'title': 'Menedżer ustawień',
      'export_tooltip': 'Eksportuj ustawienia',
      'reset_tooltip': 'Przywróć domyślne',
      'profile': 'Profil użytkownika',
      'name': 'Imię',
      'email': 'Email',
      'age_prefix': 'Wiek:',
      'years': 'lat',
      'change_age': 'Zmień wiek',
      'pick_age_title': 'Wybierz wiek',
      'done': 'Gotowe',
      'reg_date': 'Data rejestracji:',
      'appearance': 'Wygląd interfejsu',
      'theme': 'Motyw:',
      'light': 'Jasny',
      'dark': 'Ciemny',
      'system': 'Systemowy',
      'font_size': 'Rozmiar czcionki:',
      'language': 'Język interfejsu:',
      'compact': 'Tryb kompaktowy',
      'compact_sub': 'Mniejsze odstępy między elementami',
      'notifications': 'Powiadomienia',
      'push': 'Powiadomienia push',
      'email_notif': 'Powiadomienia e-mail',
      'sounds': 'Dźwięki',
      'freq': 'Częstotliwość przypomnień:',
      'every': 'Co',
      'hours': 'godz.',
      'categories': 'Ulubione kategorie',
      'add': 'Dodaj',
      'new_category': 'Nowa kategoria',
      'category_hint': 'Np.: Sport, Muzyka...',
      'cancel': 'Anuluj',
      'category_added': 'Dodano kategorię',
      'category_removed': 'Usunięto kategorię',
      'reset': 'Przywróć domyślne',
      'reset_title': 'Zresetować ustawienia?',
      'reset_body':
          'Wszystkie zapisane ustawienia profilu, motywu i kategorii wrócą do wartości domyślnych.',
      'reset_confirm': 'Resetuj',
      'reset_done': 'Przywrócono ustawienia domyślne',
      'export': 'Eksportuj JSON',
      'export_title': 'Eksport JSON',
      'copy': 'Kopiuj',
      'copied': 'Skopiowano JSON do schowka',
      'close': 'Zamknij',
      'saved': 'Zapisano automatycznie',
    },
    'Deutsch': {
      'title': 'Einstellungs-Manager',
      'export_tooltip': 'Einstellungen exportieren',
      'reset_tooltip': 'Auf Standard zurücksetzen',
      'profile': 'Benutzerprofil',
      'name': 'Name',
      'email': 'E-Mail',
      'age_prefix': 'Alter:',
      'years': 'Jahre',
      'change_age': 'Alter ändern',
      'pick_age_title': 'Alter wählen',
      'done': 'Fertig',
      'reg_date': 'Registrierungsdatum:',
      'appearance': 'Darstellung',
      'theme': 'Design:',
      'light': 'Hell',
      'dark': 'Dunkel',
      'system': 'System',
      'font_size': 'Schriftgröße:',
      'language': 'Sprache:',
      'compact': 'Kompaktmodus',
      'compact_sub': 'Geringere Abstände zwischen Elementen',
      'notifications': 'Benachrichtigungen',
      'push': 'Push-Benachrichtigungen',
      'email_notif': 'E-Mail-Benachrichtigungen',
      'sounds': 'Töne',
      'freq': 'Erinnerungsintervall:',
      'every': 'Alle',
      'hours': 'Std.',
      'categories': 'Lieblingskategorien',
      'add': 'Hinzufügen',
      'new_category': 'Neue Kategorie',
      'category_hint': 'Z. B.: Sport, Musik...',
      'cancel': 'Abbrechen',
      'category_added': 'Kategorie hinzugefügt',
      'category_removed': 'Kategorie entfernt',
      'reset': 'Auf Standard zurücksetzen',
      'reset_title': 'Einstellungen zurücksetzen?',
      'reset_body':
          'Alle gespeicherten Profil-, Design- und Kategorieeinstellungen werden auf Standardwerte gesetzt.',
      'reset_confirm': 'Zurücksetzen',
      'reset_done': 'Auf Standardwerte zurückgesetzt',
      'export': 'JSON exportieren',
      'export_title': 'JSON-Export',
      'copy': 'Kopieren',
      'copied': 'JSON in die Zwischenablage kopiert',
      'close': 'Schließen',
      'saved': 'Automatisch gespeichert',
    },
  };

  String _tr(String lang, String key) {
    return _translations[lang]?[key] ??
        _translations['Українська']?[key] ??
        key;
  }

  @override
  void initState() {
    super.initState();
    _prefsManager = widget.prefsManager;
    final settings = _prefsManager.currentSettings;
    _nameController = TextEditingController(text: settings.name);
    _emailController = TextEditingController(text: settings.email);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  void _showSaveSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(message),
          ],
        ),
        duration: const Duration(milliseconds: 1200),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _autoSave(UserSettings updated, [String? customMessage]) async {
    final success = await _prefsManager.updateSettings(updated);
    if (success) {
      _showSaveSnackBar(customMessage ?? _tr(updated.language, 'saved'));
    }
  }

  void _showAgePicker(UserSettings settings) {
    final lang = settings.language;
    int tempAge = settings.age;
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return SizedBox(
          height: 250,
          child: Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _tr(lang, 'pick_age_title'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _autoSave(settings.copyWith(age: tempAge));
                      },
                      child: Text(_tr(lang, 'done')),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: CupertinoPicker(
                  itemExtent: 36,
                  scrollController: FixedExtentScrollController(
                    initialItem: (settings.age - 10).clamp(0, 90),
                  ),
                  onSelectedItemChanged: (index) {
                    tempAge = index + 10;
                  },
                  children: List.generate(
                    91,
                    (index) => Center(
                      child: Text('${index + 10} ${_tr(lang, 'years')}'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAddCategoryDialog(UserSettings settings) {
    final lang = settings.language;
    _categoryController.clear();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_tr(lang, 'new_category')),
        content: TextField(
          controller: _categoryController,
          autofocus: true,
          decoration: InputDecoration(
            hintText: _tr(lang, 'category_hint'),
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_tr(lang, 'cancel')),
          ),
          FilledButton(
            onPressed: () {
              final text = _categoryController.text.trim();
              if (text.isNotEmpty &&
                  !settings.favoriteCategories.contains(text)) {
                final updatedList = [...settings.favoriteCategories, text];
                _autoSave(
                  settings.copyWith(favoriteCategories: updatedList),
                  '${_tr(lang, 'category_added')}: "$text"',
                );
              }
              Navigator.pop(ctx);
            },
            child: Text(_tr(lang, 'add')),
          ),
        ],
      ),
    );
  }

  void _showExportJsonDialog(UserSettings settings) {
    final lang = settings.language;
    final jsonString = settings.toPrettyJson();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.code),
            const SizedBox(width: 8),
            Text(_tr(lang, 'export_title')),
          ],
        ),
        content: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: SelectableText(
              jsonString,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: jsonString));
              Navigator.pop(ctx);
              _showSaveSnackBar(_tr(lang, 'copied'));
            },
            icon: const Icon(Icons.copy),
            label: Text(_tr(lang, 'copy')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_tr(lang, 'close')),
          ),
        ],
      ),
    );
  }

  void _confirmReset(String lang) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_tr(lang, 'reset_title')),
        content: Text(_tr(lang, 'reset_body')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_tr(lang, 'cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await _prefsManager.resetToDefaults();
              final defaults = _prefsManager.currentSettings;
              _nameController.text = defaults.name;
              _emailController.text = defaults.email;
              _showSaveSnackBar(_tr(defaults.language, 'reset_done'));
            },
            child: Text(_tr(lang, 'reset_confirm')),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.'
        '${date.month.toString().padLeft(2, '0')}.'
        '${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<UserSettings>(
      valueListenable: _prefsManager.settingsNotifier,
      builder: (context, settings, _) {
        final lang = settings.language;
        final isCompact = settings.compactMode;

        return Scaffold(
          appBar: AppBar(
            title: Text(_tr(lang, 'title')),
            actions: [
              IconButton(
                tooltip: _tr(lang, 'export_tooltip'),
                icon: const Icon(Icons.ios_share),
                onPressed: () => _showExportJsonDialog(settings),
              ),
              IconButton(
                tooltip: _tr(lang, 'reset_tooltip'),
                icon: const Icon(Icons.restore),
                onPressed: () => _confirmReset(lang),
              ),
            ],
          ),
          body: ListView(
            padding: EdgeInsets.all(isCompact ? 10 : 16),
            children: [
              SectionCard(
                title: _tr(lang, 'profile'),
                icon: Icons.person_outline,
                isCompact: isCompact,
                children: [
                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: _tr(lang, 'name'),
                      prefixIcon: const Icon(Icons.badge_outlined),
                      border: const OutlineInputBorder(),
                      isDense: isCompact,
                    ),
                    onChanged: (val) => _autoSave(settings.copyWith(name: val)),
                  ),
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: _tr(lang, 'email'),
                      prefixIcon: const Icon(Icons.email_outlined),
                      border: const OutlineInputBorder(),
                      isDense: isCompact,
                    ),
                    onChanged: (val) =>
                        _autoSave(settings.copyWith(email: val)),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${_tr(lang, 'age_prefix')} ${settings.age} ${_tr(lang, 'years')}',
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _showAgePicker(settings),
                        icon: const Icon(Icons.unfold_more, size: 18),
                        label: Text(_tr(lang, 'change_age')),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_tr(lang, 'reg_date')),
                      Text(
                        _formatDate(settings.registrationDate),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ],
              ),
              SectionCard(
                title: _tr(lang, 'appearance'),
                icon: Icons.palette_outlined,
                isCompact: isCompact,
                children: [
                  Text(_tr(lang, 'theme')),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<AppThemeMode>(
                      segments: [
                        ButtonSegment(
                          value: AppThemeMode.light,
                          label: Text(_tr(lang, 'light')),
                          icon: const Icon(Icons.light_mode),
                        ),
                        ButtonSegment(
                          value: AppThemeMode.dark,
                          label: Text(_tr(lang, 'dark')),
                          icon: const Icon(Icons.dark_mode),
                        ),
                        ButtonSegment(
                          value: AppThemeMode.system,
                          label: Text(_tr(lang, 'system')),
                          icon: const Icon(Icons.settings_suggest),
                        ),
                      ],
                      selected: {settings.themeMode},
                      onSelectionChanged: (newSelection) {
                        _autoSave(
                          settings.copyWith(themeMode: newSelection.first),
                        );
                      },
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_tr(lang, 'font_size')),
                          Text(
                            '${settings.fontSize.round()} px',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      Slider(
                        value: settings.fontSize,
                        min: 12,
                        max: 24,
                        divisions: 12,
                        label: '${settings.fontSize.round()}',
                        onChanged: (val) {
                          _autoSave(settings.copyWith(fontSize: val));
                        },
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_tr(lang, 'language')),
                      DropdownButton<String>(
                        value: _languages.contains(settings.language)
                            ? settings.language
                            : _languages.first,
                        items: _languages
                            .map((itemLang) => DropdownMenuItem(
                                  value: itemLang,
                                  child: Text(itemLang),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            _autoSave(settings.copyWith(language: val));
                          }
                        },
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(_tr(lang, 'compact')),
                    subtitle: Text(_tr(lang, 'compact_sub')),
                    value: settings.compactMode,
                    onChanged: (val) {
                      _autoSave(settings.copyWith(compactMode: val));
                    },
                  ),
                ],
              ),
              SectionCard(
                title: _tr(lang, 'notifications'),
                icon: Icons.notifications_outlined,
                isCompact: isCompact,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(_tr(lang, 'push')),
                    value: settings.pushNotifications,
                    onChanged: (val) {
                      _autoSave(settings.copyWith(pushNotifications: val));
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(_tr(lang, 'email_notif')),
                    value: settings.emailNotifications,
                    onChanged: (val) {
                      _autoSave(settings.copyWith(emailNotifications: val));
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(_tr(lang, 'sounds')),
                    value: settings.soundEnabled,
                    onChanged: (val) {
                      _autoSave(settings.copyWith(soundEnabled: val));
                    },
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_tr(lang, 'freq')),
                      DropdownButton<int>(
                        value: _frequencies.contains(settings.reminderFrequency)
                            ? settings.reminderFrequency
                            : 4,
                        items: _frequencies
                            .map((hrs) => DropdownMenuItem(
                                  value: hrs,
                                  child: Text(
                                    '${_tr(lang, 'every')} $hrs ${_tr(lang, 'hours')}',
                                  ),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            _autoSave(
                              settings.copyWith(reminderFrequency: val),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
              SectionCard(
                title: _tr(lang, 'categories'),
                icon: Icons.category_outlined,
                isCompact: isCompact,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      ...settings.favoriteCategories.map(
                        (category) => InputChip(
                          label: Text(category),
                          onDeleted: () {
                            final updated = settings.favoriteCategories
                                .where((c) => c != category)
                                .toList();
                            _autoSave(
                              settings.copyWith(favoriteCategories: updated),
                              '${_tr(lang, 'category_removed')}: "$category"',
                            );
                          },
                        ),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.add, size: 18),
                        label: Text(_tr(lang, 'add')),
                        onPressed: () => _showAddCategoryDialog(settings),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _confirmReset(lang),
                      icon: const Icon(Icons.refresh),
                      label: Text(_tr(lang, 'reset')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _showExportJsonDialog(settings),
                      icon: const Icon(Icons.data_object),
                      label: Text(_tr(lang, 'export')),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }
}