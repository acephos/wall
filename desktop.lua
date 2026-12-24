-- What the wall asks of Hyprland, read by ~/.config/hypr/hyprland.lua.

-- It leaves at once instead of fading over whatever just opened.
hl.layer_rule({ match = { namespace = "acephos-wall" }, no_anim = true })

-- Hyprland goes on blurring what lies behind the dock and the bar also when the wall hides both,
-- which kept the graphics chip busier than the wall itself. So they do without while it is up.
local plain = hl.layer_rule({ match = { namespace = "^omarchy-(dock|bar)$" }, blur = false })
plain:set_enabled(#hl.get_layers({ namespace = "acephos-wall" }) > 0)
for event, up in pairs({ ["layer.opened"] = true, ["layer.closed"] = false }) do
  hl.on(event, function(layer)
    if layer.namespace == "acephos-wall" then plain:set_enabled(up) end
  end)
end
