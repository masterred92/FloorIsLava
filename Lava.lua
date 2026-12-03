-- Floor is Lava: after each fight, crowns whoever took the most avoidable damage. All numbers come from the game's
-- own damage meter (C_DamageMeter, AvoidableDamageTaken and Deaths), read only after combat and never while values
-- are secret. Nothing is sent to anyone unless you type /lava report.
local addonName, ns = ...

local Lava = {}
ns.Lava = Lava
FloorIsLava = Lava

local defaults = { announceLocal = true, groupOnly = true, minAmount = 1, tally = {}, history = {}, last = nil }
local db, lastStatus
local fight

local function say(msg) print("|cffff6a00Floor is Lava|r: " .. msg) end
Lava.say = say
local secret = ns.Compat.IsSecret -- shared helper (KennyShared)

function Lava.Short(n)
  if n >= 1e6 then return ("%.1fm"):format(n / 1e6) elseif n >= 1e3 then return ("%.1fk"):format(n / 1e3) end
  return tostring(math.floor(n))
end

local function sessionIDs()
  local api = C_DamageMeter and C_DamageMeter.GetAvailableCombatSessions
  if not api then return nil end
  local ok, list = pcall(api)
  if not ok or type(list) ~= "table" or secret(list) then return nil end
  local ids = {}
  for _, entry in ipairs(list) do
    if type(entry) ~= "table" or secret(entry) then return nil end
    local id = ns.Compat.SafeNumber(entry.sessionID)
    if not id then return nil end
    ids[id] = true
  end
  return ids
end

local function observeSession(id)
  id = ns.Compat.SafeNumber(id)
  if not fight or not fight.previousIDs or not id or fight.previousIDs[id] then return end
  if fight.id and fight.id ~= id then fight.ambiguous = true end
  fight.id = id
end

local function verifiedSession(observation)
  local ids = observation.id and not observation.ambiguous and sessionIDs()
  if not ids or not ids[observation.id] then return nil end
  for id in pairs(ids) do
    if id ~= observation.id and not observation.previousIDs[id] then return nil end
  end
  return observation.id
end

local function getSession(meterType, sessionID)
  local ok, session = pcall(C_DamageMeter.GetCombatSessionFromID, sessionID, meterType)
  if ok and type(session) == "table" and not secret(session)
    and type(session.combatSources) == "table" and not secret(session.combatSources) then return session end
end

