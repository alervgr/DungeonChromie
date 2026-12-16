-- Lua 5.1. Each suite gets its own simulated WoW globals.
local function run(file,locale,withoutCombatLog)
    local env=setmetatable({TEST_LOCALE=locale,TEST_NO_COMBAT_LOG=withoutCombatLog},{__index=_G})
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
run("rundata")
run("simulation","enUS",true)
for _,locale in ipairs({"enUS","deDE","frFR","esES","esMX","itIT","ptBR","ruRU","koKR","zhCN","zhTW"}) do
    run("simulation",locale)
end
