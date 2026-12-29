-- Control codes and substitutions are literal segments, never model input.
--
-- WHOLE MESSAGES, NOT BOX LINES (TRANSLATE-AUDIT-1, -- tr1).  The cartridge
-- breaks every sentence to fit its box ("I just can't find\na way to win!"),
-- and the first plan (Plan.P1) sent each of those pieces to the model on its
-- own: 82% of a 210-message sample (Crystal / Platinum / Black) reached the
-- model as half-sentences, "{VAR1} used\nFeint!" became "usados" + "¡Pinta!",
-- and a lost bracket of a "[ZX0001]" name marker threw a whole message back
-- to English (16 of 67 such messages in Russian).  Now:
--   * a message is cut into PARAGRAPHS only where a box break follows the end
--     of a sentence (or an ALL-CAPS heading ends); line and box breaks inside
--     a sentence become spaces, so the model sees whole sentences;
--   * variables ({VAR1}, {RAM:...}, %s) and protected names inside a
--     paragraph become numbered placeholders ("ZX1") the model keeps in
--     place, found again even when it adds brackets or spaces; waits and
--     colours at the edges of a paragraph stay literal outside it;
--   * ALL-CAPS text is sent in sentence case (Gen 1/2 headings, "BIKE SHOP")
--     and an all-caps paragraph is put back in capitals afterwards;
--   * the translation is wrapped again to the source's own line width (or
--     the game's dialogue width) and two lines a box, with the source's own
--     box break between boxes;
--   * a paragraph that still fails (lost placeholder, control token, a run
--     of "??????") keeps its English alone -- the rest stays translated.
-- Laid-out text (indented columns, menus) keeps the line-by-line plan.
-- The cache format is unchanged: { [source] = final text }.
local P={VERSION=2}

-- ---------------------------------------------------------------- utf-8
local CHAR="[%z\1-\127\194-\244][\128-\191]*"
local function ulen(s) local n=0 for _ in s:gmatch(CHAR)do n=n+1 end return n end
local function codepoint(c)
 local b1=c:byte(1)
 if b1<0x80 then return b1 end
 if b1<0xE0 then return (b1-0xC0)*64+(c:byte(2)-0x80) end
 if b1<0xF0 then return ((b1-0xE0)*64+(c:byte(2)-0x80))*64+(c:byte(3)-0x80) end
 return (((b1-0xF0)*64+(c:byte(2)-0x80))*64+(c:byte(3)-0x80))*64+(c:byte(4)-0x80)
end
local function encode(cp)
 if cp<0x80 then return string.char(cp) end
 if cp<0x800 then return string.char(0xC0+math.floor(cp/64),0x80+cp%64) end
 return string.char(0xE0+math.floor(cp/4096),0x80+math.floor(cp/64)%64,0x80+cp%64)
end
-- capitals without the C library's locale (which can mangle UTF-8 bytes)
function P.upper(s)
 return (s:gsub(CHAR,function(c)
  if #c==1 then return (c:gsub("[a-z]",function(l)return string.char(l:byte()-32)end))end
  local cp=codepoint(c)
  if (cp>=0xE0 and cp<=0xFE and cp~=0xF7) or (cp>=0x430 and cp<=0x44F) then return encode(cp-0x20)end
  if cp>=0x450 and cp<=0x45F then return encode(cp-0x50)end
  if cp>=0x3B1 and cp<=0x3C9 and cp~=0x3C2 then return encode(cp-0x20)end
  return c
 end))
end
local function lowerAscii(s) return (s:gsub("[A-Z]",function(l)return string.char(l:byte()+32)end)) end
-- "SO THIS IS THE RADIO TOWER!" -> "So this is the radio tower!"
function P.sentenceCase(s)
 s=lowerAscii(s)
 s=s:gsub("^(%W*)(%a)",function(a,b)return a..b:upper()end)
 s=s:gsub("([%.!%?]%s+%W*)(%a)",function(a,b)return a..b:upper()end)
 s=s:gsub("(%f[%a])i(%f[%A])","%1I%2")
 return s
