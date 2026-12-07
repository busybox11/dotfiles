hl.config({
	input = {
		kb_layout = "fr",
		kb_variant = "",
		kb_model = "",
		kb_options = "",
		kb_rules = "",
		numlock_by_default = true,
		follow_mouse = 1,
		sensitivity = 1,
		accel_profile = "flat",
		force_no_accel = true,
		touchpad = {
			natural_scroll = true,
			-- 1/2/3-finger click = left/right/middle. Default (false) treats
			-- the bottom-right of this 149mm PixArt pad as a right-click zone.
			clickfinger_behavior = true,
		},
	},
})

hl.device({
	name = "usb-optical-mouse-",
	sensitivity = -0.05,
})

hl.device({
	name = "mouse-passthrough",
	natural_scroll = true,
})

-- Firmware also exposes a fake Mouse collection with BTN_RIGHT (Windows PTP).
-- Leave it ignored so hardware "right clicks" don't leak into the compositor.
hl.device({
	name = "ascp1a01:00-093a:3014-mouse",
	enabled = false,
})

hl.device({
	name = "ascp1a01:00-093a:3014-touchpad",
	natural_scroll = true,
	sensitivity = 1,
	clickfinger_behavior = true,
})

hl.device({
	name = "logitech-optical-usb-mouse",
	sensitivity = 1.0,
})

local function gesture_exec(command)
	return function()
		hl.dispatch(hl.dsp.exec_cmd(command))
	end
end

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

local function vertical_step_gesture(scale, min_ms, on_step)
	local pending = 0
	local last_ms = 0

	local function flush(time_ms, force)
		if not force and (time_ms - last_ms) < min_ms then
			return
		end
		local step = pending >= 0 and math.floor(pending + 0.5) or math.ceil(pending - 0.5)
		if step == 0 then
			if force then
				pending = 0
			end
			return
		end
		pending = pending - step
		last_ms = time_ms
		on_step(step)
	end

	local function update(e)
		pending = pending + (scale * e.delta.y)
		flush(e.time_ms, false)
	end

	return {
		start = function(e)
			pending = 0
			last_ms = e.time_ms - min_ms
			update(e)
		end,
		update = update,
		finish = function(e)
			flush(e.time_ms, true)
		end,
	}
end

hl.gesture({
	fingers = 3,
	direction = "vertical",
	action = vertical_step_gesture(-0.25, 50, function(step)
		hl.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ " .. math.abs(step) .. "%" .. (step < 0 and "-" or "+"))
	end),
})

hl.gesture({
	fingers = 3,
	direction = "vertical",
	mods = "SUPER",
	action = vertical_step_gesture(-0.25, 50, function(step)
		hl.exec_cmd(string.format("playerctl volume %.2f%s", math.abs(step) / 100, step < 0 and "-" or "+"))
	end),
})

hl.gesture({ fingers = 3, direction = "left", mods = "SUPER", action = gesture_exec("wtype -k XF86Back") })
hl.gesture({ fingers = 3, direction = "right", mods = "SUPER", action = gesture_exec("wtype -k XF86Forward") })

hl.gesture({
	fingers = 4,
	direction = "vertical",
	action = vertical_step_gesture(-0.25, 50, function(step)
		local arg = step < 0 and (math.abs(step) .. "%-") or ("+" .. step .. "%")
		hl.exec_cmd("~/.config/quickshell/scripts/brightness " .. arg)
	end),
})

hl.gesture({ fingers = 4, direction = "vertical", mods = "SUPER", action = "special", workspace_name = "magic" })

hl.gesture({ fingers = 4, direction = "left", action = gesture_exec("playerctl previous") })
hl.gesture({ fingers = 4, direction = "right", action = gesture_exec("playerctl next") })

hl.gesture({ fingers = 4, direction = "left", mods = "SUPER", action = gesture_exec("playerctl position 10-") })
hl.gesture({ fingers = 4, direction = "right", mods = "SUPER", action = gesture_exec("playerctl position 10+") })
