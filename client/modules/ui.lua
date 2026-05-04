---@diagnostic disable: undefined-global
local config = lib.load('shared.config')

local M = {}

---@param msg string
---@param kind 'success'|'error'|'inform'|nil
function M.notify(msg, kind)
    lib.notify({ description = msg, type = kind or 'inform' })
end

---@param hackCfg { iterations:integer, difficulty:integer, numberOfKeys:integer }|nil
---@return boolean success
function M.runHack(hackCfg)
    local cfg = hackCfg or config.hackDefaults
    return exports.bl_ui:KeyCircle(cfg.iterations, cfg.difficulty, cfg.numberOfKeys) and true or false
end

return M