end
-- "new BIKE SHOP, but" -> "new Bike Shop, but": capitals read as acronyms
-- to the model; words of one or two letters (TM, OK, HP) stay as they are
function P.softCaps(s)
 return (s:gsub("[%w\128-\255]+",function(word)
  if word:match("^%u%u%u+$") then return word:sub(1,1)..lowerAscii(word:sub(2)) end
 end))
end
local function isCjk(cp) return cp>=0x2E80 end
-- punctuation and symbols a model has nothing to do with ("………", "♂", "!?")
local MARKS={["…"]=true,["‥"]=true,["—"]=true,["–"]=true,["―"]=true,["‘"]=true,["’"]=true,["“"]=true,["”"]=true,
 ["«"]=true,["»"]=true,["¡"]=true,["¿"]=true,["♂"]=true,["♀"]=true,["♪"]=true,["♥"]=true,["★"]=true,["☆"]=true,
 ["○"]=true,["●"]=true,["・"]=true,["、"]=true,["。"]=true,["！"]=true,["？"]=true,["▶"]=true,["▼"]=true,["×"]=true}
function P.hasWords(s)
 for c in s:gmatch(CHAR)do
  if #c==1 then if c:match("%a") then return true end
  elseif not MARKS[c] then return true end
 end
 return false
