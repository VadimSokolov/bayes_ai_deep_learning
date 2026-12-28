-- misc/table-numbers.lua
-- PDF only. LaTeX steps the table counter for every longtable, also for one without a caption, so the numbers of the
-- captioned tables jump. A table without a caption is put into a group that starts with \NoCaptionTable
-- (misc/preamble.tex), which takes the step back and gives the table an anchor of its own.
-- Quarto adds the caption of a labelled table at the very end, so a table in one of its float nodes, or in a div with a
-- tbl- id or a tbl-cap, counts as captioned. In a panel (layout) nothing may be added between the outputs, so the steps
-- are taken back after the panel.
--
-- The second job of this file: a short table stays on one page. A longtable breaks wherever the page ends, which leaves
-- one row, or the bare rules, on the next page. \KeepTable{n} (misc/preamble.tex) in front of a table of n lines starts a
-- new page when the rest of the page is shorter. A table longer than SHORT may break, but not in its first rows.
--
-- The third job: long texts side by side (layout-ncol) cannot break over a page. With the class stack-in-pdf they stand one
-- below the other in the PDF and side by side in the online edition.
--
-- The fourth job: blocks side by side with layout-valign="top" hang from their upper edge. Quarto 1.8 centres them, and [t]
-- alone, which later versions write, aligns the first line of text, not a picture or a coloured box (\TopPanel in misc/preamble.tex).
--
-- The fifth job: more pieces that a page break should not cut. A listing or a printed output of at most LISTING lines and a short
-- box (callout) stay on one page, the line that announces them goes with them; a title in italics stays with the text below it;
-- the first item of a list does not stand alone at the foot of a page and the last one not alone at the top, when it is one line;
-- a figure that waits for the next page does not come into the middle of a listing or among the exercises, and at most one waits
-- when a section begins.
-- A file name or an address in code type may break after a slash.
if not FORMAT:match("latex") then
  return {}
end

local SHORT = 17  -- a third of the page
local LISTING = 14
local CHARS = 78  -- characters in a line of the text block
local CODE = 84   -- characters in a line of code

local function is_top(el)
  if el.attributes["layout-valign"] == "top" then
    return true
  end
  if el.attributes["__quarto_custom_type"] ~= "FloatRefTarget" then
    return false
  end
  local ok, data = pcall(function() return quarto._quarto.ast.resolve_custom_data(el) end)
  return ok and data ~= nil and data.attributes ~= nil and data.attributes["layout-valign"] == "top"
end

local function has_caption(el)
  local kind = el.attributes["__quarto_custom_type"]
  if kind == "FloatRefTarget" then
    return true
  end
  if el.identifier:match("^tbl%-") or el.identifier:match("^fig%-") then
    return true
  end
  for k in pairs(el.attributes) do
    if k:match("^tbl%-") and k ~= "tbl-colwidths" then
      return true
    end
  end
  return false
end

local walk

-- An item of one line.
local function is_line(item)
  return #item == 1 and (item[1].t == "Plain" or item[1].t == "Para") and (utf8.len(pandoc.utils.stringify(item[1])) or 0) <= CHARS - 8
end

local function walk_items(items, skip)
  local out = pandoc.List()
  for _, blocks in ipairs(items) do
    out:insert(walk(blocks, skip))
  end
  local n = #out
  if n > 1 and not skip then
    local first, last = is_line(out[1]), is_line(out[n])
    if first or n == 2 and last then
      out[1]:insert(pandoc.RawBlock("latex", "\\KeepItem"))
    end
    if n > 2 then
      if first then
        out[2]:insert(pandoc.RawBlock("latex", "\\FreeItem"))
      end
      if last then
        out[n - 1]:insert(pandoc.RawBlock("latex", "\\KeepItem"))
      end
    end
  end
  return out
end

-- Number of tables without a caption in a panel of several outputs side by side.
local function count_in_panel(el)
  local n = 0
  el:walk({
    traverse = "topdown",
    Div = function(d)
      if d.attributes["__quarto_custom_type"] == "FloatRefTarget" or d.identifier:match("^tbl%-") then
        return d, false
      end
    end,
    Table = function(t)
      if #t.caption.long == 0 then
        n = n + 1
      end
    end,
  })
  return n
end

local function is_panel(el)
  if el.attributes["__quarto_custom_type"] == "PanelLayout" then
    return true
  end
  for k in pairs(el.attributes) do
    if k == "layout" or k == "layout-ncol" or k == "layout-nrow" then -- not layout-align, which every cell of R has
      return true
    end
  end
  return false
