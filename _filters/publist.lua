-- Builds publication lists from a .bib file. No R or Python needed.
--   ::: {.publist .by-section}     full list, grouped by section and year
--   ::: {.publist role="first"}    first and co-first author papers
--   ::: {.publist topic="popgen"}  papers with that word in keywords = {...}
--   ::: {.photo file="images/x.jpg" alt="..."}  shows the picture once that file exists
-- Special keywords: in-press, in-prep, abstract, preprint, equal-N (first N authors contributed equally)
local str = pandoc.utils.stringify
local refs, me

local function load_refs(meta)
  me = str(meta['pub-author'] or 'Currey')
  local name = str(meta['pub-bib'] or 'publications.bib')
  local root = (quarto and quarto.project and quarto.project.directory) or '.'
  local f = io.open(root .. '/' .. name) or io.open(name)
  if not f then error('publist.lua: cannot find ' .. name) end
  local txt = f:read('a'); f:close()
  refs = {}
  for i, r in ipairs(pandoc.read(txt, 'bibtex').meta.references or {}) do
    local e = {r = r, n = i, kw = {}, equal = 0}
    for k in (r.keyword and str(r.keyword) or ''):gmatch('[^,%s]+') do
      e.kw[k] = true
      local n = k:match('^equal%-(%d+)$'); if n then e.equal = tonumber(n) end
    end
    e.year = r.issued and str(r.issued):match('%d%d%d%d') or ''
    for j, a in ipairs(r.author or {}) do
      if a.family and str(a.family) == me then e.pos = j end
    end
    e.section = e.kw['in-press'] and 'In press' or e.kw['abstract'] and 'Conference abstracts'
      or e.kw['preprint'] and 'Preprints' or e.kw['in-prep'] and 'In preparation' or 'Peer-reviewed articles'
    e.first = e.pos == 1
    e.cofirst = e.pos and not e.first and e.pos <= e.equal
    refs[#refs + 1] = e
  end
  table.sort(refs, function(a, b)
    if a.year ~= b.year then return a.year > b.year end
    return a.n < b.n
  end)
end

local function initials(g)
  local out = {}
  for w in str(g):gmatch('%S+') do
    local parts = {}
    for p in w:gmatch('[^%-]+') do parts[#parts + 1] = pandoc.text.sub(p, 1, 1) .. '.' end
    out[#out + 1] = table.concat(parts, '-')
  end
  return table.concat(out, '\u{a0}')
end

local function entry(e)
  local r, o = e.r, pandoc.List()
  local function add(s) o:insert(pandoc.Str(s)) end
  local na = #r.author
  for j, a in ipairs(r.author) do
    if j > 1 then add(j == na and ', & ' or ', ') end
    local fam = str(a.family)
    if a['non-dropping-particle'] then fam = str(a['non-dropping-particle']) .. ' ' .. fam end
    if a['dropping-particle'] then fam = str(a['dropping-particle']) .. ' ' .. fam end
    local nm = fam .. ', ' .. initials(a.given) .. (j <= e.equal and '*' or '')
    if j == e.pos then o:insert(pandoc.Strong(nm)) else add(nm) end
  end
  add(' (' .. (e.kw['in-press'] and 'in press' or e.kw['in-prep'] and 'in preparation' or e.year) .. '). ')
  o:insert(pandoc.Span(r.title, {class = 'pub-title'})); add('. ')
  local j = r['container-title'] or r.publisher or r.event
  if j then
    o:insert(pandoc.Emph(j))
    if r.volume then
      add(', ' .. str(r.volume))
      if r.issue then add('(' .. str(r.issue) .. ')') end
    end
    if r.page then local pg = str(r.page):gsub('%-%-', '–'):gsub('^(%d+)%-(%d+)$', '%1–%2'); add(', ' .. pg) end
    add('. ')
  end
  if r.note and not e.kw['in-press'] and not e.kw['in-prep'] and not e.kw.abstract and not e.kw.preprint then add(str(r.note) .. '. ') end
  local doi, url = r.DOI or r.doi, r.URL or r.url
  if doi then
    local d = str(doi)
    o:insert(pandoc.Link(d, 'https://doi.org/' .. d, '', {class = 'pub-doi'}))
  elseif url then
    o:insert(pandoc.Link(e.kw['in-prep'] and 'Earlier 10-genome preprint' or 'Preprint', str(url), '', {class = 'pub-doi'}))
  end
  local tag = e.first and 'First author' or e.cofirst and 'Co-first author'
  if tag then add(' '); o:insert(pandoc.Span(tag, {class = 'pub-tag'})) end
  return pandoc.Div(pandoc.Para(o), {class = 'pub' .. (tag and ' pub-lead' or '')})
end

local function publist(d)
  local out = pandoc.List()
  local topic, role = d.attributes.topic, d.attributes.role
  local function keep(e)
    if topic and not e.kw[topic] then return false end
    if role == 'first' and not (e.first or e.cofirst) then return false end
    return true
  end
  local eq = false
  if d.classes:includes('by-section') then
    for _, s in ipairs{'In press', 'Peer-reviewed articles', 'In preparation', 'Preprints', 'Conference abstracts'} do
      local body, year = pandoc.List(), nil
      for _, e in ipairs(refs) do
        if e.section == s and keep(e) then
          if e.equal > 0 then eq = true end
          if s ~= 'In press' and s ~= 'In preparation' and e.year ~= year then
            year = e.year; body:insert(pandoc.Div({}, {class = 'pub-group'}))
            body[#body].content:insert(pandoc.Header(3, year, {class = 'pub-year unnumbered'}))
          elseif (s == 'In press' or s == 'In preparation') and #body == 0 then body:insert(pandoc.Div({}, {class = 'pub-group'})) end
          body[#body].content:insert(entry(e))
        end
      end
      if #body > 0 then
        out:insert(pandoc.Div({pandoc.Header(2, s), table.unpack(body)}, {class = 'pub-section'}))
      end
    end
  else
    for _, want in ipairs{true, false} do
      for _, e in ipairs(refs) do
        if e.kw['in-press'] == (want or nil) and keep(e) then
          if e.equal > 0 then eq = true end
          out:insert(entry(e))
        end
      end
    end
  end
  if eq then out:insert(pandoc.Div(pandoc.Para('* These authors contributed equally.'), {class = 'pub-note'})) end
  return pandoc.Div(out, {class = 'publist'})
end

local function summary()
  local n, f, c, p = 0, 0, 0, 0
  for _, e in ipairs(refs) do
    if e.section == 'Peer-reviewed articles' then
      n = n + 1; if e.first then f = f + 1 elseif e.cofirst then c = c + 1 end
    elseif e.section == 'In press' then p = p + 1 end
  end
  local s = n .. ' peer-reviewed articles, including ' .. f .. ' as first author and ' .. c .. ' as co-first author'
  if p > 0 then s = s .. ', with ' .. p .. ' more in press' end
  return pandoc.Div(pandoc.Para(s .. '.'), {class = 'pubsummary'})
end

local function photo(d)
  local file = d.attributes.file
  local root = (quarto and quarto.project and quarto.project.directory) or '.'
  local f = io.open(root .. '/' .. file, 'rb')
  local out = pandoc.List()
  if f then
    f:close()
    out:insert(pandoc.Plain(pandoc.Image({}, file, '', {alt = d.attributes.alt or ''})))
  end
  out:extend(d.content)
  if #out == 0 then return {} end
  return pandoc.Div(out, {class = d.classes:includes('banner') and 'photo banner' or d.classes:includes('portrait') and 'photo portrait' or 'photo'})
end

-- Shows every picture in a folder. The file name becomes the caption:
--   01 Seining in Coos Bay.jpg  ->  "Seining in Coos Bay"
local function gallery(d)
  local folder = d.attributes.folder
  local root = (quarto and quarto.project and quarto.project.directory) or '.'
  local ok, files = pcall(pandoc.system.list_directory, root .. '/' .. folder)
  if not ok then return {} end
  table.sort(files)
  local figs = pandoc.List()
  for _, f in ipairs(files) do
    local ext = f:lower():match('%.(%w+)$')
    if ext == 'jpg' or ext == 'jpeg' or ext == 'png' or ext == 'webp' then
      local cap = f:gsub('%.%w+$', ''):gsub('^%d+[ _-]+', ''):gsub('_', ' ')
      figs:insert(pandoc.Div({
        pandoc.Plain(pandoc.Image({}, folder .. '/' .. f:gsub(' ', '%%20'), '', {alt = cap})),
        pandoc.Para(cap)}, {class = 'gallery-item'}))
    end
  end
  if #figs == 0 then return {} end
  local out = pandoc.Div(figs, {class = 'gallery'})
  if d.attributes.title then return {pandoc.Header(2, d.attributes.title), out} end
  return out
end

local filter_html = [[
<div class="pubfilter" role="group" aria-label="Filter publications">
<button type="button" aria-pressed="true" data-show="all">All</button>
<button type="button" aria-pressed="false" data-show="lead">First or co-first author</button>
</div>
<script>
document.querySelectorAll('.pubfilter button').forEach(function (b) {
  b.addEventListener('click', function () {
    var lead = b.dataset.show === 'lead';
    b.parentNode.querySelectorAll('button').forEach(function (x) { x.setAttribute('aria-pressed', x === b); });
    document.querySelectorAll('.publist .pub').forEach(function (p) { p.hidden = lead && !p.classList.contains('pub-lead'); });
    document.querySelectorAll('.pub-group, .pub-section').forEach(function (g) { g.hidden = !g.querySelector('.pub:not([hidden])'); });
  });
});
</script>]]

function Pandoc(doc)
  load_refs(doc.meta)
  doc.blocks = doc.blocks:walk{
    Div = function(d)
      if d.classes:includes('gallery') and d.attributes.folder then return gallery(d) end
      if d.classes:includes('photo') then return photo(d) end
      if d.classes:includes('publist') then return publist(d) end
      if d.classes:includes('pubsummary') then return summary() end
      if d.classes:includes('pubfilter') then return pandoc.RawBlock('html', filter_html) end
    end
  }
  return doc
end
