-- -- tr3: AN OPTIONAL BIGGER OFFLINE MODEL (desktop helper only).
--
-- The default models (Argos, ~100 MB a language pair) are small and fast and
-- stay the default.  Their weak spot is long sentences and the paragraphs the
-- planner had to give back in English (a lost placeholder, a run of "?????").
-- A many-language model (NLLB-200 / M2M-100, CTranslate2 format) does those
-- better, at several times the size.  The player chooses to download one in
-- the launcher, sees its size and licence first, and confirms; nothing is
-- downloaded otherwise.
--
-- When one is installed and switched on, the worker sends the helper
--   * long paragraphs (Routing.LONG_CHARS / LONG_WORDS) to the bigger model,
--   * then every paragraph whose small-model result failed the planner's
--     checks, in a second pass to the bigger model;
-- the helper falls back to the small model for any line the bigger one
-- can't do (load error, unknown language, bad output).
--
-- Installed layout (the player's save folder):
--   translations/models/big/<id>/bigmodel.json    { id, family, tokenizer, model }
--   translations/models/big/<id>/<model>/model.bin (+ config.json, shared_vocabulary.*)
--   translations/models/big/<id>/<tokenizer>      (SentencePiece)

local BigModel = {}

BigModel.ROOT = "translations/models/big"

-- The candidates.  url/sha256 stay nil until the project owner approves a
-- download source; a candidate without them is shown but can't be fetched.
BigModel.CANDIDATES = {
  { id = "m2m100-418m-ct2-int8", family = "m2m100", name = "M2M-100 418M",
    source = "facebook/m2m100_418M (Meta AI), converted to CTranslate2 int8",
    licence = "MIT", approxBytes = 500 * 1024 * 1024, url = nil, sha256 = nil },
  { id = "nllb-200-distilled-600m-ct2-int8", family = "nllb", name = "NLLB-200 distilled 600M",
    source = "facebook/nllb-200-distilled-600M (Meta AI), converted to CTranslate2 int8",
    licence = "CC-BY-NC-4.0 (non-commercial use only)", approxBytes = 640 * 1024 * 1024, url = nil, sha256 = nil },
}

-- launcher language code -> the model's own language token
BigModel.CODES = {
  nllb = { en = "eng_Latn", fr = "fra_Latn", de = "deu_Latn", es = "spa_Latn", it = "ita_Latn", pt = "por_Latn",
           pb = "por_Latn", nl = "nld_Latn", pl = "pol_Latn", cs = "ces_Latn", da = "dan_Latn", sv = "swe_Latn",
           fi = "fin_Latn", el = "ell_Grek", ro = "ron_Latn", hu = "hun_Latn", tr = "tur_Latn", nb = "nob_Latn",
           bg = "bul_Cyrl", sk = "slk_Latn", sl = "slv_Latn", ca = "cat_Latn", uk = "ukr_Cyrl", ru = "rus_Cyrl",
           ja = "jpn_Jpan", zh = "zho_Hans", ko = "kor_Hang" },
  m2m100 = { en = "__en__", fr = "__fr__", de = "__de__", es = "__es__", it = "__it__", pt = "__pt__",
             pb = "__pt__", nl = "__nl__", pl = "__pl__", cs = "__cs__", da = "__da__", sv = "__sv__",
             fi = "__fi__", el = "__el__", ro = "__ro__", hu = "__hu__", tr = "__tr__", nb = "__no__",
             bg = "__bg__", sk = "__sk__", sl = "__sl__", ca = "__ca__", uk = "__uk__", ru = "__ru__",
             ja = "__ja__", zh = "__zh__", ko = "__ko__" },
}

-- what counts as long enough to send to the bigger model
BigModel.LONG_CHARS = 140
BigModel.LONG_WORDS = 24

function BigModel.candidate(id)
  for _, c in ipairs(BigModel.CANDIDATES) do if c.id == id then return c end end
  return nil
end

function BigModel.dir(id) return BigModel.ROOT .. "/" .. id end

-- The platform question: the helper process only runs on desktop.
function BigModel.supported()
  local os_ = love and love.system and love.system.getOS and love.system.getOS() or "Windows"
  return os_ == "Windows" or os_ == "Linux" or os_ == "OS X"
end

-- The installed bigger model's description, or nil.  (love.filesystem only:
-- also works from the worker thread.)
function BigModel.installed()
  local Json = require("src.link.Json")
  local items = love.filesystem.getDirectoryItems and love.filesystem.getDirectoryItems(BigModel.ROOT) or {}
  table.sort(items)
  for _, id in ipairs(items) do
    local base = BigModel.dir(id)
    local ok, info = pcall(Json.decode, love.filesystem.read(base .. "/bigmodel.json") or "")
    if ok and type(info) == "table" and (info.family == "nllb" or info.family == "m2m100") then
      local model = type(info.model) == "string" and info.model or "model"
      local tok = type(info.tokenizer) == "string" and info.tokenizer or "sentencepiece.model"
      if not (model:find("%.%.") or tok:find("%.%.")) and love.filesystem.getInfo(base .. "/" .. model .. "/model.bin")
         and love.filesystem.getInfo(base .. "/" .. tok) then
        return { id = id, family = info.family, model = model, tokenizer = tok,
                 name = type(info.name) == "string" and info.name or id, dir = base }
      end
    end
  end
  return nil
