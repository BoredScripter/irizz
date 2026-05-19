#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT_FILE="${1:-$ROOT_DIR/main.lua}"

MODULES=(
  "init.lua"
  "Types.lua"
  "WidgetTypes.lua"
  "PubTypes.lua"
  "Internal.lua"
  "config.lua"
  "API.lua"
  "demoWindow.lua"
  "widgets/init.lua"
  "widgets/Root.lua"
  "widgets/Window.lua"
  "widgets/Menu.lua"
  "widgets/Format.lua"
  "widgets/Text.lua"
  "widgets/Button.lua"
  "widgets/Checkbox.lua"
  "widgets/RadioButton.lua"
  "widgets/Image.lua"
  "widgets/Tree.lua"
  "widgets/Tab.lua"
  "widgets/Input.lua"
  "widgets/Combo.lua"
  "widgets/Plot.lua"
  "widgets/Table.lua"
)

cat > "$OUT_FILE" <<'LUA'
local __irisEnv = nil
do
    local ok, envOrErr = pcall(function()
        if type(getgenv) == "function" then
            return getgenv()
        end
        return nil
    end)
    if ok and type(envOrErr) == "table" then
        __irisEnv = envOrErr
        local existing = rawget(__irisEnv, "Iris")
        if existing ~= nil then
            pcall(function()
                if type(existing.Shutdown) == "function" then
                    existing.Shutdown()
                end
            end)
            __irisEnv.Iris = nil
        end
    end
end

local __modules = {}
local __cache = {}
local __loading = {}

local function __define(path, loader)
    __modules[path] = loader
end

local function __newNode(path, name, parent)
    local node = {
        __path = path,
        Name = name,
        Parent = parent,
    }
    if parent ~= nil then
        parent[name] = node
    end
    return node
end

local __nodes = {}
__nodes.root = __newNode("init.lua", "Iris", nil)
__nodes.Types = __newNode("Types.lua", "Types", __nodes.root)
__nodes.WidgetTypes = __newNode("WidgetTypes.lua", "WidgetTypes", __nodes.root)
__nodes.PubTypes = __newNode("PubTypes.lua", "PubTypes", __nodes.root)
__nodes.Internal = __newNode("Internal.lua", "Internal", __nodes.root)
__nodes.config = __newNode("config.lua", "config", __nodes.root)
__nodes.API = __newNode("API.lua", "API", __nodes.root)
__nodes.demoWindow = __newNode("demoWindow.lua", "demoWindow", __nodes.root)
__nodes.widgets = __newNode("widgets/init.lua", "widgets", __nodes.root)
__nodes.widgets_Root = __newNode("widgets/Root.lua", "Root", __nodes.widgets)
__nodes.widgets_Window = __newNode("widgets/Window.lua", "Window", __nodes.widgets)
__nodes.widgets_Menu = __newNode("widgets/Menu.lua", "Menu", __nodes.widgets)
__nodes.widgets_Format = __newNode("widgets/Format.lua", "Format", __nodes.widgets)
__nodes.widgets_Text = __newNode("widgets/Text.lua", "Text", __nodes.widgets)
__nodes.widgets_Button = __newNode("widgets/Button.lua", "Button", __nodes.widgets)
__nodes.widgets_Checkbox = __newNode("widgets/Checkbox.lua", "Checkbox", __nodes.widgets)
__nodes.widgets_RadioButton = __newNode("widgets/RadioButton.lua", "RadioButton", __nodes.widgets)
__nodes.widgets_Image = __newNode("widgets/Image.lua", "Image", __nodes.widgets)
__nodes.widgets_Tree = __newNode("widgets/Tree.lua", "Tree", __nodes.widgets)
__nodes.widgets_Tab = __newNode("widgets/Tab.lua", "Tab", __nodes.widgets)
__nodes.widgets_Input = __newNode("widgets/Input.lua", "Input", __nodes.widgets)
__nodes.widgets_Combo = __newNode("widgets/Combo.lua", "Combo", __nodes.widgets)
__nodes.widgets_Plot = __newNode("widgets/Plot.lua", "Plot", __nodes.widgets)
__nodes.widgets_Table = __newNode("widgets/Table.lua", "Table", __nodes.widgets)

local function __require(module)
    local path = module and module.__path
    local loader = __modules[path]
    if loader == nil then
        error(("Bundled module missing: %s"):format(tostring(path)), 2)
    end

    if __cache[path] ~= nil then
        return __cache[path]
    end

    if __loading[path] then
        error(("Cyclic require while loading: %s"):format(path), 2)
    end

    __loading[path] = true
    local ok, value = pcall(loader, module, __require)
    __loading[path] = nil

    if not ok then
        error(value, 0)
    end

    if value == nil then
        value = true
    end

    __cache[path] = value
    return value
end

LUA

for module_path in "${MODULES[@]}"; do
  printf "__define('%s', function(script, require)\n" "$module_path" >> "$OUT_FILE"
  tr -d '\r' < "$ROOT_DIR/$module_path" >> "$OUT_FILE"
  printf "\nend)\n\n" >> "$OUT_FILE"
done

cat >> "$OUT_FILE" <<'LUA'
local Iris = __require(__nodes.root)

if __irisEnv ~= nil then
    __irisEnv.Iris = Iris
end

pcall(function()
    if Iris.Internal and Iris.Internal._started == false and Iris.Internal._shutdown == false then
        Iris.Init(nil, nil, true)
    end
end)

return Iris
LUA

echo "Wrote $OUT_FILE"
