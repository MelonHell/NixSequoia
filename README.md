# Оболочка Sequoia для NixOS

Модуль включает сеанс KDE Plasma, оболочку QuickShell, оформление окон и приложений, SDDM и экран блокировки. Если хост использует Home Manager как модуль NixOS, его пользователи также получают настройки Plasma и GTK через `home-manager.sharedModules`.

## Подключение

Добавьте репозиторий во входы `flake.nix`:

```nix
inputs = {
  nix-sequoia = {
    url = "github:MelonHell/NixSequoia";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.home-manager.follows = "home-manager";
  };
};
```

И подключите модуль в список `modules` своего `nixosSystem`:

```nix
modules = [
  inputs.nix-sequoia.nixosModules.default
  ./configuration.nix
];
```

Политика лицензий хоста должна разрешать пакет курсоров `apple_cursor`. При необходимости можно подключать части по отдельности: `nixosModules.sequoiaTheme` (темы, шрифты, Firefox, Dolphin, Home Manager), `nixosModules.sequoiaShell` (Quickshell и D-Bus-помощники) и `nixosModules.previewVm` (настройки `build-vm` с двумя экранами).

### Параметры NixOS (`sequoia.*`)

| Опция | По умолчанию | Описание |
| --- | --- | --- |
| `sequoia.theme` | `"dark"` | Цветовая схема (`"dark"` или `"light"`) для оболочки, Plasma, Kvantum, GTK и приложений. |
| `sequoia.wallpaper` | `null` | Путь к собственным обоям вместо стандартных Sequoia Sunrise. |
| `sequoia.sddm.enable` | `true` | Включить и оформить экран входа SDDM. |
| `sequoia.lockscreen.enable` | `true` | Применить патч экрана блокировки Plasma. |
| `sequoia.apps.firefox.enable` | `true` | Применять оформление Sequoia к Firefox (при включённом `programs.firefox.enable`). |
| `sequoia.apps.dolphin.enable` | `true` | Устанавливать патченный Dolphin и оформление панели мест. |
| `sequoia.apps.telegram.enable` | `false` | Устанавливать тему Sequoia для AyuGram Telegram. |
| `sequoia.icons.style` | `"sequoia"` | База дизайна иконок: `"sequoia"` (`WhiteSur` + классический squircle) или `"tahoe"` (`MacTahoe` + унифицированные плитки `MacOS-Like` + Tahoe corner-glass squircle). |
| `sequoia.icons.autoWrapMissing` | `false` | Автоматически оборачивать непокрытые базовой темой иконки приложений в squircle при сборке NixOS. |
| `sequoia.icons.overrides` | `{}` | Переопределения иконок по имени `Icon=` из `.desktop`: `alias`, `source` (SVG/PNG/ICNS), `macosIcons` (загрузка с macosicons.com по ID/URL) или `generate` (процедурная сборка squircle). |

#### Переопределение и генерация иконок (`sequoia.icons`)

```nix
sequoia.icons = {
  style = "sequoia"; # или "tahoe"
  autoWrapMissing = true;
  overrides = {
    "com.discord.libdiscord".alias = "discord";
    "vscode".variant = "dark"; # тёмная плитка из MacOS-Like prebuilt/Dark (для style = "tahoe")
    "happ".source = ./icons/happ.icns;
    "modrinth".macosIcons = {
      id = "H1OizYjA9A"; # или url = "https://macosicons.com/icon/modrinth-H1OizYjA9A"
      hash = "sha256-...";
      # normalize = true; # по умолчанию подгоняет 824/1024 под сетку 56/64 (false — оставить как есть)
    };
    "orca-ide".generate = {
      foreground = "${agents.orca}/share/icons/hicolor/256x256/apps/orca-ide.png";
      mode = "badge"; # "auto" | "badge" | "crop"
      background = "dark"; # "auto" | "dark" | "light" | "#RRGGBB" | [ "#TOP" "#BOTTOM" ]
      scale = 0.72;
    };
    "my-tool".generate = {
      text = "MT";
      background = [ "#6366F1" "#4338CA" ];
    };
  };
};
```

Утилиты CLI:
- Получить готовый Nix-сниппет с `hash` для любой ссылки или ID с `macosicons.com`: `nix run github:MelonHell/NixSequoia#fetch-macosicon -- https://macosicons.com/icon/modrinth-H1OizYjA9A`
- Локально потестировать генератор: `nix run github:MelonHell/NixSequoia#make-icon -- --foreground logo.png --bg dark --style tahoe -o preview.png`

