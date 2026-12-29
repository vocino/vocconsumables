local _, ns = ...

-- Palette, defined once and loaded first. Gold for titles and
-- emphasis, white for body, gray for secondary text, red and green
-- for state only. Carried from VocUI core, trimmed to the tokens
-- this addon paints.
ns.COLORS = {
  gold = { 1, 0.82, 0 },
  text = { 1, 1, 1 },
  muted = { 0.5, 0.5, 0.5 },
  red = { 0.9, 0.3, 0.25 },
  green = { 0.25, 0.9, 0.35 },
}

function ns.rgb(token, alpha)
  return token[1], token[2], token[3], alpha
end
