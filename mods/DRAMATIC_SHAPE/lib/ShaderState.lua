-- Preserve uniform state when drawing an instanced variant of a scene shader.
local V=...
local S={}
local values=setmetatable({}, {__mode="k"})
local unpack=table.unpack or unpack
-- Snapshot small plain numeric vectors/matrices. Comparing table identity is
-- unsafe: callers mutate camera and model arrays in place between draws.
local function snapshotOf(value,into)
 if type(value)~="table" or getmetatable(value)~=nil then return nil end
 local n=#value
 if n<1 or n>16 then return nil end
 local snapshot=into or {}
 for i=1,n do
  local x=value[i]
  if type(x)~="number" then return nil end
  snapshot[i]=x
 end
 for i=n+1,#snapshot do snapshot[i]=nil end
 return snapshot
end
function S.send(shader,name,...)
 if not (V and V.sharedHulls) then return pcall(shader.send,shader,name,...) end
 local record=values[shader]
 if not record then record={};values[shader]=record end
 local args=record[name]
 if not args then args={};record[name]=args end
 local arrays=args.arrays
 if not arrays then arrays={};args.arrays=arrays end
 local n=select("#",...)
 local unchanged=args.sent and args.n==n
 for i=1,n do
  local value=select(i,...)
  if type(value)=="table" then
   -- A snapshot holds nothing but numbers, so whatever equals it does too:
   -- the full check is only needed on the way into a new snapshot, below.
   local previous=arrays[i] and args[i]
   if not previous or getmetatable(value)~=nil or #previous~=#value then unchanged=false
   else
    for j=1,#previous do if previous[j]~=value[j] then unchanged=false;break end end
   end
  elseif arrays[i] or args[i]~=value then unchanged=false end
  if not unchanged then break end
 end
 if unchanged then return true end
 for i=1,n do
  local value=select(i,...)
  local snapshot=snapshotOf(value,arrays[i] and args[i])
  if snapshot then
   args[i]=snapshot;arrays[i]=true
  else args[i]=value;arrays[i]=nil end
 end
 for i=n+1,args.n or #args do args[i]=nil;arrays[i]=nil end
 args.n=n
 args.rev=(args.rev or 0)+1
 local ok,err=pcall(shader.send,shader,name,...)
 args.sent=ok
 return ok,err
end
-- Runs once per map per pass, over every uniform the scene has. What this
-- target already took from this source, neither side having been sent anything
-- new since, is skipped without looking at the values again.
function S.copy(source,target)
 for name,args in pairs(values[source] or {})do
  local record=values[target]
  local taken=record and record[name]
  if not (taken and taken.from==args and taken.fromRev==args.rev and taken.ownRev==taken.rev) then
   S.send(target,name,unpack(args,1,args.n))
   taken=values[target] and values[target][name]
   if taken then taken.from,taken.fromRev,taken.ownRev=args,args.rev,taken.rev end
  end
 end
end
return S