### Возможности оболочки

- **Верхняя панель и Пункт управления**: глобальное меню активного окна, настраиваемый трей (`trayHidden`/`trayOrder` в `~/.config/sequoia-shell/config.json`, правый клик по кнопке переполнения или `Shift+ПКМ` по значку), индикатор режима «Не беспокоить» в часах (средний клик переключает DND), выбор длительности DND, расширенный медиаплеер (обложка, перемотка, переключение плееров), Night Light, режимы питания (`power-profiles-daemon`), подсветка клавиатуры, календарь с выбором дат.
- **Док**: автоскрытие и обход окон, масштабирование, моментальные подсказки для неактивных элементов, прямое превью окон при наведении для запущенных приложений, клик по активному окну сворачивает его, визуальный индикатор перетаскивания, закрепление папок и `.desktop` через Drag-and-Drop, настройка `recentCount` в `config.json`.
- **Уведомления**: нативные баннеры и центр уведомлений, встроенные ответы, превью изображений, выделение критических уведомлений, быстрое отключение уведомлений по приложениям.
- **Spotlight**: поиск приложений, окон, файлов, системных команд и модулей KCM с автопереключением раскладки (RU/EN), фильтр по категориям приложений, история буфера обмена (Klipper, `qs ipc ... call spotlight toggleClipboard`), «Показать в Dolphin» (`Shift+Enter` или ПКМ).
- **OSD и сеанс**: собственный OSD (громкость, микрофон, яркость экрана и клавиатуры, раскладка), экраны SDDM, блокировки, заставки и выхода из сеанса (`Logout.qml`).

## Где вносить изменения

- Палитра, шрифты и размеры общие для QuickShell и нативных тем. [Appearance.mjs](quickshell/design/Appearance.mjs)
- Общие элементы интерфейса экспортирует [qs.design](quickshell/design/qmldir). Панели и окна связывают их с действиями в [modules/](quickshell/modules/) (`bar` — окно панели и меню, `controlcenter` — пункт управления и его страницы, `statusitems` — трей, часы, захват, файловые операции, накопители, звук; `bar` использует остальные, `statusitems` — `controlcenter`, обратно не импортируют; `dock` — док и его попапы, `notifications` — баннеры и центр, `spotlight` — каталог и поиск, `desktop` — меню рабочего стола, которое загружает plasmashell без Quickshell), состоянием устройств и окон владеют [services/](quickshell/services/). Долгоживущая служба — `pragma Singleton` в `services/`, без копий на экран, и не знает про `I18n`: тексты формирует UI по кодам службы. Помощники D-Bus находятся в [helpers/](helpers/). Настройки оболочки пишет один синглтон [ShellPreferences](quickshell/settings/ShellPreferences.qml): `~/.config/sequoia-shell/config.json` (язык, размер значков, видимость, увеличение, вид стопки) и `~/.local/state/sequoia-shell/dock.json` (закрепления, порядок, история, папки).
- Ядро UI kit — файлы из [core.list](quickshell/design/core.list): им нужны только QtQuick, QtQuick.Controls.Basic, QtQuick.Layouts и QtQuick.Shapes, без Quickshell, `qs.*` и `Sequoia.*` (проверка `kit core` ловит любой другой импорт). Экран блокировки, SDDM и заставка загружают ядро из каталога сеанса (`sessionArtwork` копирует его целиком), поэтому проверки `kit core`, `session-qml` и `qml-lint` в `nix flake check` падают, если ядро не загружается без Plasma-окружения; `session-qml` падает и на `TypeError`/`ReferenceError` в журнале загрузки, а `session-roots` загружает корни блокировки (`MainBlock`) и SDDM (`Main`) с настоящими модулями Plasma и падает на любой `TypeError`/`ReferenceError`, которого нет в `checks/fixtures/session-roots-context.txt` (там ошибки обращений к контексту greeter: `authenticator`, `sddm`, `userModel`). `LockScreenUi` не загружается вне `kscreenlocker_greet` (тип `ScreenLocker.ActiveScreenMonitor` регистрирует сама программа). Что нужно Quickshell или нативному плагину (`GlassSurface`, `ShellWindow`, `ShellMenu`, `PopupSurface`), остаётся слоем оболочки в `qs.design` и в ядро не входит.
- Исходники тем, плагины и патчи KDE лежат в [packages/](packages/). Их устанавливают [модули NixOS](nixos/), пользовательское оформление применяют [модули Home Manager](home/).
- GTK3 и GTK4 используют [CSS Sequoia](packages/sequoia-gtk/) поверх стандартных стилей GTK. Кнопки окон GTK, KWin и Firefox берут рисунки из [одного источника](packages/window-buttons/). Системный набор значков — оверлей-тема `Sequoia-Icons` поверх `WhiteSur` (или `MacTahoe` при `sequoia.icons.style = "tahoe"`).
- [Firefox](apps/firefox/) получает оформление для всех профилей при сборке. Оно действует в тёмном режиме системной темы и во встроенной тёмной теме. [AyuGram](apps/telegram/) использует ту же палитру; её тему ставит `sequoia.apps.telegram.enable = true` (по умолчанию выключено).

