---@diagnostic disable: undefined-global
-- Boot order: registry first (state store), then leaf services
-- (police, rewards), the manager that orchestrates them, and the
-- handlers last so all dependencies are constructed before callbacks
-- start being registered.
lib.load('server.modules.registry')
lib.load('server.modules.police')
lib.load('server.modules.rewards')
lib.load('server.modules.manager')
lib.load('server.modules.handlers')
