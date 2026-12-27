-- A compact scoreboard, personal history and season tally, plus the existing Details! integration.
local addonName, ns = ...
local Lava = ns.Lava

local DETAILS_MIN = 172
local ICON = "Interface\\AddOns\\FloorIsLava\\media\\icon"
local frame, rows, view
local ORANGE = { 1, 0.42, 0.0 }
local GOLD = { 1, 0.74, 0.34 }
local MUTED = { 0.76, 0.72, 0.68 }
local WIDTH, BAR_W = 430, 398

local function label(parent, template, point, x, y, width, align)
  local f = parent:CreateFontString(nil, "OVERLAY", template)
  f:SetPoint(point, x, y)
  if width then f:SetWidth(width); f:SetWordWrap(false) end
  f:SetJustifyH(align or "LEFT")
  return f
end

local function tint(f, c) f:SetTextColor(c[1], c[2], c[3]) end

local function makeButton(parent, text, x, y, width, fn)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(width, 24); b:SetPoint("TOPLEFT", x, y); b:SetText(text)
  b:SetScript("OnClick", fn)
  return b
end

local function classColor(class)
  local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
  return c and c.colorStr and ("|c" .. c.colorStr) or "|cffffffff"
end

local function barColor(class, champion)
  if champion then return ORANGE end
  local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
  if c and c.r and c.g and c.b then return { c.r, c.g, c.b } end
  return { 0.64, 0.32, 0.15 }
end

local function deathText(n)
  if type(n) ~= "number" then return "—" end
  return n > 0 and ("|cffff8080" .. n .. "|r") or "0"
end

local function scaleLabel()
  return ("Scale %d%%"):format(math.floor((Lava.db.boardScale or 1) * 100 + 0.5))
end

local function build()
  frame = CreateFrame("Frame", "FloorIsLavaBoard", UIParent, "BackdropTemplate")
  frame:SetSize(WIDTH, 466)
  frame:SetPoint("CENTER")
  frame:SetFrameStrata("DIALOG")
  frame:SetClampedToScreen(true); frame:SetMovable(true); frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", function(self) if not InCombatLockdown() then self:StartMoving() end end)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
  frame:SetBackdropColor(0.07, 0.055, 0.045, 0.98)
  frame:SetBackdropBorderColor(0.52, 0.28, 0.13, 1)
  local logo = frame:CreateTexture(nil, "ARTWORK")
  logo:SetTexture(ICON); logo:SetSize(30, 30); logo:SetPoint("TOPLEFT", 16, -13)
  local title = label(frame, "GameFontNormalLarge", "TOPLEFT", 54, -13, 330)
  title:SetText("Floor is Lava"); tint(title, ORANGE)
  frame.sub = label(frame, "GameFontHighlightSmall", "TOPLEFT", 54, -34, 330)
  tint(frame.sub, MUTED)
  local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", -2, -2)
  if type(_G.UISpecialFrames) == "table" then table.insert(_G.UISpecialFrames, "FloorIsLavaBoard") end

  view = "fight"
  frame.tabs = {}
  for i, entry in ipairs({ { "fight", "Last fight" }, { "season", "Lava Lords" }, { "history", "My history" } }) do
    local key = entry[1]
    frame.tabs[key] = makeButton(frame, entry[2], 16 + (i - 1) * 134, -57, 130, function()
      view = key; ns.Refresh()
    end)
  end

  local banner = frame:CreateTexture(nil, "BACKGROUND")
  banner:SetColorTexture(0.22, 0.105, 0.035, 1); banner:SetPoint("TOPLEFT", 16, -90); banner:SetSize(BAR_W, 56)
  frame.bannerTitle = label(frame, "GameFontNormalSmall", "TOPLEFT", 24, -96, 270)
  tint(frame.bannerTitle, GOLD)
  frame.bannerName = label(frame, "GameFontHighlightLarge", "TOPLEFT", 24, -114, 250)
  frame.bannerValue = label(frame, "GameFontNormalLarge", "TOPRIGHT", -24, -112, 120, "RIGHT")
  tint(frame.bannerValue, ORANGE)
  frame.colName = label(frame, "GameFontNormalSmall", "TOPLEFT", 18, -155, 238)
  frame.colAmount = label(frame, "GameFontNormalSmall", "TOPRIGHT", -78, -155, 106, "RIGHT")
  frame.colDeaths = label(frame, "GameFontNormalSmall", "TOPRIGHT", -18, -155, 56, "RIGHT")
  for _, f in ipairs({ frame.colName, frame.colAmount, frame.colDeaths }) do tint(f, MUTED) end

  rows = {}
  for i = 1, 10 do
    local row = CreateFrame("Frame", nil, frame)
    row:SetSize(BAR_W, 22); row:SetPoint("TOPLEFT", 16, -172 - (i - 1) * 22)
    local stripe = row:CreateTexture(nil, "BACKGROUND"); stripe:SetAllPoints()
    stripe:SetColorTexture(1, 1, 1, i % 2 == 0 and 0.035 or 0.015)
    row.bar = CreateFrame("StatusBar", nil, row)
    row.bar:SetPoint("BOTTOMLEFT", 2, 1); row.bar:SetSize(BAR_W - 4, 4)
    row.bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    row.bar:SetMinMaxValues(0, 1)
    row.name = label(row, "GameFontHighlight", "TOPLEFT", 4, -1, 230)
    row.amount = label(row, "GameFontHighlight", "TOPRIGHT", -62, -1, 100, "RIGHT")
    row.deaths = label(row, "GameFontHighlightSmall", "TOPRIGHT", -2, -2, 54, "RIGHT")
    rows[i] = row
  end

  frame.note = label(frame, "GameFontHighlightSmall", "TOPLEFT", 18, -398, BAR_W)
  tint(frame.note, MUTED)
  frame.report = makeButton(frame, "Report", 16, -426, 94, function() Lava.Report() end)
  frame.quiet = makeButton(frame, "", 116, -426, 94, function() SlashCmdList.FLOORISLAVA("quiet") end)
  frame.solo = makeButton(frame, "", 216, -426, 94, function() SlashCmdList.FLOORISLAVA("solo") end)
  frame.scale = makeButton(frame, "", 316, -426, 98, function()
    if InCombatLockdown() then Lava.say("change scale after combat.") return end
    local current = Lava.db.boardScale or 1
    Lava.db.boardScale = current >= 1.15 and 0.85 or (current < 1 and 1 or 1.15)
    frame:SetScale(Lava.db.boardScale); ns.Refresh()
  end)
  local scale = Lava.db.boardScale
  if scale == 0.85 or scale == 1.15 then frame:SetScale(scale) else Lava.db.boardScale = 1 end
  frame:Hide()