### Цветовые роли

Тема Dark использует значения из исследования macOS 15 Sequoia для тёмного режима, синего акцента и обычной контрастности. Базовые цвета AppKit и прозрачность подписей взяты из более ранних замеров. Поверхности вроде сайдбара, меню и панели инструментов заданы нейтральными приближениями. У размытых поверхностей QuickShell итоговый цвет зависит от фона. [Роли NSColor](https://developer.apple.com/documentation/appkit/ui-element-colors) · [Материалы macOS](https://developer.apple.com/design/human-interface-guidelines/materials)

| Группа | Назначение |
| --- | --- |
| `palette.system` | Системные цвета, включая синий для информационных элементов и красный для ошибок. |
| `palette.surface` | Заливки по назначению, включая контент, окно, сайдбар, панель инструментов и меню. |
| `palette.text` | Уровни подписей, подсказки полей, текст документов и ссылки. |
| `palette.control` | Акцент элементов управления и фокуса. Для синей заливки под белым текстом есть более тёмный `accentFill`. |
| `palette.selection` | Активное и неактивное выделение элементов, выделение текста и цвет выделенного текста. |
| `palette.state` | Разделители, обводки и полупрозрачные слои для наведения и нажатия. |

Выбирайте токен по назначению элемента. Например, одна роль `text.link` задаёт цвет ссылок в GTK, KDE и приложениях. Полупрозрачные цвета хранятся в формате Qt `#AARRGGBB`. При сборке тем `appearance.nix` переводит их в нужный формат или рассчитывает непрозрачный цвет на заданной поверхности. Параметры размытия и полупрозрачных панелей оболочки лежат в `materials`.

Тема Firefox ставит горизонтальные вкладки и кнопки окна в верхний ряд. Активная вкладка соединяется с панелью навигации, ниже идут закладки. У адресной строки скруглённая заливка без обводки. Ширину вкладок ограничивает Firefox, вертикальные вкладки используют штатную компоновку.

Включите `sequoia.apps.telegram.enable` для установки темы AyuGram. В клиенте один раз откройте **Настройки → Настройки чатов → Фон чата → Выбрать файл**, укажите `/run/current-system/sw/share/themes/Sequoia.tdesktop-theme` и подтвердите применение. После обновления конфигурации клиент перечитает файл при следующем запуске.

### Проверки

`nix flake check` запускает:

- `quickshell` — ядро kit (`checks/check-kit-core.py`), ratchet литералов и зависимостей (`checks/shell-ratchet.json`, `check-shell-resources.py`), переводы, граф захвата, миграция настроек, байткод QML;
- `plasma-qml`, `session-qml`, `session-roots`, `qml-lint` — загрузка QML блокировки, SDDM и сплэша;
- `plasmashell-imports` — меню рабочего стола не импортирует типы, которых нет в plasmashell;
- `wayland-integration` — ВМ с двумя выходами (`checks/wayland-integration.py`): вход, юнит `sequoia-shell`, док, Spotlight, настройки;
- `telegram-theme` — тема AyuGram.

Юнит оболочки называется `sequoia-shell`, дерево QML лежит в `/etc/xdg/quickshell/sequoia-shell`.

Для интерактивного превью с горячей перезагрузкой запустите `SHARED_DIR="$PWD" nix run .#plasma-preview`. Для снимков экрана блокировки на обоих выходах запустите `nix run .#plasma-preview-shot -- /tmp/sequoia-shots run lock shot lockscreen`. Шаги `key`, `move` и `click` вводят клавиши и мышь (см. [REFERENCES.md](REFERENCES.md)). [Команды превью и референсы](REFERENCES.md) · [План оболочки](SHELL-ROADMAP.md)