-- What the option helpers share (Fonts.OutlineOption, Frames.BoxOptions, Keys.Option, and the
-- rest): an option made from a helper's own fields with the caller's `extra` laid over them. First
-- of the Lib files, so every helper can use it as it loads, and in the offline specs, which load
-- Lib files without Core.
local _, ns = ...

local pairs = pairs

---`option` with each of `extra`'s fields set on it (a `section`, `requires`, `added`, or one that
---replaces the helper's own, such as a `description`). Changes `option` and returns it.
---@param option table
---@param extra? table
---@return table option
function ns.OptionWith(option, extra)
    for key, value in pairs(extra or {}) do
        option[key] = value
    end
    return option
end
