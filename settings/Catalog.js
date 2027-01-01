// [key, Russian, English, choices in schema order, unit]
const tabs = [
  ["󰏘","Внешний вид","Appearance"],["󰍹","Рабочие столы","Workspaces"],
  ["󰀻","Иконки","Icons"],["󰖲","Карточки окон","Window cards"],
  ["󰍽","Управление","Controls"],["󰓅","Анимации","Motion"],["󰍺","Мониторы","Monitors"],
  ["󰆓","Мои пресеты","My presets"],["󰍉","Поиск","Search"],["󰚑","Что нового","What's new"],["󰋽","О плагине","About"],
  ["󰋜","Обзор","Overview"],["󰋖","Справка","Help"],["󰋚","История","History"],["󰒓","Приложения","Applications"]
]
const navigation=[11,8,0,1,2,3,4,5,6,14,7,13,12,9,10]
const sections = [
 [
  ["style","Стиль","Style","Классика|Минимал|Мягкий|Контур|Компактный|Единый|Номера|Иконки","Classic|Minimal|Soft|Outline|Compact|Connected|Numbers|Icons"],
  ["height","Высота капсулы","Capsule height"],["fontSize","Размер номера","Number size"],
  ["gap","Между столами","Workspace gap"],["padding","Внутри капсулы","Inner padding"],
  ["radius","Скругление","Roundness","%"],["border","Толщина контура","Border width"],
  ["opacity","Непрозрачность фона","Fill opacity","%"],["hoverScale","Иконка при наведении","Icon hover scale","%"],
  ["colors","Палитра","Palette","Системная|Свой акцент|Свои цвета","System|Custom accent|Custom colors"],
  ["accent","Активный стол","Active workspace"],["surface","Занятый стол","Occupied workspace"],
  ["emptyColor","Пустой номер","Empty label"],["textColor","Цвет номера","Number color"],
  ["hoverColor","Наведение","Hover tint"],["urgentColor","Срочное окно","Urgent window"],
  ["paper","Подложка иконки","Icon backdrop"],["dropColor","Цель переноса","Drop target"],
  ["card","Фон карточки","Card background"],["cardBorder","Рамка карточки","Card border"]
 ],
 [
  ["display","Отображение","Display","Стандарт|Динамически|Фиксировано","Standard|Dynamic|Fixed"],
  ["count","Постоянные номера","Persistent slots",""],["spare","Свободный стол","Extra free slot"],
  ["empty","Пустые столы","Empty slots","Приглушить|Показать|Скрыть","Dim|Show|Hide"],
  ["ten","Показывать 10 вместо 0","Use 10 instead of 0"],
  ["numbers","Номера","Numbers","Всегда|Активный и пустые|Только пустые","Always|Active and empty|Empty only"],
  ["fixedWidth","Одинаковая ширина","Equal widths"],["maxWidth","Лимит ширины · 0 = авто","Width cap · 0 = auto","%"]
 ],
 [
  ["icons","Где показывать","Show icons","Все столы|Активный|Нигде","All workspaces|Active only|Nowhere"],
  ["iconSize","Размер иконок","Icon size"],["iconGap","Между иконками","Icon gap"],
  ["maxIcons","Иконок на столе","Icons per workspace",""],["group","Группировать окна","Group windows"],
  ["sort","Порядок иконок","Icon order","Стабильный|По открытию|По алфавиту|По расположению|Вручную","Stable|Opening order|Alphabetical|Position|Manual"],
  ["appCount","Число окон на иконке","Count on icon"],["overflow","Счётчик +N","Show +N"],
  ["activeFirst","Приоритет активного окна","Prioritize active window"]
 ],
 [
  ["hoverMenu","Открывать при наведении","Open on hover"],
  ["enterDelay","Задержка открытия","Open delay","ms"],["leaveDelay","Задержка закрытия","Close delay","ms"],
  ["cardStyle","Стиль карточки","Card style","Классика|Компактный|Подробный|Сетка|Карта","Classic|Compact|Detailed|Grid|Map"],
  ["cardWidth","Ширина","Width"],["cardRows","Видимых строк","Visible rows",""],["cardIcon","Размер иконок","Icon size"],
  ["showNumber","Номер стола","Workspace number"],["showMap","Карта окон","Window map"],
  ["showTools","Быстрые действия","Quick actions"],["showHints","Подсказки управления","Gesture hints"],
  ["groupMenu","Группировать приложения","Group by app"],["showLayout","Режим расположения","Workspace layout"],
  ["showCount","Количество окон","Window count"],["highlight","Подсветка текущего","Highlight current"],
  ["privacy","Приватность","Privacy","Обычная|Без заголовков|Без приложений|Выборочная|Только номера","Normal|Hide titles|Hide apps|Selective|Numbers only"],
  ["privateTitles","Всегда скрывать заголовки","Always hide titles"],["closeButton","Разрешить закрытие окон","Allow closing windows"]
 ],
 [
  ["numberClick","ЛКМ по номеру","Click number","Перейти|Карточка|Ничего","Switch|Window card|Nothing"],
  ["activeClick","ЛКМ по активному номеру","Click current number","Сменить режим|Карточка|Ничего","Cycle layout|Window card|Nothing"],
  ["iconClick","ЛКМ по иконке","Click icon","Перебор окон|Фокус|Карточка|Ничего","Cycle|Focus|Window card|Nothing"],
  ["rightClick","Правая кнопка","Right click","Карточка|Настройки|Ничего|Действия|Профили|Поиск окон","Window card|Settings|Nothing|Actions|Profiles|Find windows"],
  ["middleMove","Средняя кнопка · перенос","Middle-click move"],["dragWindows","Перенос правой кнопкой","Right-drag windows"],
  ["threshold","Порог перетаскивания","Drag threshold"],["dragPreview","Миниатюра при переносе","Drag preview"],
  ["scroll","Колёсико · столы","Scroll workspaces"],["shiftWheel","Shift + колёсико · окна","Shift + scroll windows"],
  ["invert","Обратная прокрутка","Reverse scrolling"],["sensitivity","Чувствительность","Sensitivity","%"]
 ],
 [
  ["motion","Режим","Motion","Системный|Плавный|Быстрый|Экономичный|Выключены|Свой","System|Smooth|Fast|Eco|Off|Custom"],
  ["themeMs","Переход темы","Theme transition","ms"],["showMs","Появление иконок","Icon entrance","ms"],
  ["hideMs","Исчезновение иконок","Icon exit","ms"],["switchMs","Переключение столов","Workspace switch","ms"],
  ["hoverMs","Наведение","Hover","ms"],["moveMs","Перенос","Move","ms"]
 ], [], [], [], [], [["autoCheck","Проверять GitHub при открытии","Check GitHub on open"],
  ["hints","Подсказки","Hints","Краткие|Подробные|Выключены","Brief|Detailed|Off"],
  ["rememberPage","Открывать последний раздел","Remember last page"]]
]
const fields=[].concat(...sections)
const groups={
  style:["Оформление","Appearance"],height:["Геометрия","Geometry"],radius:["Поверхность","Surface"],colors:["Цвета","Colors"],
  display:["Видимые столы","Visible workspaces"],ten:["Нумерация и ширина","Labels and width"],
  icons:["Размер и расположение","Size and placement"],group:["Группировка","Grouping"],
  hoverMenu:["Открытие","Opening"],cardStyle:["Содержимое","Contents"],privacy:["Приватность и действия","Privacy and actions"],
  numberClick:["Нажатия","Clicks"],dragWindows:["Перенос","Moving"],scroll:["Прокрутка","Scrolling"],
  motion:["Переходы","Transitions"],autoCheck:["Параметры редактора","Editor preferences"]
}
const keywords={
  motion:"тормозит лаги скорость плавность экономия slow lag battery performance speed",
  iconSize:"маленькие иконки крупные размер масштаб small icons bigger scale",
  privateTitles:"скрыть окна заголовок стрим экран запись hide windows streaming presentation privacy",
  gap:"зазор отступ пробел spacing space",iconGap:"зазор отступ spacing",
  style:"ноутбук компактный минимализм laptop compact minimal",
  accent:"цвет активного акцент tint active color",
  display:"пустые скрыть номера динамические dynamic empty",
  group:"объединить одинаковые приложения repeat merge",
  enterDelay:"время задержка наведение hover time",
  dragWindows:"мышь перенос mouse drag",numberClick:"мышь клик кнопка mouse click",
  shiftWheel:"мышь колесо mouse wheel",sensitivity:"тачпад touchpad"
}
function search(q) {
  const parts=q.trim().toLowerCase().split(/\s+/)
  return fields.filter(r=>{
    const text=(r.join(" ")+" "+(keywords[r[0]]||"")).toLowerCase()
    return parts.every(p=>text.includes(p))
  })
}
function rows(keys) { return keys.map(k=>fields.find(s=>s[0]===k)).filter(Boolean) }
const help={
  style:["Меняет форму и содержимое капсул. Наведите на вариант, чтобы примерить его.","Changes capsule shape and content. Hover over a style to preview it."],
  height:["Чем выше капсула, тем больше места для иконки. Предел — высота панели.","A taller capsule fits larger icons up to bar height."],
  iconSize:["Высота капсулы ограничивает размер. Нажмите число для точного ввода.","Capsule height limits the actual size. Click the number for precise input."],
  gap:["Свободное место между соседними столами. Уменьшается при нехватке ширины.","Space between workspaces. Shrinks when space runs out."],
  iconGap:["Расстояние между приложениями внутри одного стола.","Space between apps on the same workspace."],
  padding:["Меняет поля по краям капсулы и место вокруг номера.","Adjusts space around the number and at the capsule edges."],
  maxIcons:["Лимит на один стол. Счётчик +N занимает отдельное место.","Per-workspace limit. The +N counter uses an extra slot."],
  maxWidth:["Доля экрана в процентах. Ноль — автоматически. Первыми исчезают иконки.","Percent of screen width. Zero means automatic. Icons shrink away first."],
  group:["Три окна браузера займут одно место. Все окна останутся в карточке.","Three browser windows share one icon. The card still lists every window."],
  appCount:["Показывает число окон на иконке группы, например ×3.","Show the number of windows per group, e.g. ×3."],
  display:["Динамический режим оставляет активный, занятые и при желании один свободный стол.","Dynamic mode keeps the current and occupied slots plus an optional free slot."],
  spare:["Добавляет первый свободный номер для перехода или переноса.","Adds the first free slot for switching or moving."],
  privateTitles:["Скрывает заголовки в карточке и поиске, отключает копирование.","Hides titles in cards and search and disables copying."],
  closeButton:["Добавляет действие «Закрыть» в меню строки. Закрытие окна нельзя отменить здесь.","Adds Close to row actions. Closing a window cannot be undone here."],
  hoverMenu:["Если выключить, карточка по-прежнему доступна назначенной кнопкой.","When off, the assigned mouse action still opens the card."],
  threshold:["Сколько нужно пройти с зажатой ПКМ, чтобы начать перенос.","Pointer travel with right button held before dragging begins."],
  motion:["Системное отключение анимации важнее этого режима. Ctrl + P повторит переход.","System reduced motion takes precedence. Ctrl + P replays the transition."],
  autoCheck:["Проверяет стабильный релиз при открытии, максимум раз в сутки.","Check the stable release when opening settings, at most once daily."],
  overflow:["+N показывает число скрытых значков. Нажмите для просмотра окон.","+N counts hidden icons. Click to see all windows."],
  fixedWidth:["Резервирует одинаковое место под иконки на каждом столе.","Reserve the same number of icon slots on every workspace."],
  activeFirst:["При нехватке места оставляет значок активного приложения.","Keep the focused app visible when space is limited."],
  colors:["Системная палитра следует Omarchy. Свои цвета заменяют только выбранные роли.","System follows Omarchy. Custom colors replace only the roles you edit."]
}
const presets = [
 ["Original","Как в 2.1.3","As in 2.1.3",{}],
 ["Balanced","Мягкие цвета и компактные отступы","Soft colors, tighter spacing",{style:"soft",gap:4,radius:70}],
 ["Minimal","Только нужные столы","Occupied workspaces first",{style:"minimal",display:"dynamic",hoverMenu:false}],
 ["Developer","Больше иконок и подробные карточки","More icons and detailed cards",{maxIcons:5,appCount:true,cardRows:10,cardWidth:386,activeFirst:true}],
 ["Laptop","Экономия места на панели","Save bar space",{style:"compact",maxIcons:2,display:"dynamic",gap:2,iconSize:12,padding:3}],
 ["Gaming","Без случайных переключений","Avoid accidental switches",{style:"numbers",motion:"eco",hoverMenu:false,scroll:false,shiftWheel:false,middleMove:false,activeClick:"none",dragWindows:false}],
 ["Presentation","Без заголовков и всплытия при наведении","Hide titles and suppress hover",{privateTitles:true,hoverMenu:false,style:"outline",icons:"active"}],
 ["Accessibility","Крупные элементы и спокойные переходы","Larger controls and reduced motion",{iconSize:18,height:24,fontSize:15,cardIcon:30,cardWidth:380,gap:8,padding:8,motion:"off",empty:"show"}]
]
function visible(k,o) {
  if (k === "accent") return o.colors !== "system"
  if (sections[0].slice(11).some(r=>r[0]===k)) return o.colors === "custom"
  if (k.endsWith("Ms")) return o.motion === "custom"
  if (k === "count") return o.display !== "dynamic" && o.empty !== "hide"
  if (k === "spare") return o.display === "dynamic"
  return true
}
