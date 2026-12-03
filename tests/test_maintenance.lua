package.path="./tests/?.lua;"..package.path
local M=require("mock_wow");M.install()
Enum={DamageMeterType={AvoidableDamageTaken=8,Deaths=9},DamageMeterSessionType={Current=1}}
local sessions={[3]={[8]={combatSources={{name="Old fight",totalAmount=1000,isLocalPlayer=true}}}}}
C_DamageMeter={
  IsDamageMeterAvailable=function()return true end,
  GetAvailableCombatSessions=function()local l={} for id in pairs(sessions)do l[#l+1]={sessionID=id} end return l end,
  GetCombatSessionFromID=function(id,t)return sessions[id][t] end,
  GetCombatSessionFromType=function()end,
}
local ns=M.loadAddon(".","FloorIsLava")
M.group.inGroup=true
M.fire("PLAYER_REGEN_DISABLED");M.fire("PLAYER_REGEN_ENABLED");M.advance(2)
M.check(#ns.Lava.db.history==0 and next(ns.Lava.db.tally)==nil,"pre-existing meter session not recorded as new fight on addon load")
M.fire("PLAYER_REGEN_DISABLED");sessions[4]={[8]={combatSources={{name="This fight",totalAmount=200,isLocalPlayer=true}}}}
M.fire("DAMAGE_METER_COMBAT_SESSION_UPDATED",0,4);M.fire("PLAYER_REGEN_ENABLED");M.slash("/lava","reset");M.advance(2)
M.check(ns.Lava.db.last==nil and next(ns.Lava.db.tally)==nil,"reset clears board and invalidates queued callback")
M.fire("PLAYER_REGEN_DISABLED");sessions[5]={[8]={combatSources={{name="Next fight",totalAmount=333,isLocalPlayer=true}}}}
M.fire("DAMAGE_METER_COMBAT_SESSION_UPDATED",0,5);M.fire("PLAYER_REGEN_ENABLED");M.advance(2)
M.check(ns.Lava.db.tally["Next fight"]==1,"next new observed fight records normally")
M.fire("PLAYER_REGEN_DISABLED")
sessions[6]=sessions[5];sessions[7]=sessions[5]
M.fire("DAMAGE_METER_COMBAT_SESSION_UPDATED",0,6)
M.fire("DAMAGE_METER_COMBAT_SESSION_UPDATED",0,7)
M.fire("PLAYER_REGEN_ENABLED");M.advance(2)
M.check(ns.Lava.db.tally["Next fight"]==1 and ns.Lava.Status(),"multiple new IDs are ambiguous")
M.done("FloorIsLava maintenance")
