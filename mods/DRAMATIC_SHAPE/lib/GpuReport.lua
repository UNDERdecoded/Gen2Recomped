-- voxfix1: WHICH GPU, AND WHICH CHECK FAILED, IN log.txt.
--
-- A player report: voxel mode ON turned the whole world very dark with no
-- colour, on one laptop, while the same ROM was fine on another. Every GPU
-- feature check in this mod used to fail SILENTLY -- a shader that would not
-- compile kept its error to itself, a refused canvas just became `false` --
-- so log.txt carried nothing that could tell which chip ran the game (an
-- Optimus laptop may run LOVE on its Intel iGPU OR its NVIDIA card) or what
-- went wrong on it. This module is the one place that says so:
--
--   [warn] voxel gpu: OpenGL | 4.6.0 - Build ... | Intel | Intel(R) UHD ...
--   [warn] voxel gpu check FAILED: <check>: <detail>
--
-- Lines go through Logger and are FLUSHED at once (Logger buffers 64 lines
-- and a session that ends in a crash or a force-quit would otherwise lose
-- them). Each check reports once per session.
local V = ...
local R = { said = {}, failed = {} }

local function logger()
  local ok, L = pcall(require, "src.core.Logger")
  return ok and L or nil
end

local function emit(fmt, ...)
  local L = logger()
  local ok, line = pcall(string.format, fmt, ...)
  if not ok then line = tostring(fmt) end
  if L then
    pcall(L.warn, "%s", line)
    pcall(L.flush)
  else
    print("[warn] " .. line)
  end
end

-- "OpenGL | 3.3.0 NVIDIA 591.86 | NVIDIA Corporation | GeForce ..." or "?"
function R.renderer()
  local g = love and love.graphics
  if not (g and g.getRendererInfo) then return "?" end
  local ok, name, version, vendor, device = pcall(g.getRendererInfo)
  if not ok then return "?" end
  return table.concat({ tostring(name), tostring(version), tostring(vendor), tostring(device) }, " | ")
end

-- The GPU line plus the capabilities the voxel path leans on, once.
function R.describe()
  if R.said.describe then return end
  R.said.describe = true
  local g = love and love.graphics
  local caps, limits = {}, {}
  if g and g.getSupported then
    local ok, t = pcall(g.getSupported)
    if ok and type(t) == "table" then
      for _, k in ipairs({ "shaderderivatives", "glsl3", "instancing", "multicanvasformats", "fullnpot", "lighten" }) do
        if t[k] ~= nil then caps[#caps + 1] = k .. "=" .. tostring(t[k]) end
      end
    end
  end
  if g and g.getSystemLimits then
    local ok, t = pcall(g.getSystemLimits)
    if ok and type(t) == "table" then
      for _, k in ipairs({ "texturesize", "multicanvas", "canvasmsaa" }) do
        if t[k] ~= nil then limits[#limits + 1] = k .. "=" .. tostring(t[k]) end
      end
    end
  end
  local formats = {}
  if g and g.getCanvasFormats then
    local ok, t = pcall(g.getCanvasFormats, true)
    if ok and type(t) == "table" then
      for _, k in ipairs({ "normal", "depth24", "depth24stencil8", "depth32f", "depth16" }) do
        formats[#formats + 1] = k .. "=" .. tostring(t[k])
      end
    end
  end
  -- voxfix3: the display density and framebuffer size too -- a canvas made
  -- without dpiscale = 1 is density^2 too big, which only a phone shows
  if g and g.getDPIScale and g.getPixelDimensions then
    local okD, dpi = pcall(g.getDPIScale)
    local okP, pw, ph = pcall(g.getPixelDimensions)
    if okD and okP then limits[#limits + 1] = ("dpiscale=%s framebuffer=%sx%s"):format(tostring(dpi), tostring(pw), tostring(ph)) end
  end
  emit("voxel gpu: %s", R.renderer())
  emit("voxel gpu caps: %s; limits: %s; readable canvas formats: %s",
       table.concat(caps, " "), table.concat(limits, " "), table.concat(formats, " "))
end

-- A feature check that failed, with what the driver said. Once per check.
function R.fail(check, detail)
  R.failed[check] = tostring(detail or "")
  if R.said["fail:" .. check] then return end
  R.said["fail:" .. check] = true
  R.describe()
  local d = tostring(detail or ""):gsub("%s+", " ")
  if #d > 400 then d = d:sub(1, 400) .. "..." end
  emit("voxel gpu check FAILED: %s: %s", tostring(check), d)
end

-- A check that passed or a fallback that was chosen, once (for the log only).
function R.note(check, detail)
  if R.said["note:" .. check] then return end
  R.said["note:" .. check] = true
  R.describe()
  emit("voxel gpu: %s: %s", tostring(check), tostring(detail or "ok"))
end

return R