end

local function drawRow(row, name, amount, deaths, fraction, color)
  if not name then row:Hide(); return end
  row.name:SetText(name); row.amount:SetText(amount or "—"); row.deaths:SetText(deaths or "")
  row.bar:SetValue(fraction or 0)
  local c = color or ORANGE
  row.bar:SetStatusBarColor(c[1], c[2], c[3], 0.9)
  row:Show()
end

function ns.Refresh()
  if not frame or not frame:IsShown() then return end
  local db = Lava.db
  local last, status = db.last, Lava.Status()
  local champ = not status and last and last.rows[1]
  local ranked = champ and (not last.status or last.status == "ranked")
  for key, tab in pairs(frame.tabs) do
    if key == view then tab:LockHighlight() else tab:UnlockHighlight() end
  end
  for _, row in ipairs(rows) do row:Hide() end
  frame.report:SetEnabled(ranked and true or false)
  frame.quiet:SetText(db.announceLocal and "Alerts on" or "Alerts off")
  frame.solo:SetText(db.groupOnly and "Group only" or "Solo too")
  frame.scale:SetText(scaleLabel())
  frame.colDeaths:SetText("Deaths")
  frame.bannerValue:SetText("")

  if view == "season" then
    local top = Lava.TopTally(10)
    frame.sub:SetText("Season tally · champions per fight")
    frame.bannerTitle:SetText("SEASON LAVA LORD")
    frame.bannerName:SetText(top[1] and top[1].name or "No champions yet")
    frame.bannerValue:SetText(top[1] and (top[1].count .. " wins") or "")
    frame.colName:SetText("Rank / player"); frame.colAmount:SetText("Wins"); frame.colDeaths:SetText("")
    for i, e in ipairs(top) do drawRow(rows[i], i .. ". " .. e.name, tostring(e.count), "", e.count / top[1].count) end
    frame.note:SetText("Season tally stays until /lava reset. Personal history is retained.")
  elseif view == "history" then
    local s, max = Lava.HistorySummary(), 1
    local first = math.max(1, #db.history - 9)
    for i = first, #db.history do
      local amount = db.history[i].amount
      if type(amount) == "number" and amount >= 0 and amount < math.huge then max = math.max(max, amount) end
    end
    frame.sub:SetText("Personal history · most recent 10 recorded fights")
    frame.bannerTitle:SetText(("MEDIAN AVOIDABLE · %d/%d READABLE"):format(s.known, s.recorded))
    frame.bannerName:SetText(s.median and Lava.Short(s.median) or "No readable data")
    frame.bannerValue:SetText(s.deathKnown > 0 and (s.deaths .. " deaths") or "— deaths")
    frame.colName:SetText("Fight time"); frame.colAmount:SetText("Avoidable")
    for i = #db.history, first, -1 do
      local h = db.history[i]
      local a = type(h.amount) == "number" and h.amount >= 0 and h.amount < math.huge and h.amount or nil
      drawRow(rows[#db.history - i + 1], date("%d %b %H:%M", h.at), a and Lava.Short(a) or "—",
        deathText(h.deaths), a and a / max or 0)
    end
    frame.note:SetText(("— = unavailable. Death data: %d/%d fights."):format(s.deathKnown, s.recorded))
  else
    frame.sub:SetText(last and not status and ("Last fight · " .. date("%H:%M", last.at)) or "Last fight · avoidable damage")
    frame.bannerTitle:SetText(ranked and "LAVA LORD · MOST OBSERVED DAMAGE" or "FIGHT SUMMARY")
    local message = status and "Meter data unavailable" or (not last and "No fight yet")
      or (last.status == "zero" and "No observed avoidable damage")
      or (last.status == "below" and "Below champion threshold")
      or "No readable damage rows"
    frame.bannerName:SetText(ranked and (classColor(champ.class) .. champ.name .. "|r") or message)
    frame.bannerValue:SetText(ranked and Lava.Short(champ.amount) or "")
    frame.colName:SetText("Rank / player"); frame.colAmount:SetText("Avoidable")
    if champ then
      for i, r in ipairs(last.rows) do
        drawRow(rows[i], ("%d. %s%s|r%s"):format(i, classColor(r.class), r.name, r.me and " (you)" or ""),
          Lava.Short(r.amount), deathText(r.deaths), champ.amount > 0 and r.amount / champ.amount or 0, barColor(r.class, i == 1 and ranked))
      end
    end
    frame.note:SetText(status or (last and last.partial and "Partial meter data · — deaths unknown") or "— deaths unknown · bars relative to highest damage")
  end
end

function ns.Toggle()
  if not frame then
    if InCombatLockdown() then Lava.say("not in combat.") return end
    build()
  end
  if frame:IsShown() then frame:Hide()
  elseif InCombatLockdown() then Lava.say("not in combat.")
  else frame:Show(); ns.Refresh() end
end

-- Details! plugin (TOOLBAR type, like Details' own Raid Check plugin). Everything here is guarded.
function ns.InstallDetails()
  if ns.plugin then return true end
  local D = Details
  if type(D) ~= "table" or type(D.NewPluginObject) ~= "function" or type(D.InstallPlugin) ~= "function" then return false end
  if (tonumber(D.realversion) or 0) < DETAILS_MIN then Lava.say("Details! is older than this version supports; update Details!.") return false end
  local ok, plugin = pcall(D.NewPluginObject, D, "FloorIsLavaDetailsPlugin", DETAILSPLUGIN_ALWAYSENABLED, "TOOLBAR")
  if not ok or type(plugin) ~= "table" then return false end
  function plugin.OnDetailsEvent(_, event)
    if event == "COMBAT_PLAYER_LEAVE" then Lava.ScheduleScan() end
  end
  local okI, install = pcall(D.InstallPlugin, D, "TOOLBAR", "Floor is Lava", ICON, plugin, "DETAILS_PLUGIN_FLOORISLAVA", DETAILS_MIN, "Kenny",
    C_AddOns.GetAddOnMetadata(addonName, "Version") or "1")
  if not okI or (type(install) == "table" and install.error) then return false end
  if D.ToolBar and D.ToolBar.NewPluginToolbarButton then
    local okB, button = pcall(D.ToolBar.NewPluginToolbarButton, D.ToolBar, ns.Toggle, ICON, "Floor is Lava",
      "Who took the most avoidable damage last fight", 16, 16, "FLOORISLAVA_PLUGIN_BUTTON")
    if okB and button then plugin.ToolbarButton = button; pcall(plugin.ShowToolbarIcon, plugin, button, "star") end
  end
  pcall(D.RegisterEvent, D, plugin, "COMBAT_PLAYER_LEAVE")
  ns.plugin = plugin
  return true
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_REGEN_DISABLED" then
    if frame then frame:StopMovingOrSizing() end
    return
  end
  C_Timer.After(1, ns.InstallDetails) -- after Details' own plugins, as Details' Raid Check does
end)
