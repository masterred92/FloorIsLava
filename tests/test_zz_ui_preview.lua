package.path = "./tests/?.lua;" .. package.path
-- Development-only capture of the real UI via the existing mock client.
-- Emits logical-pixel primitives to stdout; no game assets or user data included.
local M = require("mock_wow")
local originalInstall = M.install
local meta = setmetatable({}, {__mode="k"})
local widths = {}
local fw = io.open("tests/friz12_widths.lua")
if fw then fw:close(); widths = dofile("tests/friz12_widths.lua") end
local function textWidth(s, size)
  local t = tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
  local n = 0
  t = t:gsub("|T.-|t",function() n=n+14; return "" end)
  for c in t:gmatch("[%z\1-\127\194-\244][\128-\191]*") do n=n+(widths[c] or 7) end
  return n*(size or 12)/12
end
local function fontSize(t)
  if t=="GameFontNormalHuge" then return 20 end
  if t and t:find("Large") then return 16 end
  if t and t:find("Small") then return 10 end
  return 12
end
local function attach(o,kind,parent,template,layer)
  if meta[o] then return o end
  local d={kind=kind,parent=parent,template=template,layer=layer,points={},children={}}
  meta[o]=d
  if parent and meta[parent] then table.insert(meta[parent].children,o) end
  local function method(k,fn)
    local old=o[k]
    rawset(o,k,function(self,...) fn(...); if type(old)=="function" then return old(self,...) end end)
  end
  method("SetSize",function(w,h) d.w=w;d.h=h end)
  method("SetWidth",function(w) d.w=w end)
  method("SetHeight",function(h) d.h=h end)
  method("ClearAllPoints",function() d.points={};d.all=nil end)
  method("SetAllPoints",function(p) d.all=type(p)=="table" and p or parent end)
  method("SetPoint",function(a,b,c,x,y)
    if type(b)~="table" then x=b or 0;y=c or 0;b=parent;c=a end
    if type(c)~="string" then c=a end
    d.points[a]={b,c,x or 0,y or 0};d.all=nil
  end)
  method("SetBackdrop",function(b) d.backdrop=b end)
  method("SetBackdropColor",function(...) d.bg={...} end)
  method("SetBackdropBorderColor",function(...) d.border={...} end)
  method("SetColorTexture",function(...) d.color={...} end)
  method("SetTexture",function(t) d.texture=t end)
  method("SetNormalTexture",function(t) d.normal=t end)
  method("SetVertexColor",function(...) d.vertex={...} end)
  method("SetTextColor",function(...) d.textColor={...} end)
  method("SetFontObject",function(t) d.template=t end)
  method("SetJustifyH",function(t) d.align=t end)
  method("SetAlpha",function(a) d.alpha=a end)
  method("SetDrawLayer",function(l) d.layer=l end)
  method("SetFrameLevel",function(l) d.level=l end)
  method("SetFrameStrata",function(l) d.strata=l end)
  method("SetStatusBarColor",function(...) d.color={...} end)
  method("SetMinMaxValues",function(a,b) d.min=a;d.max=b end)
  method("SetValue",function(v) d.value=v end)
  method("SetEnabled",function(v) d.enabled=v end)
  method("LockHighlight",function() d.highlight=true end)
  method("UnlockHighlight",function() d.highlight=false end)
  rawset(o,"GetStringWidth",function() return textWidth(rawget(o,"text_"),fontSize(d.template)) end)
  rawset(o,"GetFrameLevel",function() return d.level or 0 end)
  for _,k in ipairs({"CreateFontString","CreateTexture"}) do
    local old=o[k]
    rawset(o,k,function(self,name,l,t)
      local child=old(self,name,l,t)
      return attach(child,k=="CreateFontString" and "text" or "texture",o,t,l)
    end)
  end
  if kind=="CheckButton" then
    local child=o.Text
    attach(child,"text",o,"GameFontHighlight","OVERLAY")
    child:SetPoint("LEFT",o,"RIGHT",0,1)
  end
  return o
end
M.install=function(...)
  originalInstall(...)
  attach(UIParent,"root")
  local original=CreateFrame
  CreateFrame=function(kind,name,parent,template,...)
    local o=original(kind,name,parent,template,...)
    return attach(o,kind,parent or UIParent,template)
  end
