-- POLISHED CRYSTAL'S "THIS" TEXT COMMANDS.
--
-- `writethistext`, `jumpthistext`, `jumpthistextfaceplayer` and
-- `jumpthisopenedtext` take no operand: the text is the bytes standing right
-- after the opcode, the way polishedcrystal's scripts are written
--
--     writethistext
--         text "Here's the Hive"
--         line "Badge!"
--         done
--     playsound SFX_GET_BADGE
--
-- The decoder used to read those bytes as more bytecode, so the line was lost
-- (the box printed nothing: 679 of the static audit's unresolved text ids) and,
-- for writethistext, the text decoded as garbage commands after it.  The jump
-- forms end the script anyway; writethistext resumes after the text.
--
-- The text itself is registered through the extractor's own text path
-- (gen2RegisterScriptText), so it lands in text.lua like any `writetext`
-- target.  This module only has to say where the text ENDS:
--
--   * a plain run ends at its terminator ($52/$53/$54, POLISHED_TEXT_ENDS),
--     one byte past it;
--   * TX_COMPRESSED ($5D) runs to the Huffman terminator, and the decoder
--     already returns the address just past the last byte it consumed;
--   * TX_RAM / TX_DECIMAL / TX_SOUND carry 2 / 3 / 1 operand bytes.
--
-- Anything else (TX_FAR, TX_ASM, a run off the bank) answers nil and the
-- caller keeps the old behaviour of stopping the walk there.
local Inline = {}

Inline.OPS = {
  writethistext = "resume",
  jumpthistext = "end",
  jumpthistextfaceplayer = "end",
  jumpthisopenedtext = "end",
}

function Inline.textEnd(extractor, bank, address)
  local E = getmetatable(extractor).__index
  local ends = E.POLISHED_TEXT_ENDS or {}
  local compressed = E.POLISHED_TX_COMPRESSED
  local rom = extractor.rom
  local limit = bank == 0 and 0x4000 or 0x8000
  local pc = address
  for _ = 1, 4096 do
    if pc >= limit then return nil end
    local ok, b = pcall(rom.byte, rom, bank, pc)
    if not ok then return nil end
    if ends[b] then return pc + 1 end
    if b == 0x01 then pc = pc + 3
    elseif b == 0x04 then pc = pc + 4
    elseif b == 0x06 then pc = pc + 2
    elseif b == compressed then
      local okD, out, after, ended = pcall(extractor.gen2PolishedDecompressText,
                                           extractor, bank, pc + 1)
      if not (okD and out and after) then return nil end
      -- r142: a run that ends in `@` ($53) hands back to the text commands
      -- (the same rule gen2PolishedText follows): "<PLAYER> earned" $53, then
      -- text_ram wStringBuffer1, " BP!", done.  Stopping at the first run
      -- resumed the script walk inside the text, so the battle room's
      -- .AskNextBattle decoded as a garbage farscall and the run ended there.
      if ended == 0x53 and after > pc then pc = after else return after end
    elseif b == 0x03 or b == E.POLISHED_TX_FAR then
      return nil
    else
      pc = pc + 1
    end
  end
  return nil
end

-- Fills row[2] with the inline text's id.  Returns the address the walk
-- resumes at for writethistext, or nil to leave pc alone.
function Inline.apply(extractor, name, row, bank, pc)
  local mode = Inline.OPS[name]
  if not mode or (row[2] ~= nil and row[2] ~= "") then return nil end
  if extractor:layout("huffmanText", 0) == 0 then return nil end
  local stop = Inline.textEnd(extractor, bank, pc)
  if not stop then return nil end
  local id = extractor:gen2RegisterScriptText(bank, pc)
  if id == nil or id == "" then return nil end
  row[2] = id
  if mode == "resume" then return stop end
  return nil
end

return Inline
