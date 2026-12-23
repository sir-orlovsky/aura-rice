-- Jelly motion: windows bend while they move, pop in softly and shrink away when closed.
-- Calmer: lower wobble.intensity. Shorter: raise stiffness and damping together. No jelly at all: wobble.enabled = false.
hl.config({
  animations = { enabled = true },
  decoration = {
    wobble = { enabled = true, intensity = 0.32, stiffness = 320, damping = 20 },
  },
  misc = {
    animate_mouse_windowdragging = false,
    animate_manual_resizes = false,
  },
})

hl.curve("graphiteMove", { type = "spring", mass = 1, stiffness = 420, dampening = 28 })
hl.curve("graphiteOpen", { type = "spring", mass = 1, stiffness = 900, dampening = 42 })
hl.curve("graphiteWorkspace", { type = "spring", mass = 1, stiffness = 320, dampening = 29 })
hl.curve("graphiteEase", { type = "bezier", points = { { 0.16, 1.0 }, { 0.3, 1.0 } } })
hl.curve("jellyClose", { type = "bezier", points = { { 0.5, -0.45 }, { 0.75, 0.6 } } }) -- puffs up a little first
hl.curve("graphiteExit", { type = "bezier", points = { { 0.4, 0.0 }, { 1.0, 1.0 } } })

hl.animation({ leaf = "windows", enabled = true, speed = 1, spring = "graphiteMove" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 1, spring = "graphiteOpen", style = "popin 85%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 3, bezier = "jellyClose", style = "popin 35%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 1, spring = "graphiteMove" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 1, spring = "graphiteWorkspace", style = "slide" })
hl.animation({ leaf = "workspacesIn", enabled = true, speed = 1, spring = "graphiteWorkspace", style = "slide" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 1, spring = "graphiteWorkspace", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 2.5, bezier = "graphiteEase", style = "slidevert" })
hl.animation({ leaf = "fade", enabled = true, speed = 1.8, bezier = "graphiteEase" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1, bezier = "graphiteEase" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 3, bezier = "graphiteExit" })
hl.animation({ leaf = "fadeDim", enabled = true, speed = 2.0, bezier = "graphiteEase" })
hl.animation({ leaf = "border", enabled = true, speed = 2.0, bezier = "graphiteEase" })
hl.animation({ leaf = "borderangle", enabled = false })
hl.animation({ leaf = "layersIn", enabled = true, speed = 2.2, bezier = "graphiteEase", style = "slide" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.5, bezier = "graphiteExit", style = "slide" })
hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 1.8, bezier = "graphiteEase" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.4, bezier = "graphiteExit" })
