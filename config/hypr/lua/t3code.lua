local T3_CLASS = "com.t3tools.T3Code"
local T3_LAUNCH = "uwsm-app -- t3code-desktop"
local SNAPSHOT = hl.dsp.global("com.t3tools.T3Code:capture-window")

-- Copilot emits LShift + LMeta (133) + F23 (201) with one timestamp;
-- holding Meta first gives Meta an earlier timestamp.
local meta_ts, f23_ts, in_snapshot

hl.on("input.keyboard.key", function(code, t, down)
  if code == 133 or code == 134 then
    meta_ts = down == 1 and (meta_ts or t) or nil
  elseif code == 201 then
    f23_ts = down == 1 and t or nil
  end
end)

hl.bind("SUPER + SHIFT + code:201", function()
  if not f23_ts then
    -- hl.dsp.global schedules a bind-release pass; forward deactivation only.
    if in_snapshot then
      in_snapshot = false
      hl.dispatch(SNAPSHOT)
    end
    return
  end

  in_snapshot = meta_ts ~= f23_ts
  if in_snapshot then
    hl.dispatch(SNAPSHOT)
    return
  end

  local win = hl.get_windows({ class = T3_CLASS, mapped = true })[1]
  if win then
    hl.dispatch(hl.dsp.focus({ window = win }))
  else
    hl.exec_cmd(T3_LAUNCH)
  end
end, { description = "T3 Code (Meta: SnapShots)" })
