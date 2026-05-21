-- manual-toc-full-hierarchy.lua
function Pandoc(doc)
  local blocks = doc.blocks
  local toc_idx = nil
  
  -- Find the Outline heading (level 2, exact text "Outline")
  for i, blk in ipairs(blocks) do
    if blk.t == "Header" and blk.level == 2 then
      local text = pandoc.utils.stringify(blk.content)
      if text == "Outline" then
        toc_idx = i
        break
      end
    end
  end
  
  if not toc_idx then
    return doc
  end
  
  -- Find where the Outline slide ends (next heading of level <= 2)
  local slide_end = #blocks + 1
  for i = toc_idx + 1, #blocks do
    if blocks[i].t == "Header" and blocks[i].level <= 2 then
      slide_end = i
      break
    end
  end
  
  -- Collect ALL headings AFTER the Outline slide, skipping .unlisted
  local headings = {}
  for i = slide_end, #blocks do
    local blk = blocks[i]
    if blk.t == "Header" then  -- any level
      -- Check for .unlisted class
      local unlisted = false
      if blk.classes then
        for _, cls in ipairs(blk.classes) do
          if cls == "unlisted" then
            unlisted = true
            break
          end
        end
      end
      if not unlisted then
        table.insert(headings, {
          level = blk.level,
          text = pandoc.utils.stringify(blk.content),
          id = blk.identifier
        })
      end
    end
  end
  
  -- Build TOC as a nested markdown list
  local toc_lines = {}
  for _, h in ipairs(headings) do
    -- Indent based on level-1 (level 1 → 0 spaces, level 2 → 2 spaces, etc.)
    local indent = string.rep("  ", h.level - 1)
    local link = string.format("[%s](#/%s)", h.text, h.id)
    table.insert(toc_lines, indent .. "- " .. link)
  end
  local toc_markdown = table.concat(toc_lines, "\n")
  local toc_div = pandoc.Div(pandoc.read(toc_markdown, "markdown").blocks)
  
  -- Rebuild blocks: keep everything before Outline heading,
  -- then Outline heading, then TOC div, then everything from slide_end onward
  local new_blocks = {}
  for i = 1, toc_idx do
    new_blocks[#new_blocks + 1] = blocks[i]
  end
  new_blocks[#new_blocks + 1] = toc_div
  for i = slide_end, #blocks do
    new_blocks[#new_blocks + 1] = blocks[i]
  end
  
  return pandoc.Pandoc(new_blocks, doc.meta)
end