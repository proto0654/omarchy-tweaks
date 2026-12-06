-- Scrolling: ширина активной колонки и направление ленты.
-- Ширина: скрипт включает scrolling-режим на воркспейсе, если его там нет, и
-- переключает colresize 50% <-> 100% (сам colresize на tiled-воркспейсе молча
-- ничего не делает). Скрипт ставит `install.sh --with-scrolling`.
o.bind("SUPER + ALT + W", "Scrolling: колонка 50% / 100%", "/home/proto/.local/bin/hypr-scroll-size")
o.bind("SUPER + ALT + V", "Scrolling: направление ленты", function()
  local direction = hl.get_config("scrolling.direction")
  hl.config({ scrolling = { direction = direction == "right" and "down" or "right" } })
end)
