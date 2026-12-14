
local modules = {
  "lua/colors",
  "lua/env",
  "lua/monitors",
  "lua/appearance",
  "lua/input",
  "lua/layouts",
  "lua/rules",
  "lua/autostart",
  "lua/keybinds",
  "lua/t3code",
}

for _, module in ipairs(modules) do
  local ok, err = pcall(require, module)
  if not ok then
    print("failed to load " .. module .. ": " .. tostring(err))
  end
end
