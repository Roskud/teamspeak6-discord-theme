<div align="center">

<img src="assets/banner.jpg" alt="Discord Classic Dark — тема для TeamSpeak 6" width="920"/>

# Discord Classic Dark — TeamSpeak 6

**Полная визуальная и эргономическая адаптация TeamSpeak 6 в стиле Discord Desktop**  
2 темы — классическая тёмная и чёрная · 32 векторные иконки · Установка в 1 команду

[![Русский](https://img.shields.io/badge/Язык-Русский-5865F2?style=flat-square)](README.md)
[![English](https://img.shields.io/badge/Language-English-2f3136?style=flat-square)](README.en.md)
![TeamSpeak 6](https://img.shields.io/badge/TeamSpeak-6-1f6feb?style=flat-square)
![Version](https://img.shields.io/badge/version-3.0.0-43b581?style=flat-square)
[![License: MIT](https://img.shields.io/badge/License-MIT-4f545c?style=flat-square)](LICENSE)

</div>

---

## Быстрая установка в 1 команду (Windows PowerShell)

Откройте **PowerShell** и выполните команду — интерактивный установщик сам скачает последнюю версию, предложит выбрать тему (`[1]` Discord Dark, `[2]` Discord Black, `[F]` только скопировать файлы, `[U]` удалить), установит расширение в `%APPDATA%\TeamSpeak` (с однократной резервной копией `settings.db.bak`) и при желании перезапустит TeamSpeak 6:

```powershell
irm https://raw.githubusercontent.com/Roskud/teamspeak6-discord-theme/main/install.ps1 | iex
```

> [!TIP]
> **Установка конкретной темы без меню** (например, чёрной, с автоперезапуском):
> ```powershell
> $s = irm https://raw.githubusercontent.com/Roskud/teamspeak6-discord-theme/main/install.ps1
> & ([ScriptBlock]::Create($s)) -Theme Black -AutoRestart
> ```

---

## Две темы (устанавливаются обе)

Переключаться можно в любой момент прямо в клиенте: **Settings → Appearance → Theme**. Обе темы собираются из одних и тех же стилей и отличаются только палитрой, поэтому раскладка, иконки и поведение у них полностью одинаковые.

### Discord Dark

Классический тёмно-серый Discord: `#202225` / `#2f3136` / `#36393f` — привычный вид один в один.

<img src="assets/preview-dark.png" alt="Discord Dark" width="920"/>

### Discord Black

Чёрная тема «как в пещере»: фон от `#000000` до `#0d0d0f`, приглушённый текст, панели разделены тонкими линиями. Для тёмной комнаты и OLED-экранов — минимум света от интерфейса.

<img src="assets/preview-black.png" alt="Discord Black" width="920"/>

### Палитры

<img src="assets/palettes.png" alt="Палитры Discord Dark и Discord Black" width="920"/>

> [!NOTE]
> Изображения в этом README — макеты окна, отрисованные из палитр и иконок самой темы (`src/mockup`), а не снимки клиента: в живом TeamSpeak 6 отдельные детали могут отличаться.

---

## Возможности и изменения интерфейса

- **Цветовая схема Discord Desktop** — в теме Discord Dark: `#202225` лента серверов, `#2f3136` дерево каналов, `#36393f` основное окно и чат, `#292b2f` нижняя панель профиля, `#40444b` поле ввода. В теме Discord Black те же роли занимают `#000000`, `#09090b`, `#0d0d0f`, `#050506` и `#1a1a1e`.
- **Левая панель серверов (`72px`) как в Discord**:
  - Кнопка **Домой / Быстрый переход** в стиле логотипа **Discord** (подсвечивается `#5865F2` при наведении и активации).
  - Круглые иконки серверов `48×48` (плавный скруглённый квадрат `16px` при наведении и выборе, белый левый **pill-индикатор**).
  - Кнопка отключения **`[×]`** — появляется при наведении в углу активного сервера и отключает левым кликом без лишних меню.
  - Зелёные кнопки **`+` Добавить сервер** и **Компас (Обзор сообществ)** — кнопка **`+`** работает всегда, в том числе когда вы уже подключены к голосовому серверу.
  - Закладки, контакты и чаты остаются под рукой в той же ленте.
  - Активный сервер не дублируется в списке закладок (установщик выставляет `keepActiveItemsInList = false`).
- **Перенесённый нижний User Dock (`52px`)**:
  - При открытом сервере панель профиля с аватаром, статусом (`Онлайн / Отошёл / Не беспокоить`), ником и **кнопками Микрофона, Наушников и Настроек** стоит ровно под колонкой каналов — как в Discord.
  - На главном экране и в настройках док возвращается в левую панель и не перекрывает интерфейс.
- **Чистое дерево каналов**:
  - Плоские строки каналов без картинок-баннеров, аккуратные категории и разделители (`[cspacer]` по центру, `[rspacer]` справа).
  - Зелёное кольцо говорящего (`#43b581`) вокруг круглой аватарки участника (`24×24`).
- **Плоский чат канала и поп-апы**:
  - Сообщения в стиле Discord с аватарами `40×40`, выделением упоминаний, компактной строкой ввода, стилизованными контекстными меню, настройками, видеозвонками (включая полноэкранный режим) и Quick Switcher.
- **32 кастомные векторные SVG-иконки**:
  - Объёмные иконки TeamSpeak заменены на монохромные в стиле Discord (микрофон, наушники, шестерёнка, голосовые/закрытые каналы, эмодзи, скрепка, отправка и т.д.).
  - Иконки запечены прямо внутрь `.css` через `data:image/svg+xml` — тема работает автономно, без интернета и внешних CDN.

<img src="assets/icons.png" alt="Набор из 32 иконок темы" width="920"/>

---

## Установка (все способы)

### 1. В одну команду через PowerShell (онлайн)

```powershell
irm https://raw.githubusercontent.com/Roskud/teamspeak6-discord-theme/main/install.ps1 | iex
```

### 2. Локально из репозитория

```powershell
git clone https://github.com/Roskud/teamspeak6-discord-theme.git
cd teamspeak6-discord-theme
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

Параметры `install.ps1`:

| Параметр | Описание |
|---|---|
| `-Theme <Dark\|Black>` | Установить и сразу включить выбранную тему (без интерактивного меню) |
| `-FilesOnly` | Только скопировать файлы расширения, активную тему не менять |
| `-Uninstall` | Удалить расширение `dev.custom.discord` и вернуть стандартный стиль TeamSpeak |
| `-ProfileName "<Имя>"` | Выбрать профиль в `%APPDATA%\TeamSpeak` (если профилей несколько) |
| `-AutoRestart` | Корректно закрыть TeamSpeak 6 (с сохранением WAL SQLite), установить тему и запустить снова |
| `-NoRestart` | Не закрывать и не запускать TeamSpeak 6 |
| `-SourceDir "<Путь>"` | Взять файлы расширения из указанной папки `extension` |
| `-RepoArchiveUrl "<URL>"` | Использовать альтернативную ссылку на ZIP-архив ветки |

> [!NOTE]
> Команды от версии 2.0 продолжают работать: `-Preset 1..6` устанавливает **Discord Dark** (шесть вариантов раскладки объединены в одну тему), `-Preset 7` равен `-FilesOnly`, `-Preset 8` равен `-Uninstall`.

Что именно делает `install.ps1`:
1. Берёт файлы `extension/` из локальной папки или скачивает актуальные с GitHub.
2. Аккуратно закрывает TeamSpeak 6 (через `CloseMainWindow` + чекпоинт SQLite WAL), чтобы не потерять данные профиля.
3. Копирует обе темы в `%APPDATA%\TeamSpeak\<Profile>\extensions\dev.custom.discord`.
4. Создаёт резервную копию `settings.db.bak` (один раз), включает выбранную тему и отключает дублирование активного сервера в закладках (`keepActiveItemsInList = false`). Остальные настройки TeamSpeak не изменяются.

### 3. Ручная установка

1. Скачайте репозиторий: **Code → Download ZIP** и распакуйте архив (или выполните `git clone`).
2. Полностью закройте **TeamSpeak 6** (включая значок в системном трее).
3. Скопируйте содержимое папки `extension/` (`package.json`, `discord.css`, `discord-black.css`, `preview.svg`, `preview-black.svg`) в папку расширений вашего профиля. В Windows это:
   ```text
   %APPDATA%\TeamSpeak\Default\extensions\dev.custom.discord
   ```
   *(Путь целиком: `C:\Users\<ИМЯ_ПОЛЬЗОВАТЕЛЯ>\AppData\Roaming\TeamSpeak\Default\extensions\dev.custom.discord\package.json`)*
4. Запустите **TeamSpeak 6**.
5. Откройте **Settings → Appearance → Theme** и выберите `Discord Dark` или `Discord Black`.
6. *(Рекомендуется)* В настройках клиента отключите дублирование активного сервера в закладках.

На Linux и macOS установщик `install.ps1` не работает, но ручной способ тот же: папка `extensions/dev.custom.discord` создаётся внутри папки профиля TeamSpeak.

---

## Обновление с версии 2.0

- Вместо шести вариантов (`Dark`, `Rail`, `Wide` и их версии `+ Banners`) осталась одна стандартная раскладка **Discord Dark**, и добавлена чёрная тема **Discord Black**.
- Если у вас был выбран `Discord Rail`, `Discord Wide` или вариант `+ Banners`, после обновления выберите `Discord Dark` или `Discord Black` в **Settings → Appearance → Theme** (или просто запустите установщик — он включит тему сам).
- Установщик больше не трогает настройку показа баннеров каналов.
- Прежние варианты остаются в истории репозитория (версия 2.0.0).

---

## Пересборка из исходников (для разработчиков)

Файлы в `extension/` генерируются — править нужно исходники в `src/` и пересобирать (нужен только Python 3, без зависимостей):

```powershell
python scripts/build.py          # собрать extension/
python scripts/build.py --check  # проверить, что extension/ соответствует исходникам
pwsh tests/test_installer.ps1    # проверить логику установщика (TeamSpeak не нужен; подойдёт и powershell 5.1)
```

| Путь | Что там |
|---|---|
| `src/css/*.css` | Стили, склеиваются по порядку имён файлов |
| `src/palettes/dark.css`, `black.css` | Палитры: одинаковый набор токенов `--dc-*`, разные значения |
| `src/icons/*.svg` | Иконки, встраиваются в CSS как `data:`-ссылки |
| `src/preview.svg` | Шаблон превью для списка тем |
| `src/manifest.json` | Описание расширения, версия и список тем |
| `src/mockup/` | Макет окна для картинок этого README |

В стилях нет «голых» цветов — только токены `var(--dc-...)`; при сборке вместо них подставляются значения палитры, поэтому готовый CSS не зависит от переменных и одинаков по структуре в обеих темах. Сборка сама проверяет, что палитры совпадают по набору токенов, что не осталось неиспользуемых токенов и иконок, что скобки сбалансированы и что список тем в `install.ps1` соответствует `src/manifest.json`.

Чтобы добавить третью палитру, достаточно положить `src/palettes/<имя>.css`, добавить тему в `src/manifest.json` и в `install.ps1` (таблица `$Themes` и список значений `-Theme`).

Картинки в `assets/` рисуются из тех же палитр и иконок. После изменения палитры, иконки или макета их можно перерисовать (нужны Node.js, Playwright и шрифт Inter):

```powershell
node scripts/render_assets.js
```

---

## Удаление темы

Запустите установщик и выберите `[U] Uninstall`, либо выполните в PowerShell:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Uninstall -AutoRestart
```

Удалится только папка `dev.custom.discord`; в `settings.db` выбор темы сбросится на стандартный (если была выбрана одна из тем этого расширения) и вернётся обычное поведение закладок (`keepActiveItemsInList = true`). Резервная копия `settings.db.bak` сохранится.

---

## Лицензия

Проект распространяется под лицензией [MIT](LICENSE).

Проект не связан с Discord Inc. и TeamSpeak Systems и не одобрен ими; названия и логотипы Discord и TeamSpeak принадлежат их правообладателям.