end
local axes={TOPLEFT={0,0},TOP={.5,0},TOPRIGHT={1,0},LEFT={0,.5},CENTER={.5,.5},RIGHT={1,.5},BOTTOMLEFT={0,1},BOTTOM={.5,1},BOTTOMRIGHT={1,1}}
local function resolve(root)
  local cache,busy={},{}
  local function get(o)
    if cache[o] then return cache[o] end
    if busy[o] then return nil end
    local d=meta[o]
    if not d then return nil end
    busy[o]=true
    local w=rawget(o,"w") or d.w
    local h=rawget(o,"h") or d.h
    if o==root then local r={0,0,w or 0,h or 0};cache[o]=r;busy[o]=nil;return r end
    if d.all then local r=get(d.all);cache[o]=r;busy[o]=nil;return r end
    if d.kind=="text" then w=w or textWidth(rawget(o,"text_"),fontSize(d.template));h=h or fontSize(d.template)+2 end
    if d.template=="UIPanelCloseButton" then w=w or 32;h=h or 32 end
    local xx,yy={},{}
    for a,p in pairs(d.points) do
      local ref=get(p[1])
      if ref and axes[a] and axes[p[2]] then
        local af,bf=axes[a],axes[p[2]]
        table.insert(xx,{af[1],ref[1]+ref[3]*bf[1]+p[3]})
        table.insert(yy,{af[2],ref[2]+ref[4]*bf[2]-p[4]})
      end
    end
    local function dim(a,s)
      if #a==0 then return 0,s or 0 end
      for i=2,#a do
        if a[i][1]~=a[1][1] then
          local z=(a[i][2]-a[1][2])/(a[i][1]-a[1][1])
          if not s then s=z end
          break
        end
      end
      s=s or 0
      return a[1][2]-s*a[1][1],s
    end
    local x,y;x,w=dim(xx,w);y,h=dim(yy,h)
    local r={x,y,w,h};cache[o]=r;busy[o]=nil;return r
  end
  return get
end
local function encode(v) return tostring(v or ""):gsub("[\r\n\t]"," "):gsub("~","~~") end
local function color(c) if not c then return "" end;return table.concat(c,",") end
local function capture(name,root)
  local get=resolve(root)
  local function emit(k,r,c,t,style,align)
    if not r or r[3]<=0 or r[4]<=0 then return end
    io.write("PV\t",name,"\t",k,"\t",("%.1f,%.1f,%.1f,%.1f"):format(unpack(r)),"\t",color(c),"\t",encode(t),"\t",encode(style),"\t",encode(align),"\n")
  end
  local function draw(o)
    local d=meta[o]
    if not d or rawget(o,"shown")==false or d.layer=="HIGHLIGHT" then return end
    local r=get(o)
    if d.backdrop then emit("rect",r,d.bg or {.06,.05,.03,1},"",color(d.border or {.36,.28,.15,1})) end
    if d.kind=="text" then
      local c=d.textColor or (type(d.template)=="string" and d.template:find("Normal") and {1,.82,0,1} or type(d.template)=="string" and d.template:find("Disable") and {.5,.5,.5,1} or {1,1,1,1})
      emit("text",r,c,rawget(o,"text_"),fontSize(d.template),d.align or "CENTER")
    elseif d.kind=="texture" then
      if d.color then emit("rect",r,d.color) elseif d.texture then emit("texture",r,d.vertex,d.texture) end
    elseif d.kind=="StatusBar" then
      if r then emit("rect",{r[1],r[2],r[3]*math.max(0,math.min(1,d.value or 0)),r[4]},d.color) end
    elseif d.template=="UIPanelButtonTemplate" or d.template=="UIPanelCloseButton" then
      emit("button",r,nil,d.template=="UIPanelCloseButton" and "X" or rawget(o,"text_"),d.highlight and "active" or d.enabled==false and "disabled" or "")
    elseif d.kind=="CheckButton" then emit("check",r,nil,rawget(o,"checked") and "1" or "0")
    elseif d.kind=="EditBox" then emit("edit",r,nil,rawget(o,"text_") or "")
    elseif d.normal then emit("texture",r,nil,d.normal) end
    -- Parent backgrounds precede content; popup strata are rendered after the ordinary panes.
    for _,c in ipairs(d.children) do local m=meta[c];if m.kind=="texture" and (m.layer=="BACKGROUND" or m.layer=="BORDER") then draw(c) end end
    for _,c in ipairs(d.children) do local m=meta[c];if not (m.kind=="texture" and (m.layer=="BACKGROUND" or m.layer=="BORDER")) and m.strata~="DIALOG" then draw(c) end end
    for _,c in ipairs(d.children) do if meta[c].strata=="DIALOG" then draw(c) end end
  end
  draw(root)
  io.write("PVEND\t",name,"\n")
