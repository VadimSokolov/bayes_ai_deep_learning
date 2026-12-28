--[[
  index-terms.lua — inject back-of-book \index{} tags for a curated vocabulary.

  Reads misc/index-terms.txt. Line grammar (see that file):
      term                    index "term" under itself
      surface => Canonical    match "surface", index under "Canonical"
      - phrase                no mention of any term: "- ridge function" keeps it out of ridge regression
  Comments start with #, blank lines are ignored; makeindex "!" gives subentries
  (e.g.  Beta distribution => distribution!Beta).

  Behaviour:
    * LaTeX/PDF output only; a no-op for HTML and if the term file is missing.
    * One place per chapter for each canonical entry, matched as whole words or their plural, case-insensitively: the text under the
      first section title that has the term, else the first paragraph that sets it in italics (a definition), else the
      first paragraph that has it.
    * A term of more than MANY chapters keeps only the chapters that treat it: a section title or a definition, or at
      least a fifth as many paragraphs as the chapter with the most; never more than MOST chapters.
    * Citations and cross references are not read: a label such as sec-RL is no mention of the term.
    * Emits nothing visible: \index{} produces no text, so layout is unchanged.
]]

if not FORMAT:match("latex") then
  return {}
end

local stringify = pandoc.utils.stringify
local terms = {}
local by_word = {}
local skip = {}

local function trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end

-- Lowercase and fold pandoc's smart quotes to ASCII so needles with apostrophes
-- ("Bayes' theorem", "Student's t") match the curly quotes in stringified text.
local function normalize(s)
  s = s:lower()
  s = s:gsub("\226\128\152", "'"):gsub("\226\128\153", "'")   -- ‘ ’ -> '
  s = s:gsub("\226\128\156", '"'):gsub("\226\128\157", '"')   -- “ ” -> "
  return s
end

