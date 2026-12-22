-- Header and Footer plugin for Xournal++ 1.3.x
-- Placeholders: {page} {pages} {date} {longdate} {time} {filename}

local LAYER = "Header and Footer"

function initUi()
  app.registerUi({ menu = "Header and Footer...", callback = "openSettings" })
  app.registerUi({ menu = "Save with header and footer", callback = "saveWithHeaderFooter",
                   accelerator = "<Control><Alt>s", toolbarId = "HEADER_FOOTER_SAVE",
                   iconName = "xopp-document-save" })
end

local function message(text)
  app.openDialog(text, { "OK" }, "")
end

---------------------------------------------------------------- settings window

local SLOTS = {
  { key = "headerLeft", h = "left", v = "top" },
  { key = "headerCentre", h = "centre", v = "top" },
  { key = "headerRight", h = "right", v = "top" },
  { key = "footerLeft", h = "left", v = "bottom" },
  { key = "footerCentre", h = "centre", v = "bottom" },
  { key = "footerRight", h = "right", v = "bottom" },
}

local function readSettings(path)
  local s = {}
  local file = io.open(path, "r")
  if not file then return s end
  for line in file:lines() do
    local key, value = line:match("^(%w+)=(.-)\r?$")
    if key then s[key] = value end
  end
  file:close()
  return s
end

-- Turns the window's settings into a list of text boxes to place
local function buildTemplate(s)
  local name = s.font or "Arial"
  if s.bold == "1" then name = name .. " Bold" end
  if s.italic == "1" then name = name .. " Italic" end
  local mm = 72 / 25.4
  local side = (tonumber(s.marginSide) or 15) * mm
  local edge = (tonumber(s.marginEdge) or 10) * mm

  local template = {}
  for _, slot in ipairs(SLOTS) do
    local text = s[slot.key]
    if text and text ~= "" then
      template[#template + 1] = {
        text = text, font = name, size = tonumber(s.size) or 10,
        color = tonumber(s.color) or 0, h = slot.h, v = slot.v,
        dx = slot.h == "centre" and 0 or side, dy = edge,
      }
    end
  end
  return template
end

---------------------------------------------------------------- layers

local function findLayer(pageNr)
  local layers = app.getDocumentStructure().pages[pageNr].layers
  for i = #layers, 1, -1 do
    if layers[i].name == LAYER then return i end
  end
end

local function layerCount(pageNr)
  return #app.getDocumentStructure().pages[pageNr].layers
end

local function deleteLayer(layerNr)
  app.setCurrentLayer(layerNr, false)
  app.activateAction("layer-delete")
end

local function newTopLayer(pageNr)
  app.setCurrentLayer(layerCount(pageNr), false)
  app.activateAction("layer-new-above-current")
end

-- Removes our layer from the current page. Returns the layer the user was on.
local function removeFromPage(pageNr)
  local current = app.getDocumentStructure().pages[pageNr].currentLayer
  local found = findLayer(pageNr)
  while found do
    deleteLayer(found)
    if current >= found then current = current - 1 end
    found = findLayer(pageNr)
  end
  return math.max(1, math.min(current, layerCount(pageNr)))
end

---------------------------------------------------------------- apply

local function fill(text, values)
  return (text:gsub("{(%a+)}", function(key) return values[key:lower()] end))
end

local function makeText(item, str, x, y)
  return { text = str, font = { name = item.font, size = item.size },
           color = item.color, x = x, y = y }
end

-- Draws once on a throwaway layer to learn how big each filled-in box is
local function measure(pageNr, template, strings)
  newTopLayer(pageNr)
  local temp = layerCount(pageNr)
  local texts = {}
  for i, item in ipairs(template) do
    texts[i] = makeText(item, strings[i], 0, 0)
  end
  app.addTexts({ texts = texts, allowUndoRedoAction = "none" })
  local sizes = app.getTexts("layer")
  deleteLayer(temp)
  return sizes
end

local function applyToPage(pageNr, template, values, width, height)
  local strings = {}
  for i, item in ipairs(template) do
    strings[i] = fill(item.text, values)
  end

  local sizes = measure(pageNr, template, strings)
  local texts = {}
  for i, item in ipairs(template) do
    local w, h = sizes[i].width, sizes[i].height
    local x = item.dx
    if item.h == "right" then
      x = width - item.dx - w
    elseif item.h == "centre" then
      x = width / 2 + item.dx - w / 2
    end
    local y = item.dy
    if item.v == "bottom" then y = height - item.dy - h end
    texts[i] = makeText(item, strings[i], x, y)
  end

  newTopLayer(pageNr)
  app.setCurrentLayerName(LAYER)
  app.addTexts({ texts = texts })
end

local function forEachPage(work)
  local doc = app.getDocumentStructure()
  for pageNr = 1, #doc.pages do
    app.setCurrentPage(pageNr)
    local back = removeFromPage(pageNr)
    work(pageNr, doc)
    app.setCurrentLayer(back, false)
    app.refreshPage()
  end
  app.setCurrentPage(doc.currentPage)
end

local function apply(template, firstPage, quiet)
  local now = os.date("*t")
  local name = app.getDocumentStructure().xoppFilename:match("([^/\\]*)$")
  name = name:gsub("%.xopp$", "")
  if name == "" then name = "Untitled" end

  forEachPage(function(pageNr, doc)
    if pageNr < firstPage then return end
    local page = doc.pages[pageNr]
    applyToPage(pageNr, template, {
      page = tostring(pageNr),
      pages = tostring(#doc.pages),
      date = os.date("%d/%m/%Y"),
      longdate = now.day .. " " .. os.date("%B %Y"),
      time = os.date("%H:%M"),
      filename = name,
    }, page.pageWidth, page.pageHeight)
  end)

  if not quiet then message("Headers and footers applied.") end
end

local function removeAll()
  forEachPage(function() end)
  message("Headers and footers removed.")
end

function openSettings()
  local sep = package.config:sub(1, 1)
  local pluginDir = debug.getinfo(1, "S").source:sub(2):match("^(.*)[/\\]")
  local settingsFile = app.getFolder("config") .. sep .. "settings.txt"

  -- Clear the previous choice, so a failed window never re-applies anything
  local old = readSettings(settingsFile)
  if old.action then
    local lines = {}
    for key, value in pairs(old) do
      if key ~= "action" then lines[#lines + 1] = key .. "=" .. value end
    end
    local file = io.open(settingsFile, "w")
    if file then
      file:write(table.concat(lines, "\n"))
      file:close()
    end
  end

  local ok = os.execute(string.format(
    'powershell -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File "%s" "%s"',
    pluginDir .. sep .. "dialog.ps1", settingsFile))
  if not ok then
    message("The settings window could not be opened. Check that dialog.ps1 is in the plugin folder.")
    return
  end

  local s = readSettings(settingsFile)
  if s.action == "apply" then
    local template = buildTemplate(s)
    if #template == 0 then
      removeAll()
    else
      apply(template, s.skipFirst == "1" and 2 or 1)
    end
  elseif s.action == "remove" then
    removeAll()
  end
end

-- Refreshes the headers and footers with the last settings, then saves, without a popup
function saveWithHeaderFooter()
  local s = readSettings(app.getFolder("config") .. package.config:sub(1, 1) .. "settings.txt")
  -- Nothing set up yet: use the default, a page number in the footer
  if not s.font then s = { footerCentre = "{page}" } end
  local template = buildTemplate(s)
  if #template > 0 then
    apply(template, s.skipFirst == "1" and 2 or 1, true)
  end
  app.activateAction("save")
end
