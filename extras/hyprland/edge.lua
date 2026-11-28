-- Hyprland (Lua config) snippets for the Xeneon Edge dashboard.
-- Add these to your own config (e.g. ~/.config/caelestia/hypr-user.lua on Caelestia).
-- Replace "DP-1" with your Edge's port (see: hyprctl monitors).

-- Bind the touchscreen to the Edge. Use the port name: an unresolved binding makes
-- touches follow whichever monitor is focused.
hl.config({
    input = {
        touchdevice = {
            output = "DP-1",
        },
    },
})

-- Start the dashboard with the session
hl.on("hyprland.start", function()
    hl.exec_cmd("qs -c edge -n -d")
end)
