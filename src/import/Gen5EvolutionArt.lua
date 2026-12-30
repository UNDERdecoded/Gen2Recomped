-- BLACK AND WHITE'S EVOLUTION SCENE (overlay 195, shinka_demo*.c; the map is
-- scratch_claude/evolution_map.md): /a/1/8/2, the same in both games.
--
--   10  SPA "12_1": 9 emitters, 5 textures -- read by Gen4Particle unchanged
--       (the header arithmetic and version are Platinum's), fired on the
--       scene's frame table _02208ED0: 0-4 at 0, 5-6 at 500, 7 at 755, 8 at 783
--    8  BMD0 demo_sinka01: the cylinder of white light streaks round the
--       Pokemon (its own TEX0); 9 is the streaks' texture scroll
--  3-5  the letterbox: black bars 24 px deep top and bottom of main BG2
--
-- Written as `gen5_evolution` (emitters, texture bits, the model packed the
-- way the battle field's are) with the particle and model textures as PNGs.

local E = {}

E.PATH = "/a/1/8/2"
E.PARTICLES = 10
E.MODEL = 8
E.SCHEDULE = { { 0, { 0, 1, 2, 3, 4 } }, { 500, { 5, 6 } }, { 755, { 7 } }, { 783, { 8 } } }

function E.build(x)
  local Narc = require("src.import.NarcArchive")
  local raw = x.rom:read(E.PATH)
  local arc = raw and Narc.parse(raw)
  if not arc then return nil end
  local P = require("src.import.Gen4Particle")
  local out = { images = {}, schedule = E.SCHEDULE, letterbox = 24,
                source = "ROM:/a/1/8/2 (10 particles, 8 cylinder model)" }
  local spa = arc:get(E.PARTICLES)
  if spa then
    out.emitters = P.emitters(spa)
    for i, texture in ipairs(P.textures(spa) or {}) do
      local entry = x:saveImage(("evolution5/particle_%d"):format(i - 1), P.rgba(texture))
      if entry then out.images[("particle_%d"):format(i - 1)] = entry end
    end
    -- each texture's repeat / flip bits, as Gen4EvolutionArt reads them
    local head = P.header(spa)
    if head then
      out.textures = {}
      local at = head.textureAt
      local function u32(o) local a, b, c, d = spa:byte(o + 1, o + 4); return d and a + b * 256 + c * 65536 + d * 16777216 end
      for i = 1, head.textures do
        local param, total = u32(at + 4), u32(at + 28)
        if not (param and total and total > 0) then break end
        local bits = math.floor(param / 4096) % 16
        out.textures[i] = { repeatS = bits % 2 == 1, repeatT = math.floor(bits / 2) % 2 == 1,
          flipS = math.floor(bits / 4) % 2 == 1, flipT = math.floor(bits / 8) % 2 == 1 }
        at = at + total
      end
    end
  end
  -- the cylinder
  local bytes = arc:get(E.MODEL)
  if bytes and bytes:sub(1, 4) == "BMD0" then
    local Nsbmd = require("src.import.Gen4Nsbmd")
    local Pack = require("src.import.Gen4ModelPack")
    local Models = require("src.import.Gen4Models")
    local parsed = Nsbmd.parse(bytes)
    local model = parsed and parsed.models and parsed.models[1]
    local packed = model and Pack.pack(model)
    if packed then
      local at = bytes:find("TEX0", 1, true)
      local tex = at and Models.parse(bytes, at - 1)
      local written = {}
      for _, shape in ipairs(packed.shapes) do
        local tname = shape.texture
        if tname and tex then
          if written[tname] == nil then
            written[tname] = false
            local index, palette
            for k, t in ipairs(tex.textures) do if t.name == tname then index = k end end
            for k, pl in ipairs(tex.palettes or {}) do if pl.name == shape.palette then palette = k end end
            local image = index and Models.decode(tex, bytes, index, palette or 1)
            local saved = image and x:saveImage("evolution5/" .. tname:gsub("[^%w_%-]", "_"), image)
            written[tname] = saved and saved.path or false
          end
          shape.image = written[tname] or nil
        end
      end
      out.model = packed
    end
  end
  -- -- g5evo2: the model's three animations, as the boat cutscene keeps them
  -- (Gen4BoatCutsceneArt): m9 BTA = both streak textures' V scroll (looped
  -- +1 a frame), m6 BCA = the climax (pasted01 grows and rises), m7 BMA = the
  -- climax's alphas (the streaks fade out, the inner white cylinder in).
  -- -- g5evo3: shipped -- RomImporter's Black / White revision carries
  -- gen5-evolution-anim-v1, so every BW cache re-imports once and gains
  -- `anims`. An older cache simply has no `anims` and Gen5EvolutionState
  -- draws the rest pose (orange model, no crash).
  if E.ANIMS_ON and out.model then out.anims = E.anims(arc) end
  return out
end

-- -- g5evo2: G5EVO2_IMPORT=0 leaves the animations out (the cache as before)
E.ANIMS_ON = (os.getenv and os.getenv("G5EVO2_IMPORT")) ~= "0"
E.BTA, E.BCA, E.BMA = 9, 6, 7

function E.anims(arc)
  local okA, Anim = pcall(require, "src.import.Gen4Anim")
  if not okA then return nil end
  local out = { records = {} }
  for _, m in ipairs({ E.BTA, E.BCA, E.BMA }) do
    local data = arc:get(m)
    local parsed = data and Anim.parse(data)
    local animation = parsed and parsed.animations and parsed.animations[1]
    if animation then
      local frames = math.max(1, tonumber(animation.frames) or 1)
      if parsed.kind == "BCA0" then
        local motion = { frames = frames, tracks = {} }
        for _, joint in ipairs(Anim.jointMatrices(data, animation) or {}) do
          motion.tracks[joint.index] = Anim.packTrack(joint.track)
        end
        out.motion = motion
      elseif parsed.kind == "BTA0" then
        out.records[#out.records + 1] = { kind = "BTA0", frames = frames, srt = Anim.textureSrt(data, animation) }
      elseif parsed.kind == "BMA0" then
        out.records[#out.records + 1] = { kind = "BMA0", frames = frames, colour = Anim.materialColour(data, animation) }
      end
    end
  end
  return out
end

return E
