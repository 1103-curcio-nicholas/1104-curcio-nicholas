-- MOLE v1.1: 5x5 tunnel, start at bottom centre, chest behind.
local args={...}
local length=tonumber(args[1])
if not length or length<1 or length%1~=0 then print("Usage: mole <length>"); return end
local T=turtle
local x,y,z,d=0,0,0,0
local function fail(s) error(s,0) end
local function face(n)
 while d~=n do
  if (n-d)%4==3 then assert(T.turnLeft()); d=(d+3)%4
  else assert(T.turnRight()); d=(d+1)%4 end
 end
end
local function fuel(n)
 if T.getFuelLevel()=="unlimited" then return end
 T.select(1)
 while T.getFuelLevel()<n do
  if not T.refuel(1) then fail("Insufficient fuel") end
 end
end
local function fluid(b)
 return b and (b.name=="minecraft:water" or b.name=="minecraft:lava" or b.name=="minecraft:flowing_water" or b.name=="minecraft:flowing_lava")
end
local function building()
 for i=3,16 do
  local b=T.getItemDetail(i)
  if b and (b.name=="minecraft:cobblestone" or b.name=="minecraft:cobbled_deepslate" or b.name=="minecraft:stone" or b.name=="minecraft:deepslate") then T.select(i); return end
 end
 fail("Out of building blocks")
end
local function seal(inspect,place)
 local ok,b=inspect()
 if not ok or fluid(b) then
  building()
  if not place() then fail("Cannot bridge or seal boundary") end
  local yes,after=inspect()
  if not yes or fluid(after) then fail("Seal verification failed") end
 end
end
local function step(kind,allow)
 local move,dig,inspect=T.forward,T.dig,T.inspect
 if kind=="up" then move,dig,inspect=T.up,T.digUp,T.inspectUp
 elseif kind=="down" then move,dig,inspect=T.down,T.digDown,T.inspectDown end
 fuel(math.abs(x)+math.abs(y)+z+80)
 for i=1,30 do
  T.select(5)
  local ok,b=inspect()
  if ok and not fluid(b) then
   if not allow then fail("Return path blocked: "..b.name) end
   if not dig() then fail("Cannot mine "..b.name) end
  elseif move() then
   if kind=="up" then y=y+1 elseif kind=="down" then y=y-1
   elseif d==0 then z=z+1 elseif d==2 then z=z-1
   elseif d==1 then x=x+1 else x=x-1 end
   return
  else sleep(.2) end
 end
 fail("Movement blocked")
end
local function go(tx,ty,tz,allow)
 while y~=ty do step(y<ty and "up" or "down",allow) end
 while x~=tx do face(x<tx and 1 or 3); step("forward",allow) end
 while z~=tz do face(z<tz and 0 or 2); step("forward",allow) end
end
local function free()
 local n=0
 for i=5,16 do if T.getItemCount(i)==0 then n=n+1 end end
 return n
end
local function unload()
 face(2)
 local ok,b=T.inspect()
 if not ok or not b.name:find("chest",1,true) then fail("Expected chest behind home") end
 for i=5,16 do
  T.select(i)
  if T.getItemCount(i)>0 then T.drop(); if T.getItemCount(i)>0 then fail("Output chest full") end end
 end
 face(0)
end
local trail={}
local function record() trail[#trail+1]={x,y,z} end
local function service()
 for i=#trail-1,1,-1 do local p=trail[i]; go(p[1],p[2],p[3],false) end
 local p=trail[1]
 go(0,1,0,false); go(0,0,0,false); unload()
 go(0,1,0,false); go(0,1,p[3],false)
 for i=2,#trail do local q=trail[i]; go(q[1],q[2],q[3],false) end
end
local function boundary()
 if y==0 then seal(T.inspectDown,T.placeDown) end
 if y==4 then seal(T.inspectUp,T.placeUp) end
 if math.abs(x)==2 then face(x<0 and 3 or 1); seal(T.inspect,T.place) end
end
local function run()
 local torch=T.getItemDetail(2)
 if not torch or torch.name~="minecraft:torch" then fail("Slot 2 needs torches") end
 unload(); fuel(100)
 step("up",true)
 for slice=1,length do
  face(0); step("forward",true)
  trail={{0,1,slice}}
  local function visit(tx,ty)
   while y~=ty do step(y<ty and "up" or "down",true); record(); boundary(); if free()<3 then service() end end
   while x~=tx do face(x<tx and 1 or 3); step("forward",true); record(); boundary(); if free()<3 then service() end end
  end
  visit(0,0); visit(0,4); visit(-1,4); visit(-1,0); visit(-2,0); visit(-2,4)
  visit(-2,1); visit(0,1); visit(1,1); visit(1,0); visit(1,4); visit(2,4); visit(2,0)
  visit(2,1); visit(0,1)
  if slice%8==0 then
   go(-2,1,slice,false); T.select(2)
   if not T.placeDown() then fail("Torch placement failed") end
   go(0,1,slice,false)
  end
  print("Completed "..slice.."/"..length)
  if free()<3 then go(0,1,0,false); go(0,0,0,false); unload(); go(0,1,0,false); go(0,1,slice,false) end
 end
 go(0,1,0,false); go(0,0,0,false); unload(); print("MOLE complete")
end
local ok,err=pcall(run)
if not ok then print("MOLE STOP: "..tostring(err)); print("Offset right/up/forward: "..x.."/"..y.."/"..z); print("Do not restart away from home.") end