end

-- Printed characters of a cell; a command of a formula counts as one.
local function cell_length(c)
  local d = pandoc.Div(c.contents):walk({
    Math = function(m)
      return pandoc.Str((m.text:gsub("\\%a+", "x"):gsub("[{}%^_%s\\]", "")))
    end,
  })
  return utf8.len(pandoc.utils.stringify(d)) or 0
end

-- Height of a table in lines: a cell of a column with a given width is set as a paragraph.
local function table_lines(t)
  local n = 0
  local function rows(list)
    for _, r in ipairs(list) do
      local high = 1
      for i, c in ipairs(r.cells) do
        local w = t.colspecs[i] and t.colspecs[i][2]
        if type(w) == "number" and w > 0 then
          high = math.max(high, math.ceil(cell_length(c) * 1.1 / (w * CHARS)))
        end
      end
      n = n + high
    end
  end
  rows(t.head.rows)
  for _, body in ipairs(t.bodies) do
    rows(body.head)
    rows(body.body)
  end
  rows(t.foot.rows)
  return n
end

-- Lines of the only table in a captioned div, with the code printed above it; nil when there is more or something else.
local function lines_in_div(el)
  local tables, n, other = 0, 0, false
  el:walk({
    Table = function(t)
      tables = tables + 1
      n = n + table_lines(t)
    end,
    CodeBlock = function(c)
      local _, k = c.text:gsub("\n", "")
      n = n + k + 2
    end,
    Image = function()
      other = true
    end,
  })
  if tables == 1 and not other then
    return n
  end
end

-- A paragraph in italics of at most one line, perhaps with a citation, is the title of an example. Marks for the index do not count.
local function is_title(b)
  if not b or b.t ~= "Para" then
    return false
  end
  local title = false
  for _, x in ipairs(b.content) do
    local mark = x.t == "RawInline" and x.text:find("\\index{", 1, true)
    if x.t == "Emph" and not title then
      title = true
    elseif not mark and not (title and (x.t == "Space" or x.t == "Cite" or x.t == "SoftBreak")) then
      return false
    end
  end
  return title and (utf8.len(pandoc.utils.stringify(b)) or 0) <= CHARS
end

local function is_formula(x)
  return x ~= nil and x.t == "Math" and x.mathtype == "DisplayMath"
end

-- Lines of a paragraph that announces what follows it: at most two, or at most four when it ends with a colon. The only item of a
-- list counts as such a paragraph (question a of an exercise and its table).
local function announcing_lines(b)
  if is_title(b) then
    return 2
  end
  if b and (b.t == "OrderedList" or b.t == "BulletList") and #b.content == 1 and #b.content[1] == 1 then
    b = b.content[1][1]
  end
  if b and (b.t == "Para" or b.t == "Plain") and #b.content > 0 and not b.content:find_if(is_formula) then
    local text = pandoc.utils.stringify(b):gsub("%s+$", "")
    local n = math.ceil((utf8.len(text) or 0) / CHARS)
    if n > 0 and (n <= 2 or n <= 4 and text:sub(-1) == ":") then
      return n + 1
    end
  end
  return 0
end

