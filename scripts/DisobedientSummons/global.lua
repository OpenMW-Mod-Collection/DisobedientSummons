---@diagnostic disable: undefined-field
---@omw-context global
local I = require("openmw.interfaces")
local storage = require("openmw.storage")
local async = require("openmw.async")
local types = require("openmw.types")
local core  = require("openmw.core")

local settingsCache = require("scripts.DisobedientSummons.utils.settingsCache")

local settings = settingsCache.new(storage.globalSection("SettingsDisobedientSummons"), async)
local scriptPath = "scripts/DisobedientSummons/creature.lua"

local function isDisobedient(summoner, summon)
    if not summoner or summon:hasScript(scriptPath) then
        return false
    end

    local attrs = summoner.type.stats.attributes
    local luck = attrs.luck(summoner)
    local willpower = attrs.willpower(summoner)
    local disobedientChance = settings.baseChance
        + luck.modified * settings.luckMod
        + willpower.modified * settings.willpowerMod

    -- obedience check
    if math.random() * 100 > disobedientChance then
        return false
    end

    if settings.ignoreCreatureSummoners
        and types.Creature.objectIsInstance(summoner)
    then
        local records = types.Creature.records
        local summonType = records[summon.recordId].type
        local summonerType = records[summoner.recordId].type
        if summonType == summonerType then
            return false
        end
    end

    return true
end

local function onActorActive(actor)
    if not I.FollowerDetectionUtil.isSummon(actor) then
        return
    end

    local followerList = I.FollowerDetectionUtil.getFollowerList()
    local state = followerList[actor.id]
    if not state then
        -- follower list needs 1 frame to initialize
        core.sendGlobalEvent("DisobedientSummons_delayedActiveCheck", actor)
        return
    end
    if not isDisobedient(state.leader, actor) then
        return
    end

    actor:addScript(scriptPath)
end

return {
    engineHandlers = {
        onActorActive = onActorActive,
    },
    eventHandlers = {
        DisobedientSummons_delayedActiveCheck = onActorActive
    }
}