end

-- Existing fixture, with capture checkpoints added for offline previews.
package.path = "./tests/?.lua;" .. package.path
local M = require("mock_wow")
M.install()
Enum = { DamageMeterType = { AvoidableDamageTaken = 8, Deaths = 9 }, DamageMeterSessionType = { Overall = 0, Current = 1, Expired = 2 } }
RAID_CLASS_COLORS = { MAGE = { colorStr = "ff3fc7eb" } }
local sessions = {}
C_DamageMeter = {
  IsDamageMeterAvailable = function() return true, "" end,
  GetAvailableCombatSessions = function() local l = {} for id in pairs(sessions) do l[#l + 1] = { sessionID = id, name = "x" } end return l end,
  GetCombatSessionFromID = function(id, t) return sessions[id] and sessions[id][t] or { combatSources = {} } end,
  GetCombatSessionFromType = function() return { combatSources = {} } end,
}
-- Details mock
local registered, installed, shown = {}, nil, false
Details = { realversion = 172, ToolBar = {} }
Details.__index = Details
function Details:NewPluginObject(name) return setmetatable({ Frame = CreateFrame("Frame", name) }, Details) end
function Details:InstallPlugin(ptype, name, icon, obj, abs, minV) installed = { ptype, name, abs, minV } return true, {}, true end
function Details:RegisterEvent(plugin, e) registered[e] = plugin end
function Details:ShowToolbarIcon() shown = true end
function Details.ToolBar:NewPluginToolbarButton(func) return { click = func } end
DETAILSPLUGIN_ALWAYSENABLED = 1

local ns = M.loadAddon(".", "FloorIsLava")
M.fire("PLAYER_LOGIN"); M.advance(1)
M.check(installed and installed[1] == "TOOLBAR" and installed[4] == 172, "Details TOOLBAR plugin installed, min version pinned")
M.check(shown and ns.plugin.ToolbarButton, "toolbar button shown")
M.check(registered.COMBAT_PLAYER_LEAVE == ns.plugin, "COMBAT_PLAYER_LEAVE registered")

local secretName = {}; M.secret[secretName] = true
sessions[3] = {
  [8] = { combatSources = {
    { name = "Kenny", classFilename = "WARRIOR", totalAmount = 1200, isLocalPlayer = true },
    { name = "Jaina", classFilename = "MAGE", totalAmount = 45000 },
    { name = secretName, classFilename = "ROGUE", totalAmount = 99999 },
    { name = "Zero", classFilename = "PRIEST", totalAmount = 0 } } },
  [9] = { combatSources = { { name = "Jaina", totalAmount = 1 } } },
}
sessions[2] = { [8] = { combatSources = { { name = "Old", totalAmount = 1e9 } } } }
local rows = ns.Lava.Scan()
M.check(#rows == 2 and rows[1].name == "Jaina" and rows[1].deaths == 1, "latest session, secrets and zeros skipped, deaths joined")
-- solo fights are ignored by default
ns.plugin:OnDetailsEvent("COMBAT_PLAYER_LEAVE"); M.advance(2)
M.check(ns.Lava.db.last == nil, "solo fight ignored by default")
M.group.inGroup = true
ns.plugin:OnDetailsEvent("COMBAT_PLAYER_LEAVE")
M.fire("PLAYER_REGEN_ENABLED") -- both paths in the same second -> one scan
M.advance(2)
M.check(ns.Lava.db.tally.Jaina == 1, "one champion per fight")
M.check(#ns.Lava.db.history == 1 and ns.Lava.db.history[1].amount == 1200, "local history captured")
M.fire("PLAYER_REGEN_ENABLED"); M.advance(2)
M.check(ns.Lava.db.tally.Jaina == 1 and #ns.Lava.db.history == 1, "duplicate session does not inflate history")
local summary = ns.Lava.HistorySummary()
M.check(summary.known == 1 and summary.recorded == 1 and summary.median == 1200, "personal history summary")
M.slash("/lava", "history")
M.check(#M.chat == 0, "history stays local")
M.check(M.printed("champion: Jaina with 45.0k"), "local champion line")
M.check(#M.chat == 0, "nothing sent to chat by itself")
-- no scan while in combat
M.combat = true; M.fire("PLAYER_REGEN_ENABLED"); M.advance(2); M.combat = false
M.check(ns.Lava.db.tally.Jaina == 1, "no scan in combat")
-- report is user-typed and respects lockdown
M.lockdown = true; M.slash("/lava", "report"); M.check(#M.chat == 0, "no report during lockdown")
M.lockdown = false; M.slash("/lava", "report")
M.check(#M.chat == 1 and M.chat[1][1]:find("1%. Jaina 45%.0k") and M.chat[1][2] == "PARTY", "report posts top 3")
-- board
M.slash("/lava", "")
M.check(FloorIsLavaBoard and FloorIsLavaBoard:IsShown(), "board opens")
RAID_CLASS_COLORS.MAGE.r=.25; RAID_CLASS_COLORS.MAGE.g=.78; RAID_CLASS_COLORS.MAGE.b=.92
RAID_CLASS_COLORS.WARRIOR={colorStr="ffc79c6e",r=.78,g=.61,b=.43}
ns.Refresh(); capture("lava-fight",FloorIsLavaBoard)
-- old Details is not touched
ns.plugin = nil; Details.realversion = 150; installed = nil
M.check(ns.InstallDetails() == false and installed == nil, "older Details skipped")
-- meter unavailable
C_DamageMeter.IsDamageMeterAvailable = function() return false, "disabled" end
local r, why = ns.Lava.Scan()
M.check(r == nil and why == "disabled", "unavailable meter reported")
M.check(ns.Lava.Short(1234567) == "1.2m" and ns.Lava.Short(999) == "999", "number format")
-- A new explicitly zero-damage personal row clears the old board; a missing death row stays unknown.
C_DamageMeter.IsDamageMeterAvailable = function() return true end
sessions[4] = { [8] = { combatSources = { { name = "Kenny", totalAmount = 0, isLocalPlayer = true } } } }
M.fire("PLAYER_REGEN_ENABLED"); M.advance(2)
M.check(ns.Lava.db.last.status == "zero" and #ns.Lava.db.last.rows == 0, "zero observation replaces old ranked board")
M.check(#ns.Lava.db.history == 2 and ns.Lava.db.history[2].amount == 0 and ns.Lava.db.history[2].deaths == nil, "zero is distinct from missing deaths")
M.check(ns.Lava.db.tally.Jaina == 1 and ns.Lava.HistorySummary().median == 600, "clean observation counted without new champion")
FloorIsLavaBoard.tabs.history.scripts.OnClick()
M.check(FloorIsLavaBoard.bannerName:GetText() == "600", "history view displays existing median")
capture("lava-history",FloorIsLavaBoard)
FloorIsLavaBoard.tabs.season.scripts.OnClick()
M.check(FloorIsLavaBoard.bannerName:GetText() == "Jaina", "season view displays existing tally")
capture("lava-season",FloorIsLavaBoard)
FloorIsLavaBoard.tabs.fight.scripts.OnClick()
M.check(FloorIsLavaBoard.bannerName:GetText() == "No observed avoidable damage", "clean board is readable")
sessions[5] = { [8] = { combatSources = {} } }
M.fire("PLAYER_REGEN_ENABLED"); M.advance(2)
M.check(ns.Lava.db.last.status == "unknown" and ns.Lava.db.history[3].amount == nil, "empty meter does not imply zero")
M.check(FloorIsLavaBoard.bannerName:GetText() == "No readable damage rows", "unknown displayed")
sessions[6] = { [8] = { combatSources = { { name = "Kenny", totalAmount = 400, isLocalPlayer = true } } } }
M.fire("PLAYER_REGEN_ENABLED"); M.advance(2)
M.check(ns.Lava.db.last.rows[1].deaths == nil and ns.Lava.db.tally.Kenny == 1, "missing death data does not break ranking")
M.check(FloorIsLavaBoard.bannerValue:GetText() == "400", "champion value visible")
C_DamageMeter.IsDamageMeterAvailable = function() return false, "disabled" end
M.fire("PLAYER_REGEN_ENABLED"); M.advance(2)
M.check(FloorIsLavaBoard.bannerName:GetText() == "Meter data unavailable", "unavailable data hides old result")
M.slash("/lava", "report"); M.check(#M.chat == 1, "unavailable fight is not reported")
M.slash("/lava", "reset")
M.check(FloorIsLavaBoard.bannerName:GetText() == "No fight yet" and next(ns.Lava.db.tally) == nil and #ns.Lava.db.history == 4, "reset refreshes and preserves history")
M.done("FloorIsLava")
