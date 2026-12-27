---@diagnostic disable: undefined-field
---@omw-context player
local I = require("openmw.interfaces")
local self = require("openmw.self")
local core = require("openmw.core")
local util = require("openmw.util")
local ui = require("openmw.ui")

local dependencyChecker = require("scripts.DisobedientSummons.utils.dependencyChecker")
local l10n = core.l10n("DisobedientSummons")
local FDU = I.FollowerDetectionUtil
local damagedColor = util.color.commaString(core.getGMST("fontcolor_color_negative"))
local disobedientList = {}

dependencyChecker.checkAll("Disobedient Summons", {
    {
        plugin = "FollowerDetectionUtil.omwscripts",
        interface = FDU,
        minVersion = 7,
        curVersion = FDU and FDU.version or -1,
    }
})

local function registerBFF()
    local BFF = I.BestFriendsForever
    if not (BFF and BFF.version >= 7) then
        return
    end
    local line = {
                template = I.MWUI.templates.textNormal,
                props = {
                    text = l10n("tooltip_disobedient"),
                    textColor = damagedColor,
                    textSize = 16,
                    textShadow = true,
                    textAlignH = ui.ALIGNMENT.Center,
                    autoSize = true,
                    size = util.vector2(0, 0),
                },
            }
    BFF.registerFollowerTooltipField {
        name = "DisobedientSummons_disobedient",
        order = 3.01,
        getLayout = function(followerState)
            return disobedientList[followerState.actor.id] and line or nil
        end,
    }
end

self:sendEvent("DisobedientSummons_delayedBFFRegistration")

return {
    eventHandlers = {
        DisobedientSummons_addToDisobedientList = function(id)
            disobedientList[id] = true
        end,
        DisobedientSummons_delayedBFFRegistration = registerBFF,
    },
}
