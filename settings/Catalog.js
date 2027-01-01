// [key, Russian, English, choices in schema order, unit]
const tabs = [
  ["󰏘","Внешний вид","Appearance"],["󰍹","Рабочие столы","Workspaces"],
  ["󰀻","Иконки","Icons"],["󰖲","Карточки окон","Window cards"],
  ["󰍽","Управление","Controls"],["󰓅","Анимации","Motion"],["󰍺","Мониторы","Monitors"],
  ["󰆓","Мои пресеты","My presets"],["󰍉","Поиск","Search"],["󰚑","Что нового","What's new"],["󰋽","О плагине","About"]
]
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
  ["appCount","Число окон на иконке","Count on icon"],["overflow","Счётчик +N","Show +N"],
  ["activeFirst","Приоритет активного окна","Prioritize active window"]
 ],
 [
  ["hoverMenu","Открывать при наведении","Open on hover"],
  ["enterDelay","Задержка открытия","Open delay","ms"],["leaveDelay","Задержка закрытия","Close delay","ms"],
  ["cardWidth","Ширина","Width"],["cardRows","Видимых строк","Visible rows",""],["cardIcon","Размер иконок","Icon size"],
  ["groupMenu","Группировать приложения","Group by app"],["showLayout","Режим расположения","Workspace layout"],
  ["showCount","Количество окон","Window count"],["highlight","Подсветка текущего","Highlight current"],
  ["privateTitles","Приватность · скрыть заголовки","Privacy · hide titles"],["closeButton","Разрешить закрытие окон","Allow closing windows"]
 ],
 [
  ["numberClick","ЛКМ по номеру","Click number","Перейти|Карточка|Ничего","Switch|Window card|Nothing"],
  ["activeClick","ЛКМ по активному номеру","Click current number","Сменить режим|Карточка|Ничего","Cycle layout|Window card|Nothing"],
  ["iconClick","ЛКМ по иконке","Click icon","Перебор окон|Фокус|Карточка|Ничего","Cycle|Focus|Window card|Nothing"],
  ["rightClick","Правая кнопка","Right click","Карточка|Настройки|Ничего","Window card|Settings|Nothing"],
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
 ], [], [], [], [], [["autoCheck","Проверять GitHub при открытии","Check GitHub on open"]]
]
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
  if (k === "enterDelay") return o.hoverMenu
  if (k === "threshold") return o.dragWindows
  if (k === "appCount") return o.group
  return true
}
