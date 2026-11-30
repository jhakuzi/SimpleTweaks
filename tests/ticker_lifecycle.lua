for _,path in ipairs({'SimpleTweaksSwing.lua','SimpleTweaksFiveSec.lua'}) do
 local f=assert(io.open(path)); local src=f:read('*a'); f:close()
 local section=assert(src:match('(local function StartTicker%(%).-)%s*RefreshText%s*=') or src:match('(local function StartTicker%(%).-)%s*local function RefreshText'))
 local chunk=assert(loadstring('local ticking=false; local refreshElapsed=0; local REDRAW_INTERVAL=1/30; local OnSwingUpdate=function() end; '..section..' return StartTicker, StopTicker'))
 local calls={}; driver={SetScript=function(_, key, value) calls[#calls+1]={key,value} end}
 local start,stop=chunk(); start(); start(); start(); assert(#calls==1 and calls[1][2] ~= nil); stop(); stop(); assert(#calls==2 and calls[2][2]==nil); start(); assert(#calls==3 and calls[3][2] ~= nil)
 print(path, 'start/repeated start/stop/restart passed')
end