-- A short text after the last formula of a paragraph becomes a paragraph of its own, so that it can go with what it announces. The
-- end of a sentence stays with its formula: the text has to begin with a capital letter.
local function split_after_formula(out)
  local b = out[#out]
  if not b or b.t ~= "Para" then
    return
  end
  local last = 0
  for i, x in ipairs(b.content) do
    if is_formula(x) then
      last = i
    end
  end
  local head, rest = pandoc.Inlines({}), pandoc.Inlines({})
  for i, x in ipairs(b.content) do
    if i <= last then
      head:insert(x)
    elseif #rest > 0 or x.t ~= "Space" and x.t ~= "SoftBreak" then
      rest:insert(x)
    end
  end
  local new = #rest > 0 and rest[1].t == "Str" and rest[1].text:match("^%u")
  if last > 0 and new and announcing_lines(pandoc.Para(rest)) > 0 then
    out[#out] = pandoc.Para(head)
    out:insert(pandoc.Para(rest))
  end
end

-- Lines of a listing; a long line is broken.
local function code_lines(c)
  local n = 0
  for l in (c.text .. "\n"):gmatch("(.-)\n") do
    n = n + math.max(1, math.ceil((utf8.len(l) or #l) / CODE))
  end
  return n
end

-- Lines of a box with a title (callout).
local function box_lines(el)
  local n = 2
  el:walk({
    Para = function(p) n = n + math.ceil((utf8.len(pandoc.utils.stringify(p)) or 0) / (CHARS - 4)) + 1 end,
    Plain = function(p) n = n + math.ceil((utf8.len(pandoc.utils.stringify(p)) or 0) / (CHARS - 4)) end,
    CodeBlock = function(c) n = n + code_lines(c) + 1 end,
    Table = function() n = n + 100 end,
    Image = function() n = n + 100 end,
    Math = function(m) if m.mathtype == "DisplayMath" then n = n + 3 end end,
  })
  return n
end

local function is_callout(el)
  if el.attributes["__quarto_custom_type"] == "Callout" then
    return true
  end
  for _, c in ipairs(el.classes) do
    if c:match("^callout") then
      return true
    end
  end
  return false
end

local boxed = 0  -- inside a box, which is set as a whole before it comes to the page

-- The title above a table goes with it to the next page; so does the line that announces it, as long as all of it is short.
-- With total (a listing that may break after n lines) as many lines stay together while a figure waits. A table longer than SHORT may
-- break after its first rows, unless n is the count of a whole example or listing (all).
local function keep(out, n, total, all)
  if boxed > 0 then
    return
  end
  if n > SHORT and not all then
    n = 8
  end
  local first = n
  split_after_formula(out)
  local k = #out + 1
  local m = announcing_lines(out[k - 1])
  local above = k > 2 and out[k - 2].t == "Header" and 4 or 0
  if m > 0 and n + m + above <= SHORT + 3 then
    n, k = n + m, k - 1
  end
  while k > 1 do
    local b = out[k - 1]
    if b.t == "Header" then
      n, k = n + 4, k - 1
    elseif k > 2 and b.t == "RawBlock" and b.text == "\\nopagebreak" then  -- it follows a title in italics
      n, k = n + 2, k - 2
    else
      break
    end
  end
  local command = total and "\\KeepListing{" .. n .. "}{" .. total + n - first .. "}" or "\\KeepTable{" .. n .. "}"
  out:insert(k, pandoc.RawBlock("latex", command))
end

-- Solutions, and what only the online edition shows: not in the PDF.
local function is_conditional(el)
  return el.attributes["__quarto_custom_type"] == "ConditionalBlock" or el.classes:includes("content-hidden") or el.classes:includes("content-visible")
end

-- The first block printed by a cell: its code, or its output when the code is not shown.
local function first_leaf(b)
  while b and b.t == "Div" and not has_caption(b) and not is_panel(b) and not is_top(b) and not is_callout(b) do
    if is_conditional(b) then
      return nil
    end
    b = b.content[1]
  end
  return b
end

-- A listing of a cell with the output below it, when both are short; otherwise the listing, or its first lines.
local function keep_listing(out, code, cell)
  local n = code_lines(code)
  if n > LISTING then
    keep(out, 5, math.min(n + 2, SHORT))
    return
  end
  local after = cell and cell.t == "Div" and cell.content[1] == code and first_leaf(cell.content[2])
  local m = after and after.t == "CodeBlock" and code_lines(after) + 1 or 0
  keep(out, n + (n + m <= LISTING + 2 and m or 0) + 2, nil, true)
end

-- An example or an exercise: its first paragraph runs on from the title, so a \KeepTable at its beginning goes in front of the title.
local function is_theorem(el)
  local kind = el.attributes["__quarto_custom_type"]
  return kind == "Theorem" or kind == "Proof"
end

local function take_keep(el)
  local first = el.content[1]
  if first and first.t == "Div" then
    local n, total = take_keep(first)
    el.content[1] = first
    return n, total
  end
  if first and first.t == "RawBlock" then
    local n, total = first.text:match("^\\KeepListing{(%d+)}{(%d+)}$")
    n = n or first.text:match("^\\KeepTable{(%d+)}$")
    if n then
      el.content:remove(1)
      return tonumber(n), tonumber(total)
    end
  end
end

-- The listing printed above a figure or a panel of figures.
local function keep_code(out, el)
  local code
  el:walk({ CodeBlock = function(c) code = code or c end })
  if code then
    keep_listing(out, code)
  end
end

-- A table with a caption stays whole, with the code printed above it; of a figure only the listing printed above it is looked at.
local function keep_float(out, el)
  local n = lines_in_div(el)
  if n then
    keep(out, n + 5)
    return
  end
  keep_code(out, el)
end

walk = function(blocks, skip, kept)
  local out = pandoc.Blocks({})
  for i, b in ipairs(blocks) do
    local held = kept and i == 1  -- its cell has made room for this block
    if not skip and is_title(out[#out]) then
      local next = first_leaf(b)
      if next and next.t ~= "Div" and next.t ~= "Table" and next.t ~= "CodeBlock" then
        out:insert(pandoc.RawBlock("latex", "\\nopagebreak"))
      end
    end
    if b.t == "Header" and b.level == 2 then
      out:insert(pandoc.RawBlock("latex", b.identifier:match("^exercises") and "\\FiguresFirst" or "\\OneFigureWaits"))
    end
    if b.t == "Para" and #b.content == 1 and b.content[1].t == "Image" and i > 1 and blocks[i - 1].t == "Para"
      and is_formula(blocks[i - 1].content[#blocks[i - 1].content]) then
      out:insert(pandoc.RawBlock("latex", "\\vspace{6pt}"))  -- a picture directly below a formula
    end
    if b.t == "Div" and b.classes:includes("stack-in-pdf") then
      b.attributes["layout-ncol"] = nil
    end
    local top = b.t == "Div" and is_top(b)
    if top then
      out:insert(pandoc.RawBlock("latex", "{\\TopPanel"))
    end
    if b.t == "Div" and not skip and is_panel(b) and not has_caption(b) then
      local n = count_in_panel(b)
      if not held then
        keep_code(out, b)
      end
      if n > 0 then
        out:insert(pandoc.RawBlock("latex", "{\\NoCaptionPanel"))
        out:insert(b)
        out:insert(pandoc.RawBlock("latex", "\\addtocounter{table}{-" .. n .. "}}"))
      else
        out:insert(b)
      end
    elseif b.t == "Table" and not skip and #b.caption.long == 0 then
      if not held then
        keep(out, table_lines(b) + 3)
      end
      out:insert(pandoc.RawBlock("latex", "{\\NoCaptionTable"))
      out:insert(b)
      out:insert(pandoc.RawBlock("latex", "}"))
    else
      if not skip and not held and b.t == "Table" then
        keep(out, table_lines(b) + 5)
      elseif not skip and not held and b.t == "Div" and has_caption(b) then
        keep_float(out, b)
      end
      local leaf = b.t == "Div" and not skip and not has_caption(b) and first_leaf(b)
      if not skip and b.t == "Div" and is_callout(b) then
        local n = box_lines(b)
        if n <= SHORT - 4 then
          keep(out, n + 2)
        end
      elseif not skip and b.t == "CodeBlock" and not held then
        keep_listing(out, b)
      elseif leaf and not held and leaf.t == "CodeBlock" then
        keep_listing(out, leaf, b)
        held = true
      elseif leaf and not held and leaf.t == "Table" then
        keep(out, table_lines(leaf) + (#leaf.caption.long == 0 and 3 or 5))
        held = true
      elseif leaf and not held and leaf.t == "Div" and has_caption(leaf) then
        keep_float(out, leaf)
        held = true
      end
      if b.t == "Div" then
        local box = is_callout(b) and 1 or 0
        boxed = boxed + box
        b.content = walk(b.content, skip or has_caption(b), held or is_conditional(b))
        boxed = boxed - box
        if is_theorem(b) then
          local n, total = take_keep(b)
          if n then
            keep(out, n + 1, total and total + 1, true)
          end
        end
      elseif b.t == "BlockQuote" then
        b.content = walk(b.content, skip)
      elseif b.t == "BulletList" or b.t == "OrderedList" then
        b.content = walk_items(b.content, skip)
      end
      out:insert(b)
    end
    if top then
      out:insert(pandoc.RawBlock("latex", "}"))
    end
  end
  return out
end

-- code/19-theorydl.py may break after the slash.
local function break_at_slash(c)
  local a, z = c.text:match("^(%S*%w%w%w/)(%w%S%S%S*)$")
  if a then
    return { pandoc.Code(a, c.attr), pandoc.RawInline("latex", "\\allowbreak{}"), pandoc.Code(z, c.attr) }
  end
end

return {
  {
    Pandoc = function(doc)
      doc.blocks = walk(doc.blocks, false)
      return doc
    end,
  },
  {
    Para = function(p) return p:walk({ Code = break_at_slash }) end,
    Plain = function(p) return p:walk({ Code = break_at_slash }) end,
  },
}
