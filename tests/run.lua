-- Lua 5.1. Each suite gets its own simulated WoW globals.
local function run(file,locale)
    local env=setmetatable({TEST_LOCALE=locale},{__index=_G})
    env._G=env
    env.loadfile=function(path)
        local fn,err=loadfile(path)
        if fn then setfenv(fn,env) end
        return fn,err
    end
    assert(env.loadfile("tests/"..file..".lua"))()
end
run("locales")
run("peers")
for _,locale in ipairs({"enUS","deDE","frFR","esES","esMX","itIT","ptBR","ruRU","koKR","zhCN","zhTW"}) do
    run("simulation",locale)
end