-- Returns the sorted board for the last fight, or nil + reason.
function Lava.Scan(id)
  if type(C_DamageMeter) ~= "table" then return nil, "no damage meter in this client" end
  local okA, available, why = pcall(C_DamageMeter.IsDamageMeterAvailable)
  if not okA or not available then return nil, (type(why) == "string" and why ~= "" and why) or "damage meter unavailable" end
  if not id then return nil, "No identifiable completed meter session" end
  local avoid = getSession(Enum.DamageMeterType.AvoidableDamageTaken, id)
  if not avoid then return nil, "no fight recorded yet" end
  local deaths = {}
  local d = getSession(Enum.DamageMeterType.Deaths, id)
  if d then
    for _, src in ipairs(d.combatSources) do
      if not secret(src.name) and type(src.name) == "string" and not secret(src.totalAmount)
        and type(src.totalAmount) == "number" and src.totalAmount >= 0 and src.totalAmount < math.huge then
        deaths[src.name] = src.totalAmount
      end
    end
  end
  local rows, personal, unreadable, zero = {}, nil, false, false
  for _, src in ipairs(avoid.combatSources) do
    local name, amount = src.name, src.totalAmount
    if not secret(name) and not secret(amount) and type(name) == "string" and type(amount) == "number" and amount >= 0 and amount < math.huge then
      local row = { name = name, class = not secret(src.classFilename) and src.classFilename or nil,
        amount = amount, deaths = deaths[name], me = not secret(src.isLocalPlayer) and src.isLocalPlayer == true }
      if row.me then personal = row end
      if amount > 0 then rows[#rows + 1] = row else zero = true end
    else unreadable = true end
  end
  table.sort(rows, function(a, b) if a.amount ~= b.amount then return a.amount > b.amount end return a.name < b.name end)
  return rows, nil, id, personal, unreadable, zero
end

-- Keep prior saved history, but never present a previous fight as the current result.
function Lava.Status() return lastStatus end

function Lava.AfterCombat(observation)
  if not db or (db.groupOnly and not IsInGroup()) then return end
  local rows, why, _, personal, unreadable, zero = Lava.Scan(verifiedSession(observation))
  if not rows then
    lastStatus = why or "No identifiable completed meter session"
    if ns.Refresh then ns.Refresh() end
    return
  end
  lastStatus = nil
  local champ = rows[1]
  local qualifying = champ and champ.amount >= db.minAmount
  local status = qualifying and "ranked" or (champ and "below" or (zero and not unreadable and "zero" or "unknown"))
  db.last = { at = time(), rows = {}, status = status, partial = unreadable }
  for i = 1, math.min(#rows, 10) do db.last.rows[i] = rows[i] end
  db.history[#db.history + 1] = { at = db.last.at, amount = personal and personal.amount, deaths = personal and personal.deaths }
  while #db.history > 100 do table.remove(db.history, 1) end
  if qualifying then
    db.tally[champ.name] = (db.tally[champ.name] or 0) + 1
    if db.announceLocal then
      say(("champion: %s with %s avoidable damage%s. (/lava for the board)"):format(champ.name, Lava.Short(champ.amount),
        champ.deaths and champ.deaths > 0 and ", and they died" or ""))
    end
  end
  if ns.Refresh then ns.Refresh() end
  return qualifying and champ or nil
end

function Lava.ScheduleScan()
  local observation = fight
  if not observation or observation.ended then return end
  observation.ended = true
  C_Timer.After(1.5, function()
    if fight ~= observation then return end
    fight = nil
    if not InCombatLockdown() then Lava.AfterCombat(observation) end
  end)
end

-- /lava report: you typed it, so one line goes to party/raid (never during chat lockdown).
function Lava.HistorySummary()
  local values, deaths, deathKnown = {}, 0, 0
  for _, h in ipairs(db and db.history or {}) do
    if type(h.amount) == "number" and h.amount >= 0 and h.amount < math.huge then
      values[#values + 1] = h.amount
    end
    if type(h.deaths) == "number" and h.deaths >= 0 and h.deaths < math.huge then deaths = deaths + h.deaths; deathKnown = deathKnown + 1 end
  end
  table.sort(values)
  local n = #values
  local med = n > 0 and (n % 2 == 1 and values[(n+1)/2] or (values[n/2] + values[n/2+1])/2) or nil
  return { recorded = #(db and db.history or {}), known = n, median = med, deaths = deaths, deathKnown = deathKnown }
end

function Lava.Report()
  local last = db and db.last
  if lastStatus or not last or not last.rows[1] or (last.status and last.status ~= "ranked") then say("no ranked fight to report.") return end
  if not IsInGroup() then say("you're not in a group.") return end
  if C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then say("chat is locked right now; try after the fight.") return end
  local parts = {}
  for i = 1, math.min(3, #last.rows) do parts[i] = ("%d. %s %s"):format(i, last.rows[i].name, Lava.Short(last.rows[i].amount)) end
  C_ChatInfo.SendChatMessage("Floor is Lava (avoidable damage): " .. table.concat(parts, "  "), IsInRaid() and "RAID" or "PARTY")
end

function Lava.TopTally(n)
  local list = {}
  for name, count in pairs(db.tally) do list[#list + 1] = { name = name, count = count } end
  table.sort(list, function(a, b) if a.count ~= b.count then return a.count > b.count end return a.name < b.name end)
  local out = {}
  for i = 1, math.min(n or 5, #list) do out[i] = list[i] end
  return out
end

ns.Core.Setup({ cmd = "/lava",
  required = { "C_DamageMeter.IsDamageMeterAvailable", "C_DamageMeter.GetAvailableCombatSessions",
    "C_DamageMeter.GetCombatSessionFromID" },
  optional = { "Details", "SendChatMessage" },
  debugLines = function()
    local ok, available, why = pcall(C_DamageMeter.IsDamageMeterAvailable)
    return { "built-in damage meter available: " .. tostring(ok and available) .. (why and (" (" .. tostring(why) .. ")") or "") }
  end })

SLASH_FLOORISLAVA1 = "/lava"
SLASH_FLOORISLAVA2 = "/floorislava"
SlashCmdList.FLOORISLAVA = function(msg)
  msg = strtrim((msg or ""):lower())
  if msg == "debug" then ns.Core.PrintDebug()
  elseif msg == "report" then Lava.Report()
  elseif msg == "history" then
    say("Recent observed fights (missing personal row is not zero damage):")
    for i = #db.history, math.max(1, #db.history - 9), -1 do
      local h = db.history[i]
      say(date("%d %b %H:%M", h.at) .. ": " .. (h.amount and (Lava.Short(h.amount) .. " avoidable, " .. (h.deaths ~= nil and (h.deaths .. " deaths") or "deaths unknown")) or "personal data unavailable"))
    end
    if #db.history == 0 then say("no history yet.") end
    local summary = Lava.HistorySummary()
    if summary.median then say(("%d/%d personal rows; median %s avoidable; %d observed deaths (%d readable rows)"):format(summary.known, summary.recorded, Lava.Short(summary.median), summary.deaths, summary.deathKnown)) end
  elseif msg == "reset" then fight = nil; wipe(db.tally); db.last = nil; lastStatus = nil; say("board and season tally cleared."); if ns.Refresh then ns.Refresh() end
  elseif msg == "solo" then db.groupOnly = not db.groupOnly; say(db.groupOnly and "only in groups." or "solo fights count too."); if ns.Refresh then ns.Refresh() end
  elseif msg == "quiet" then db.announceLocal = not db.announceLocal; say(db.announceLocal and "champion line on." or "champion line off."); if ns.Refresh then ns.Refresh() end
  elseif msg == "help" then
    say("/lava - the board   /lava report - post the top 3 to your group   /lava solo - count solo fights")
    say("/lava history - last ten observed fights (local only)")
    say("/lava quiet - no champion line after fights   /lava reset - clear the season tally   /lava debug - check your setup")
  else if ns.Toggle then ns.Toggle() end end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("DAMAGE_METER_COMBAT_SESSION_UPDATED")
ev:SetScript("OnEvent", function(_, event, name, sessionID)
  if event == "ADDON_LOADED" and name == addonName then
    FloorIsLavaDB = FloorIsLavaDB or {}
    db = FloorIsLavaDB
    for k, v in pairs(defaults) do if db[k] == nil then db[k] = type(v) == "table" and {} or v end end
    Lava.db = db
  elseif event == "PLAYER_REGEN_DISABLED" then
    fight = { previousIDs = sessionIDs() }
  elseif event == "DAMAGE_METER_COMBAT_SESSION_UPDATED" then
    observeSession(sessionID)
  elseif event == "PLAYER_REGEN_ENABLED" then
    Lava.ScheduleScan()
  end
end)
