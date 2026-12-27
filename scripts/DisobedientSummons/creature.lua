---@diagnostic disable: undefined-field
---@omw-context local
local I = require("openmw.interfaces")
local storage = require("openmw.storage")
local nearby = require("openmw.nearby")
local types = require("openmw.types")
local self = require("openmw.self")
local core = require("openmw.core")
local async = require("openmw.async")

local settingsCache = require("scripts.DisobedientSummons.utils.settingsCache")

local settings = settingsCache.new(storage.globalSection("SettingsDisobedientSummons"), async)
local l10n = core.l10n("DisobedientSummons")
local toScan = { nearby.actors, nearby.players }
local cooldown = 1

local state = I.FollowerDetectionUtil.getState()
local summoner = state.leader
local newSummonerCandidate
local newSummonerCandidateConj = 0
local deltaTime = 0
local pendingActors = {}

for _, player in ipairs(nearby.players) do
    player:sendEvent("DisobedientSummons_addToDisobedientList", self.id)
end

local function isSummonerCreature(currActor)
    local spells = currActor.type.spells(currActor)
    for _, spell in ipairs(spells) do
        local effects = core.magic.spells.records[spell.id].effects
        for _, effect in ipairs(effects) do
            if effect.id:find("^summon") then
                return true
            end
        end
    end
    return false
end

local function isValidSummoner(newSummoner, oldSummoner, selfPos)
    if newSummoner == oldSummoner
        or (selfPos - newSummoner.position):length() > settings.maxDistance
        or newSummoner.type.isDead(newSummoner)
    then
        return false
    end

    if newSummoner.type == types.NPC then
        return true
    else
        return isSummonerCreature(newSummoner)
    end
end

local function morePowerful(newSummoner, oldSummoner)
    local conjuration = types.NPC.stats.skills.conjuration
    local creatureConj = settings.creatureConjurationSkill
    local actorConj = types.NPC.objectIsInstance(newSummoner)
        and conjuration(newSummoner).modified
        or creatureConj
    local summonerConj = types.NPC.objectIsInstance(oldSummoner)
        and conjuration(oldSummoner).modified
        or creatureConj
    return actorConj - summonerConj > settings.conjurationDifference
end

local function log()
    if not settings.enableMessages then return end
    local selfName = self.type.records[self.recordId].name
    local summonerName = summoner.type == types.Player
        and "you"
        or summoner.type.records[summoner.recordId].name
    local message = l10n(
        "msg_disobeyed",
        { summon = selfName, master = summonerName }
    )
    for _, player in ipairs(nearby.players) do
        player:sendEvent(
            "ShowMessage",
            { message = message }
        )
    end
end

local function switchSummoner()
    I.AI.startPackage({
        type = "Follow",
        target = newSummonerCandidate,
        cancelOther = true,
    })
    summoner = newSummonerCandidate
    newSummonerCandidate = nil
    newSummonerCandidateConj = 0
    log()
end

local function onUpdate(dt)
    deltaTime = deltaTime + dt
    if #pendingActors == 0 then
        if deltaTime < cooldown then
            return
        end

        deltaTime = 0

        -- in case summoner has changed by this point
        if newSummonerCandidate and state.leader == summoner then
            switchSummoner()
        end

        for _, objects in ipairs(toScan) do
            for _, obj in ipairs(objects) do
                pendingActors[#pendingActors + 1] = obj
            end
        end
    end

    local currActor = table.remove(pendingActors)

    if not isValidSummoner(currActor, summoner, self.position)
        or not morePowerful(currActor, summoner)
    then
        return
    end

    local currActorConj = types.NPC.objectIsInstance(currActor)
        and currActor.type.stats.skills.conjuration(currActor).modified
        or settings.creatureConjurationSkill
    if currActorConj > newSummonerCandidateConj then
        newSummonerCandidate = currActor
        newSummonerCandidateConj = currActorConj
    end
end

return {
    engineHandlers = {
        onUpdate = onUpdate,
    }
}