local function latex_escape(s)
  -- Escape LaTeX specials that would break \index{}; leave makeindex control
  -- characters (! @ | ") intact so curated subentries and sort keys still work.
  s = s:gsub("\\", "\\textbackslash{}")
  s = s:gsub("([&%%#%$_%^~])", "\\%1")
  return s
end

local function load_terms()
  local candidates = { "misc/index-terms.txt", "index-terms.txt" }
  local dir = os.getenv("QUARTO_PROJECT_DIR")
  if dir then table.insert(candidates, 1, dir .. "/misc/index-terms.txt") end
  local fh
  for _, p in ipairs(candidates) do
    fh = io.open(p, "r")
    if fh then break end
  end
  if not fh then
    io.stderr:write("[index-terms.lua] misc/index-terms.txt not found; no index tags emitted.\n")
    return
  end
  for line in fh:lines() do
    line = trim(line)
    if line:sub(1, 2) == "- " then
      skip[#skip + 1] = normalize(trim(line:sub(3)))
    elseif line ~= "" and line:sub(1, 1) ~= "#" then
      local surface, entry = line, line
      local a = line:find("=>", 1, true)
      if a then
        surface = trim(line:sub(1, a - 1))
        entry = trim(line:sub(a + 2))
      end
      if surface ~= "" and entry ~= "" then
        terms[#terms + 1] = { needle = normalize(surface), entry = entry }
      end
    end
  end
  fh:close()
  -- The terms by their first word: only those whose first word is in a paragraph are looked for in it.
  for _, t in ipairs(terms) do
    local w = t.needle:match("[a-z0-9]+")
    by_word[w] = by_word[w] or {}
    table.insert(by_word[w], t)
  end
end

-- ASCII letters and digits only. The class %w depends on the locale: in a UTF-8
-- locale the first byte of an em dash counts as a letter, so a term followed by
-- an em dash was indexed or not depending on the machine that built the book.
local function is_wordchar(c)
  return c ~= nil and c ~= "" and c:match("^[A-Za-z0-9]$") ~= nil
end

-- Where `needle` occurs in `hay` (both lowercase) as whole words, with a plural s or es or without: first and last character
local function find_words(hay, needle, from)
  while true do
    local s, e = hay:find(needle, from, true)  -- plain substring, no patterns
    if not s then return nil end
    if s == 1 or not is_wordchar(hay:sub(s - 1, s - 1)) then
      for _, plural in ipairs({ "", "s", "es" }) do
        local last = e + #plural
        if hay:sub(e + 1, last) == plural and not is_wordchar(hay:sub(last + 1, last + 1)) then return s, last end
      end
    end
    from = s + 1
  end
end

local function without_skipped(hay)
  for _, phrase in ipairs(skip) do
    local s, e = find_words(hay, phrase, 1)
    while s do
      hay = hay:sub(1, s - 1) .. "|" .. hay:sub(e + 1)
      s, e = find_words(hay, phrase, s + 1)
    end
  end
  return hay
end

-- The entries that a text mentions, without citations and cross references
local function mentions(el)
  local hay = without_skipped(normalize(stringify(el:walk({ Cite = function() return {} end }))))
  local found = {}
  if hay ~= "" then
    local tried = {}
    for word in hay:gmatch("[a-z0-9]+") do
      for _, w in ipairs({ word, (word:gsub("s$", "")), (word:gsub("es$", "")) }) do
        if by_word[w] and not tried[w] then
          tried[w] = true
          for _, t in ipairs(by_word[w]) do
            if not found[t.entry] and find_words(hay, t.needle, 1) then found[t.entry] = true end
          end
        end
      end
    end
  end
  return found
end

local MANY, MOST = 5, 8
local chapter, block = 0, 0
local uses = {}      -- uses[entry][chapter] = {n = paragraphs, first = , emph = , title = } with numbers of paragraphs
local titled = {}    -- entries of the section titles since the last paragraph
local place = {}     -- place[number of paragraph] = list of entries

local function use(entry)
  uses[entry] = uses[entry] or {}
  uses[entry][chapter] = uses[entry][chapter] or { n = 0 }
  return uses[entry][chapter]
end

local function read_header(el)
  if el.level == 1 then chapter = chapter + 1; titled = {} return nil end
  for entry in pairs(mentions(el)) do titled[entry] = true end
end

local function read_text(el)
  block = block + 1
  for entry in pairs(titled) do
    local u = use(entry); u.title = u.title or block
  end
  titled = {}
  local found = mentions(el)
  if next(found) == nil then return nil end
  local defined = {}
  el:walk({ Emph = function(e) for entry in pairs(mentions(pandoc.Plain(e.content))) do defined[entry] = true end end })
  for entry in pairs(found) do
    local u = use(entry)
    u.n = u.n + 1
    u.first = u.first or block
    if defined[entry] then u.emph = u.emph or block end
  end
end

local function choose()
  for entry, chapters in pairs(uses) do
    local list, top = {}, 0
    for c, u in pairs(chapters) do list[#list + 1] = u; if u.n > top then top = u.n end end
    if #list > MANY then
      local kept = {}
      for _, u in ipairs(list) do
        if u.title or u.emph or u.n >= math.max(2, top / 5) then kept[#kept + 1] = u end
      end
      local function weight(u) return u.n + (u.title and top or 0) + (u.emph and top / 2 or 0) end
      table.sort(kept, function(a, b)
        if weight(a) ~= weight(b) then return weight(a) > weight(b) end
        return (a.first or a.title) < (b.first or b.title)
      end)
      list = {}
      for i = 1, math.min(MOST, #kept) do list[i] = kept[i] end
    end
    for _, u in ipairs(list) do
      local b = u.title or u.emph or u.first
      place[b] = place[b] or {}
      table.insert(place[b], entry)
    end
  end
  for _, entries in pairs(place) do table.sort(entries) end
  block = 0
end

-- The marks stand after the first word of their paragraph. In front of the paragraph they would stay on the page before when it opens
-- a page, and the index would name that page; in a cell of a fixed width column they would put an empty line above the text; in front
-- of the first letter they would switch off its optical alignment at the margin. After a single word in italics they follow its
-- punctuation, which keeps the italic correction. A paragraph that opens with code or a formula has them in front of these.
local function tag(el)
  block = block + 1
  local entries = place[block]
  if not entries then return nil end
  local marks = ""
  for _, entry in ipairs(entries) do
    marks = marks .. "\\index{" .. latex_escape(entry) .. "}"
  end
  local first = el.content[1]
  local word = first and first.t == "Emph" and first.content[1] and first.content[1].t == "Str"
  if first and first.t == "Str" then
    table.insert(el.content, 2, pandoc.RawInline("latex", marks))
  elseif word and #first.content > 1 then
    table.insert(first.content, 2, pandoc.RawInline("latex", marks))
  elseif word then
    local after = el.content[2] and el.content[2].t == "Str" and 3 or 2
    table.insert(el.content, after, pandoc.RawInline("latex", marks))
  else
    local display = first and first.t == "Math" and first.mathtype == "DisplayMath"
    table.insert(el.content, 1, pandoc.RawInline("latex", (display and "" or "\\leavevmode") .. marks))
  end
  return el
end

load_terms()
if #terms == 0 then return {} end

return {
  { Header = read_header, Para = read_text, Plain = read_text, Pandoc = function() choose() end },
  { Para = tag, Plain = tag }
}