end
-- a model output that is clearly not a translation: one character repeated
-- ("???????..."), or far longer than anything the source could become
-- small1: the longest run of one unit (1-6 characters, by character, not by
-- byte) repeated back to back, spaces left out and Latin case folded:
-- "¡¡¡¡¡ ¡¡¡" -> 8 (unit "¡"), "いやいやいや…" -> the "いや" count.
-- Returns the longest run's repeats and unit length in characters, then a
-- table {[L]=most repeats of any L-character unit}.
function P.loopRepeat(text)
 local cs={}
 -- (an ellipsis character counts as its three dots: "…" in the source, "......" from the model is no loop)
 local t=tostring(text or ""):gsub("\226\128\166","..."):gsub("\226\128\165",".."):gsub("\226\139\175","...")
 for c in t:gmatch(CHAR)do
  if not c:match("^%s$") then cs[#cs+1]=(#c==1) and c:lower() or c end
 end
 local n=#cs
 local best,bestL,byL=1,1,{}
 for L=1,6 do
  byL[L]=1
  local i=1
  while i+L<=n do
   local rep=1
   local j=i+L
   while j+L-1<=n do
    local same=true
    for k=0,L-1 do if cs[j+k]~=cs[i+k] then same=false break end end
    if not same then break end
    rep=rep+1;j=j+L
   end
   if rep>byL[L] then byL[L]=rep end
   if rep>best then best,bestL=rep,L end
   if rep>1 then i=i+(rep-1)*L else i=i+1 end
  end
 end
 return best,bestL,byL
end
-- small1: a model stuck in a loop.  One character 5+ times or a longer unit
-- 4+ times, unless the source repeats as much itself ("Zzzzz", "Hahahaha",
-- "......" stay fine).  Every model's output passes restore() -> here, so a
-- caught loop gives the paragraph back in English.
-- P.SMALL1 = false (or TRANSLATE_SMALL1=0): only the old byte test.
P.SMALL1=os.getenv("TRANSLATE_SMALL1")~="0"
function P.looped(text,source)
 local _,_,byL=P.loopRepeat(text)
 local srep=nil
 for L=1,6 do
  local rep=byL[L] or 1
  local need=(L==1) and 5 or 4
  if rep>=need then
   srep=srep or P.loopRepeat(source or "")
   if srep<3 then srep=1 end -- (a doubled letter, "see", is no repeat in the source)
   local allowed=(srep<=1) and need-1 or math.max(need-1,srep*2+2)
   if rep>allowed then return true end
  end
 end
 return false
end
function P.degenerate(text,source)
 local run=text:match("([^%s])%1%1%1%1%1%1%1%1%1")
 if run and not source:find(run:rep(10),1,true) then return true end
 if P.SMALL1 and P.looped(text,source) then return true end      -- small1
 return ulen(text)>ulen(source)*4+20
end
local STICK={["、"]=true,["。"]=true,["！"]=true,["？"]=true,["」"]=true,["』"]=true,["）"]=true,["ー"]=true,
 ["…"]=true,["，"]=true,["："]=true,["；"]=true,["ぁ"]=true,["ぃ"]=true,["ぅ"]=true,["ぇ"]=true,["ぉ"]=true,
 ["っ"]=true,["ゃ"]=true,["ゅ"]=true,["ょ"]=true,["ッ"]=true,["ャ"]=true,["ュ"]=true,["ョ"]=true,
 ["."]=true,[","]=true,["!"]=true,["?"]=true,[":"]=true,[";"]=true}

-- ---------------------------------------------------------------- codes
-- Display width of a code, in characters: names and numbers take room,
-- waits / colours / sounds do not.  Used the same way when measuring the
-- source's lines and when wrapping the translation, so estimates cancel.
function P.codeWidth(code)
 if code=="%%" then return 1 end
 local u=P.upper(code)
 -- ("CMD": Gen 5's raw text commands, {CMD BE09 1})
 for _,w in ipairs({"WAIT","COLOR","COLOUR","SPEED","PAUSE","SE ","SFX","SOUND","CRY","DELAY","PROMPT",
   "SIZE","FONT","ALIGN","SHIFT","SCROLL","CLEAR","MUSIC","FANFARE","ESC","CTRL","SKIP","CMD"})do
  if u:find(w,1,true) then return 0 end
 end
 return 7
end
local function nextToken(source,i)
 local a,b=source:find("{[^}]*}",i)
 local na,nb=source:find("[\n\r\f\v]",i)
 local fa,fb=source:find("%%[-+ #0]*%d*%.?%d*[cdeEfgGiouXxsq%%]",i)
 local kind=a and "code"
 if na and (not a or na<a)then
  a,b,kind=na,nb,source:sub(na,na)=="\n" and "line" or "box"
  -- a run of newlines ("\n\n\n") is Gen 5's page break: one box token
  if kind=="line" and source:sub(nb+1,nb+1)=="\n" then
   b=select(2,source:find("^\n+",na));kind="box"
  end
 end
 if fa and (not a or fa<a)then a,b,kind=fa,fb,"code" end
 return a,b,kind
end

-- ---------------------------------------------------------------- placeholders
-- "ZX1": two Latin letters and a number.  Measured on 110 sentences with the
-- Argos models (es/ja/ru/zh), it came back exactly once 95-99% of the time;
-- "[ZX0001]" 75-94% (Russian / Japanese drop the brackets), "<1>" and "#1"
-- far less in Spanish / Chinese.  P.find takes it back in any spacing, case
-- or brackets.
function P.marker(n) return "ZX"..n end
function P.find(text,n)
 local init=1
 while true do
  local a,b=text:find("[Zz]%s?[Xx]%s?0*"..n,init)
  if not a then return nil end
  local after=text:sub(b+1,b+1)
  if not after:match("%d") then
   -- swallow brackets the model wrapped around it
   local a2,b2=a,b
   if text:sub(a2-1,a2-1)=="[" then a2=a2-1 end
   if text:sub(b2+1,b2+1)=="]" then b2=b2+1 end
   return a2,b2
  end
  init=b+1
 end
end

-- ---------------------------------------------------------------- wrapping
-- tokens: { {text=, width=, space=bool, cjk=bool, stick=bool} } -> lines
function P.wrapTokens(tokens,width)
 local lines,cur,curW={}, {},0
 local function flush() lines[#lines+1]=(table.concat(cur):gsub("%s+$",""));cur={};curW=0 end
 -- words: runs of tokens between spaces (a CJK character is a word of its
 -- own); w.sp: a space stood before this word (CJK words follow bare)
 local words,w={}, {text={},width=0}
 local spaced=false
 local function endWord()
  if #w.text>0 then words[#words+1]={text=table.concat(w.text),width=w.width,sp=w.sp} end
  w={text={},width=0}
 end
 local function add(t)
  if #w.text==0 then w.sp=spaced;spaced=false end
  w.text[#w.text+1]=t.text;w.width=w.width+t.width
 end
 for _,t in ipairs(tokens)do
  if t.space then endWord();spaced=true
  elseif t.cjk then endWord();add(t);w.cjk=true
  elseif t.stick and #w.text>0 then add(t)
  else
   if w.cjk then endWord() end
   add(t)
   -- a line may end after a hyphen ("драконов-" / "пользователей.")
   if t.text=="-" and w.width>1 then endWord() end
  end
 end
 endWord()
 for _,word in ipairs(words)do
  local gap=(#cur>0 and word.sp) and 1 or 0
  if #cur>0 and curW+gap+word.width>width then flush();gap=0 end
  if gap>0 then cur[#cur+1]=" ";curW=curW+1 end
  cur[#cur+1]=word.text;curW=curW+word.width
 end
 if #cur>0 then flush() end
 if #lines==0 then lines[1]="" end
 return lines
end
-- plain text -> tokens (codes are passed in as their own tokens)
local function textTokens(text,out)
 for c in text:gmatch(CHAR)do
  if c:match("^%s$") then out[#out+1]={space=true}
  else
   local cp=codepoint(c)
   out[#out+1]={text=c,width=1,cjk=isCjk(cp) and not STICK[c],stick=STICK[c]}
  end
 end
end

-- ---------------------------------------------------------------- build
local function endsSentence(s)
 s=s:gsub("%s+$","")
 return s=="" or s:find("[%.!%?:]$")~=nil or s:find("[%.!%?:…][\"'”’»%)」』]$")~=nil or s:find("…$")~=nil
  or s:find("[。！？」』]$")~=nil
end
-- Gen 4/5 text banks also hold the FR/DE/IT/ES/KO Pokédex entries the
-- foreign Pokédex shows; they are not English and stay as they are (sent to
-- the model they came back as noise, "法语:Puede lanzar raios...")
local ENGLISH={the=1,a=1,to=1,you=1,is=1,of=1,["and"]=1,it=1,i=1,["in"]=1,that=1,["for"]=1,on=1,with=1,my=1,
 your=1,this=1,can=1,are=1,its=1,from=1,when=1,by=1,be=1,as=1,at=1,will=1,have=1}
local FOREIGN={der=1,die=1,das=1,und=1,ist=1,nicht=1,sie=1,es=1,ein=1,eine=1,mit=1,sich=1,auf=1,den=1,dem=1,
 wird=1,les=1,le=1,la=1,et=1,est=1,une=1,pour=1,que=1,qui=1,dans=1,il=1,elle=1,ses=1,sur=1,el=1,los=1,las=1,
 y=1,una=1,por=1,con=1,del=1,se=1,su=1,che=1,di=1,non=1,per=1,gli=1,sono=1,lo=1,questo=1,uno=1,ne=1,da=1}
function P.foreign(source)
 if source:find("[\234-\237][\128-\191][\128-\191]") then
  -- Hangul syllables (U+AC00-D7A3) and no Latin words: a Korean entry
  if not source:find("%a%a%a") then return true end
 end
 local en,fo=0,0
 for word in source:gsub("{[^}]*}"," "):lower():gmatch("%a+")do
  if ENGLISH[word] then en=en+1 elseif FOREIGN[word] then fo=fo+1 end
 end
 return fo>=3 and fo>en*2
end
-- a dialogue message: it has box breaks
local function hasBoxes(source) return source:find("[\f\v\r]") or source:find("\n\n",1,true) end
-- indented columns: laid out by hand
local function layoutText(source)
 return source:find("\n  ") or source:find("^  ") or source:find("[\f\v\r]  ") or source:find("   ")
end
-- the source's box: widest line (in characters, codes estimated) and most
-- lines between two box breaks; nil width = no breaks, nothing to wrap
local function boxOf(source)
 if not source:find("[\n\f\v\r]") then return nil,nil,nil end
 local W,L,lines=0,1,0
 local count={}
 local at=1
 while true do
  local ba,bb=source:find("[\n\f\v\r]",at)
  local body=source:sub(at,(ba or #source+1)-1)
  local brk=ba and source:sub(ba,bb)
  if brk=="\n" and source:sub(bb+1,bb+1)=="\n" then bb=select(2,source:find("^\n+",ba));brk=source:sub(ba,bb) end
  local w=0
  local i=1
  while i<=#body do
   local a,b=body:find("{[^}]*}",i)
   local fa,fb=body:find("%%[-+ #0]*%d*%.?%d*[cdeEfgGiouXxsq%%]",i)
   if fa and (not a or fa<a)then a,b=fa,fb end
   w=w+ulen(body:sub(i,a and a-1 or #body))
   if not a then break end
   w=w+P.codeWidth(body:sub(a,b));i=b+1
  end
  W=math.max(W,w);lines=lines+1;L=math.max(L,lines)
  if not brk then break end
  if brk~="\n" then lines=0;count[brk]=(count[brk] or 0)+1 end
  at=bb+1
 end
 -- every Gen 1-5 text box shows two lines, even when this message used one
 L=math.max(L,2)
 -- the box break the source uses most ("\f" for a source that has none:
 -- every text box splits pages there; Gen 5 writes "\n\n\n")
 local best,bestN="\f",0
 for brk,n in pairs(count)do
  if n>bestN or (n==bestN and (brk=="\f" or (best~="\f" and brk<best))) then best,bestN=brk,n end
 end
 return math.max(W,1),L,best
end

function P.build(strings,terms)
 local texts,index,entries={},{},{}
 local function intern(body)
  local n=index[body]
  if not n then n=#texts+1;index[body]=n;texts[n]=body end
  return n
 end
 local byFirst={}
 for term,localized in pairs(terms or {})do
  local key=term:upper()
  if #key>=3 then
   local first=key:sub(1,1)
   byFirst[first]=byFirst[first] or {}
   byFirst[first][#byFirst[first]+1]={key=key,value=localized}
  end
 end
 for _,list in pairs(byFirst)do table.sort(list,function(a,b)return #a.key>#b.key end)end
 -- this game's dialogue box width: what nine in ten of its dialogue
 -- messages reach (Gen 2 ~18 characters, Gen 4/5 ~38)
 local widths={}
 for _,source in ipairs(strings)do
  if hasBoxes(source) and not layoutText(source) then widths[#widths+1]=(boxOf(source)) end
 end
 table.sort(widths)
 local dialogWidth=#widths>=20 and widths[math.floor(#widths*0.9)] or nil
 -- protected names in a run of plain text -> fragments of {text} / {name}
 local function names(segment,out)
  local upper=segment:upper()
  local start,at=1,1
  while at<=#segment do
   local hit
   if at==1 or not upper:sub(at-1,at-1):match("[%w]")then
    for _,entry in ipairs(byFirst[upper:sub(at,at)] or {})do
     local finish=at+#entry.key-1
     if upper:sub(at,finish)==entry.key and (finish==#upper or not upper:sub(finish+1,finish+1):match("[%w]"))then hit=entry;break end
    end
   end
   if hit then
    if at>start then out[#out+1]={text=segment:sub(start,at-1)} end
    out[#out+1]={name=hit.value}
    at=at+#hit.key;start=at
   else at=at+1 end
  end
  if start<=#segment then out[#out+1]={text=segment:sub(start)} end
 end
 -- one paragraph's atoms -> a model text with placeholders, or a literal
 local function paragraph(atoms,lead,innerBox)
  local p={lead=lead,innerBox=innerBox}
  local first,last=1,#atoms
  -- waits / colours at the edges stay outside; a name or number at the
  -- edge ("{VAR1} used Feint!") is part of the sentence the model sees
  local function edge(a) return (a.code and P.codeWidth(a.code)==0) or a.space or (a.text and a.text:match("^%s*$")) end
  while first<=last and edge(atoms[first])do first=first+1 end
  while last>=first and edge(atoms[last])do last=last-1 end
  local pre,post={}, {}
  for i=1,first-1 do pre[#pre+1]=atoms[i].code or atoms[i].text or "" end
  for i=last+1,#atoms do post[#post+1]=atoms[i].code or atoms[i].text or "" end
  -- an indented line keeps its indent ("   MARKET")
  local lead_,trail_="",""
  if first<=last and atoms[first].text then lead_=atoms[first].text:match("^%s*") end
  if first<=last and atoms[last].text then trail_=atoms[last].text:match("%s*$") end
  p.prefix,p.suffix=table.concat(pre)..lead_,trail_..table.concat(post)
  -- text runs are joined before the names are looked up, so a name the box
  -- split ("MAX\nREVIVE") is still found
  local frags,run={}, {}
  local function flushRun() if #run>0 then names(table.concat(run),frags);run={} end end
  for i=first,last do
   local a=atoms[i]
   if a.code then flushRun();frags[#frags+1]={code=a.code}
   elseif a.space then run[#run+1]=" "
   else
    local t=a.text
    if i==first then t=t:sub(#lead_+1) end
    if i==last then t=t:sub(1,#t-#trail_) end
    run[#run+1]=t
   end
  end
  flushRun()
  -- the source paragraph as it reads, for a fallback
  local srcParts={}
  for i=first,last do local a=atoms[i];srcParts[#srcParts+1]=a.code or (a.space and " ") or a.text end
  p.original=(table.concat(srcParts):gsub("%s+"," "))
  local plainText={}
  for _,f in ipairs(frags)do if f.text then plainText[#plainText+1]=f.text end end
  local plain=table.concat(plainText)
  if not P.hasWords(plain) then
   -- nothing a model could translate ("...", "{VAR1}!"): kept as it is
   p.literal=true;p.frags=frags;return p
  end
  local hasLower=plain:find("%l")~=nil
  p.upper=not hasLower and select(2,plain:gsub("%u",""))>=2
  local out,holders,native={}, {}, {}
  local nativeOk=false
  for _,f in ipairs(frags)do
   if f.text then
    local t=p.upper and f.text or P.softCaps(f.text)
    -- Gen 1/2's "--" dash sent the Japanese model into a loop: a spaced
    -- hyphen reads the same to every model
    t=t:gsub("%s*%-%-+%s*"," - ")
    out[#out+1]=t;native[#native+1]=t
   else
    local n=#holders+1
    holders[n]={value=f.code or f.name,code=f.code~=nil}
    out[#out+1]=P.marker(n)
    if f.name then native[#native+1]=f.name;nativeOk=true else native[#native+1]=P.marker(n) end
   end
  end
  local body=(table.concat(out):gsub("%s+"," "):gsub("^ ",""):gsub(" $",""))
  if p.upper then body=P.sentenceCase(body) end
  p.holders=holders
  p.index=intern(body)
  if nativeOk then
   -- the same sentence with the official names written in: it reads best
   -- when the model keeps them (the first plan's "preferred" text)
   local nb=(table.concat(native):gsub("%s+"," "):gsub("^ ",""):gsub(" $",""))
   if p.upper then nb=P.sentenceCase(nb) end
   p.native=intern(nb)
  end
  return p
 end
 for _,source in ipairs(strings)do
  local entry={source=source,paras={}}
  if terms and terms[source] then
   entry.literal=terms[source]
  elseif P.foreign(source) then
   entry.literal=source
  else
   local layout=layoutText(source)
   entry.width,entry.lines,entry.box=boxOf(source)
   -- a dialogue message (it has box breaks) may use the game's full box
   -- width even where its own lines were short ("Looker: Hello.")
   if entry.width and dialogWidth and hasBoxes(source) then entry.width=math.max(entry.width,dialogWidth) end
   if layout then entry.width=nil end
   local atoms,lead,innerBox={},nil,nil
   local function close(brk)
    entry.paras[#entry.paras+1]=paragraph(atoms,lead,innerBox)
    atoms,lead,innerBox={},brk,nil
   end
   local function soFar()
    local t={} for _,a in ipairs(atoms)do if a.text then t[#t+1]=a.text end end
    return table.concat(t)
   end
   local i=1
   while i<=#source do
    local a,b,kind=nextToken(source,i)
    local segment=source:sub(i,a and a-1 or #source)
    if #segment>0 then atoms[#atoms+1]={text=segment} end
    if not a then break end
    local tok=source:sub(a,b)
    if kind=="code" then atoms[#atoms+1]={code=tok}
    else
     local before=soFar()
     local na=nextToken(source,b+1)
     local nextText=source:sub(b+1,na and na-1 or #source)
     local heading=before:find("%a") and not before:find("%l") and nextText:find("^%s*%u%l")
     if layout or (kind=="box" and endsSentence(before)) or heading or not before:find("%S") then
      close(tok)
     elseif before:find("%a%-$") and nextText:find("^%l") then
      -- "any-\nwhere": a word the box split goes back together
      if kind=="box" then innerBox=innerBox or tok end
     else
      atoms[#atoms+1]={space=true}
      if kind=="box" then innerBox=innerBox or tok end
     end
    end
    i=b+1
   end
   close(nil)
  end
  entries[#entries+1]=entry
 end
 return {texts=texts,entries=entries,version=P.VERSION}
end

-- ---------------------------------------------------------------- finish
-- one paragraph's translation -> tokens, or nil + why
local function restore(p,text,codesOnly,src)
 if type(text)~="string" or text:find("[{}\f\v\r\n]") then return nil,"control token" end
 if src and P.degenerate(text,src) then return nil,"not a translation" end
 text=text:gsub("%s+"," ")
 -- find every placeholder exactly once (codesOnly: the names are written
 -- out in this text already, only the codes' placeholders are left)
 local spots={}
 for n,h in ipairs(p.holders)do
  if h.code or not codesOnly then
   local a,b=P.find(text,n)
   if not a then return nil,"lost placeholder "..n end
   local a2=P.find(text:sub(b+1),n)
   if a2 then return nil,"doubled placeholder "..n end
   spots[#spots+1]={a=a,b=b,h=h}
  end
 end
 table.sort(spots,function(x,y)return x.a<y.a end)
 if p.upper then
  -- capitals for the text, not for the codes / names put back below
  local pieces,at={},1
  for _,s in ipairs(spots)do pieces[#pieces+1]=P.upper(text:sub(at,s.a-1));pieces[#pieces+1]=text:sub(s.a,s.b);at=s.b+1 end
  pieces[#pieces+1]=P.upper(text:sub(at))
  text=table.concat(pieces)
 end
 local tokens,at={},1
 for _,s in ipairs(spots)do
  textTokens(text:sub(at,s.a-1),tokens)
  local v=s.h.value
  tokens[#tokens+1]={text=v,width=s.h.code and P.codeWidth(v) or ulen(v),stick=false}
  at=s.b+1
 end
 textTokens(text:sub(at),tokens)
 while tokens[1] and tokens[1].space do table.remove(tokens,1) end
 while tokens[#tokens] and tokens[#tokens].space do table.remove(tokens) end
 return tokens
end
local function literalTokens(p)
 local tokens={}
 for _,f in ipairs(p.frags or {})do
  if f.code then tokens[#tokens+1]={text=f.code,width=P.codeWidth(f.code)}
  elseif f.name then tokens[#tokens+1]={text=f.name,width=ulen(f.name)}
  else textTokens(f.text,tokens) end
 end
 while tokens[1] and tokens[1].space do table.remove(tokens,1) end
 while tokens[#tokens] and tokens[#tokens].space do table.remove(tokens) end
 return tokens
end
local function sourceTokens(p)
 local tokens={}
 local s=p.original or ""
 local i=1
 while i<=#s do
  local a,b=s:find("{[^}]*}",i)
  local fa,fb=s:find("%%[-+ #0]*%d*%.?%d*[cdeEfgGiouXxsq%%]",i)
  if fa and (not a or fa<a)then a,b=fa,fb end
  textTokens(s:sub(i,a and a-1 or #s),tokens)
  if not a then break end
  tokens[#tokens+1]={text=s:sub(a,b),width=P.codeWidth(s:sub(a,b))};i=b+1
 end
 return tokens
end

function P.finish(plan,translations,allowFallback)
 assert(#translations==#plan.texts,"Translation response is incomplete")
 local catalog={}
 local fallback=0
 for _,entry in ipairs(plan.entries)do
  if entry.literal then catalog[entry.source]=entry.literal
  else
   local failed=false
   local out={}
   local inBox=0
   local L=entry.lines or 1
   local boxBreak=entry.box or "\f"
   for k,p in ipairs(entry.paras)do
    local tokens
    if p.literal then tokens=literalTokens(p)
    elseif p.index then
     local why
     if p.native then
      -- the sentence with the official names written in reads best; used
      -- when the model kept every name as given
      local nt=translations[p.native]
      local ok=type(nt)=="string"
      for _,h in ipairs(p.holders)do if not h.code and ok and not nt:find(h.value,1,true)then ok=false end end
      if ok then tokens=restore(p,nt,true,plan.texts[p.native]) end
     end
     if not tokens then tokens,why=restore(p,translations[p.index],false,plan.texts[p.index]) end
     if not tokens then
      if not allowFallback then error("Model changed a protected term: "..tostring(why)) end
      failed=true;tokens=sourceTokens(p)
     end
    else tokens={} end
    local lines
    -- a CJK glyph is one Game Boy tile, but about two letters wide in the
    -- GBA / DS games' proportional fonts (boxes of ~30-40 letters)
    if entry.width and entry.width>20 then
     for _,t in ipairs(tokens)do if t.cjk or (t.stick and t.text and #t.text>1) then t.width=2 end end
    end
    if entry.width and #tokens>0 then lines=P.wrapTokens(tokens,entry.width)
    else
     local t={} for _,tok in ipairs(tokens)do t[#t+1]=tok.space and " " or tok.text end
     lines={(table.concat(t))}
    end
    -- the break that led into this paragraph
    if k>1 then
     if p.lead=="\n" then
      -- a blank line is kept as it is, and a fresh page follows it
      if #tokens==0 then out[#out+1]="\n";inBox=0
      elseif entry.width and inBox>=L then out[#out+1]=boxBreak;inBox=0 else out[#out+1]="\n" end
     elseif p.lead then out[#out+1]=p.lead;inBox=0 end
    end
    out[#out+1]=p.prefix or ""
    for j,line in ipairs(lines)do
     if j>1 then
      if inBox>=L then out[#out+1]=p.innerBox or boxBreak;inBox=0 else out[#out+1]="\n" end
     end
     out[#out+1]=line
     if line~="" or #lines>1 then inBox=inBox+1 end
    end
    out[#out+1]=p.suffix or ""
   end
   -- a trailing break the source ends on (Gen 4's closing wait) is kept
   catalog[entry.source]=table.concat(out)
   if failed then fallback=fallback+1 end
  end
 end
 return catalog,fallback
end
return P
