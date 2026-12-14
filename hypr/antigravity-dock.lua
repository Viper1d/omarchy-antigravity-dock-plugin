-- antigravity-dock:managed (viper1d.antigravity-dock)
-- Antigravity Dock — Hyprland window rules, button blur, and Escape-to-hide.
-- Managed by viper1d.antigravity-dock. Remove the first line to take manual ownership.

o.window("^TUI\\.antigravity-dock$", {
  float = true,
  size = { "(monitor_w*0.30)", "(monitor_h*0.66)" },
  move = { "(monitor_w-window_w-12)", "(42)" },
})

hl.window_rule({
  match = { class = "^TUI\\.antigravity-dock$" },
  ["hyprbars:no_bar"] = true,
})

hl.layer_rule({
  match = { namespace = "^omarchy-antigravity-dock$" },
  no_anim = true,
  animation = "none",
  blur = true,
  ignore_alpha = 0.3,
})

hl.config({
  general = {
    resize_on_border = true,
    extend_border_grab_area = 12,
    hover_icon_on_border = true,
  },
})

-- Press Escape while the Antigravity Dock window is focused to hide it
-- silently to special:antigravity-dock (preserving the active CLI session).
-- Disabled immediately when focus moves to any other window.
do
  local agy_esc_bind = nil

  local function bind_alive(kb)
    return kb ~= nil and tostring(kb) ~= "HL.Keybind(expired)"
  end

  local function sync_agy_escape(window)
    local active = window ~= nil and window.class == "TUI.antigravity-dock"
    if active then
      if not bind_alive(agy_esc_bind) then
        agy_esc_bind = hl.bind("ESCAPE", function()
          local w = hl.get_active_window()
          if w and w.class == "TUI.antigravity-dock" then
            hl.dispatch(hl.dsp.window.move({
              workspace = "special:antigravity-dock",
              follow = false,
              window = w,
            }))
          end
        end)
      end
      agy_esc_bind:set_enabled(true)
    elseif bind_alive(agy_esc_bind) then
      agy_esc_bind:set_enabled(false)
    end
  end

  hl.on("window.active", sync_agy_escape)
  hl.on("window.destroy", function() sync_agy_escape(hl.get_active_window()) end)
  hl.on("config.reloaded", function() sync_agy_escape(hl.get_active_window()) end)
end