end

-- The helper request's "big" field for this job, or nil (not installed, off,
-- or a language the model has no token for).  `save` = the save directory.
function BigModel.request(options, source, target, save)
  options = type(options) == "table" and options or {}
  if (options.translationBigModel or "auto") == "off" then return nil end
  if not BigModel.supported() then return nil end
  local m = BigModel.installed()
  if not m then return nil end
  local codes = BigModel.CODES[m.family]
  local src, tgt = codes[source], codes[target]
  if not (src and tgt) then return nil end
  return { dir = save .. "/" .. m.dir, family = m.family, model = m.model, tokenizer = m.tokenizer,
           src = src, tgt = tgt, name = m.name }
end

-- ---------------------------------------------------------------- routing
local CHAR = "[%z\1-\127\194-\244][\128-\191]*"
local function ulen(s) local n = 0 for _ in s:gmatch(CHAR) do n = n + 1 end return n end

function BigModel.isLong(text)
  if type(text) ~= "string" then return false end
  local words = select(2, text:gsub("%S+", ""))
  return ulen(text) >= BigModel.LONG_CHARS or words >= BigModel.LONG_WORDS
end

-- plan texts -> sorted list of indices for the bigger model's first pass
function BigModel.route(texts)
  local out = {}
  for i, t in ipairs(texts or {}) do if BigModel.isLong(t) then out[#out + 1] = i end end
  return out
end

-- Would the planner give this result back in English?  The same checks
-- PlanV2.finish makes on a paragraph: every placeholder ("ZX1") once, no
-- control token, not degenerate.
function BigModel.failed(sourceText, result, Plan)
  if type(result) ~= "string" or result == "" then return true end
  if result:find("[{}\f\v]") then return true end
  Plan = Plan or require("src.translation.Plan")
  if Plan.degenerate and Plan.degenerate(result, sourceText) then return true end
  if Plan.find then
    for n in sourceText:gmatch("ZX(%d+)") do
      local a, b = Plan.find(result, tonumber(n))
      if not a or Plan.find(result:sub(b + 1), tonumber(n)) then return true end
    end
  end
  return false
end

-- indices whose result failed, leaving out those the bigger model already had
function BigModel.failedIndices(texts, results, skip, Plan)
  local out = {}
  local done = {}
  for _, i in ipairs(skip or {}) do done[i] = true end
  for i, t in ipairs(texts or {}) do
    if not done[i] and BigModel.failed(t, results[i], Plan) then out[#out + 1] = i end
  end
  return out
end

-- Put the second pass's results in where they pass the checks.
-- -> number replaced
function BigModel.merge(texts, results, indices, retry, Plan)
  local n = 0
  for k, i in ipairs(indices) do
    local r = retry and retry[k]
    if type(r) == "string" and not BigModel.failed(texts[i], r, Plan) then results[i] = r; n = n + 1 end
  end
  return n
end

-- ---------------------------------------------------------------- launcher
local function mb(bytes) return math.floor((bytes or 0) / (1024 * 1024) + 0.5) end
BigModel.mb = mb

-- What the confirm step tells the player before anything is fetched.
function BigModel.confirmText(c)
  return ("Download %s (about %d MB) from %s? Licence: %s. It is stored in your save folder (translations/models/big) "
    .. "and used for long and failed sentences; the standard models stay the default."):format(c.name, mb(c.approxBytes), c.source, c.licence)
end

-- A candidate can be fetched only once a download source has been approved.
function BigModel.downloadable(c) return type(c.url) == "string" and c.url:match("^https://") and type(c.sha256) == "string" end

-- Remove an installed bigger model (the player's choice).
function BigModel.remove(id)
  local function rm(rel)
    local info = love.filesystem.getInfo(rel)
    if info and info.type == "directory" then
      for _, child in ipairs(love.filesystem.getDirectoryItems(rel)) do rm(rel .. "/" .. child) end
    end
    love.filesystem.remove(rel)
  end
  if type(id) == "string" and id:match("^[%w_%-%.]+$") and not id:find("%.%.") then rm(BigModel.dir(id)) end
end

return BigModel
