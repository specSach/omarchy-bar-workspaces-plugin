# История изменений · Release notes

## 4.0.2

- Удалён встроенный установщик обновлений. Вместо него в разделе «Что нового» появилась ссылка на Marketplace. Обновления устанавливаются средствами Omarchy.
- Проверка GitHub читает только данные о релизах. Сохранились локальная история, кеш и настройка автоматической проверки.

**English:** Removed the self-updater and its shell restart path. Open the Marketplace listing from **What's new** and use Omarchy to update. GitHub checks are informational only. Local notes, offline history and the automatic check preference are preserved.

## 4.0.1

- Значок сохраняет точку захвата. После отпускания ПКМ он движется к итоговой позиции, когда Hyprland подтверждает перенос.
- В динамическом режиме освободившийся стол плавно сворачивается. При сортировке по позиции оставшиеся иконки сдвигаются вместе с ним.
- Быстрое подтверждение переноса больше не запускает второй перелёт. В учебном примере значок теперь следует за курсором.

**English:** Dragging preserves the grab point and lands on the final slot after Hyprland confirms the move. Empty dynamic workspaces collapse smoothly, neighboring icons keep their places during removal, and a quick drop no longer starts a second flight. The interactive guide uses the same drag behavior.

## 4.0.0

- **Основной режим** — семь параметров на одном экране, галерея из восьми стилей и интерактивный пример. Кнопки «Переход», «Открыть» и «Перенос» используют учебные окна.
- **Расширенный режим** — шесть разделов вместо длинного списка. Зависимые параметры появляются по мере необходимости. Переключение режимов не применяет пресет и не отключает правила.
- **Пустые столы** — точки и штрихи с номером при наведении. Активный стол сохраняет номер. Оба варианта включаются по желанию.
- **Flow** — скользящая подсветка, перелёт значка и короткая реакция на фокус. Для спокойных переходов есть Subtle. Отключение анимации в Omarchy имеет приоритет.
- **Совместимость** — файл 3.3.0 читается без перезаписи, явные параметры анимации сохранены. Если после редактирования захочешь вернуться к 3.3.0, восстанови также предыдущий JSON.

**English:** Simple brings seven everyday settings together. Advanced groups all controls into six sections. Preview eight styles, try switching and moving sample windows, reveal empty workspace numbers on hover, and choose Flow or Subtle motion. Existing settings and shortcuts carry over. When downgrading after editing, restore your previous JSON as well.

## 3.3.0

- **Обзор и справка.** Избранные параметры, примеры на `F1`, поиск по смыслу, подсказки с пояснением зависимостей, сравнение профилей и до 20 точек восстановления. Добавлены палитра HSV/RGB/HEX и поиск системных иконок.
- **Окна.** `Alt + ПКМ` открывает действия со столом. Поиск по всем мониторам, перенос и обмен с подтверждением, отмена переноса, выбор раскладки. Списки, сетка, карта по координатам окон и пять режимов приватности.
- **Приложения.** Закреплённые значки запуска, размещение новых окон с исключениями, сценарии из открытых приложений и автоматический выбор профиля. Эти функции требуют настройки.
- **Обновление с 3.0.0.** Конфигурация читается без преобразования файла. Перед откатом после редактирования в 3.3.0 верни также сохранённый JSON: предыдущая версия не знает новых параметров.

**English:** Overview, favorites, a hands-on guide, contextual search, a color picker and up to 20 recovery points. Alt + right-click opens workspace actions with global search, guarded bulk moves, swaps and undo. Grid and map views, privacy levels, pinned apps, opt-in placement, workflows and automatic profiles are included. Existing 3.0.0 settings load directly. If you downgrade after editing, restore your earlier JSON as well.

## 3.0.0

- **Настройки** — Shift + ПКМ по номеру. Предпросмотр, 8 стилей, свои цвета, размеры и анимации, поиск и отмена изменений.
- **Профили** — 8 готовых вариантов, сохранение своих, импорт и экспорт, назначения для мониторов.
- **Окна** — правила иконок, поиск в длинных списках, приватность, перенос, копирование заголовка и опциональное закрытие.
- **Обновления** — история на двух языках, проверка стабильных релизов при открытии настроек и локальные резервные копии.

**English:** Shift + right-click a workspace number for live previews, styles, colors, gesture remapping and motion controls. Save profiles per monitor, customize app icons and manage windows from their cards. Read cached release notes and check for stable updates on demand.

## 2.1.3

Карточка показывает режим стола под указателем. / Cards show the hovered workspace's own layout.

## 2.1.0

Плавная смена тем и загрузка карточек по требованию. / Smoother theme changes and lazy window cards.

## 2.0.0

Группировка приложений, выбор окон и перенос. / Grouping, window selection and moves.
