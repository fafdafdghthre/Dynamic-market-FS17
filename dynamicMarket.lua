DynamicMarket = {}
DynamicMarket.seasonLength = 6 -- days per season
DynamicMarket.currentDay = 0
DynamicMarket.currentSeason = 1
DynamicMarket.eventActive = false
DynamicMarket.eventTimer = 0

-- Track how much player sold
DynamicMarket.soldLiters = {}

function DynamicMarket:loadMap(name)
    print("Dynamic Market Loaded")
end

function DynamicMarket:update(dt)

    if g_currentMission == nil then return end

    -- Day tracking
    local day = g_currentMission.environment.currentDay
    if day ~= self.currentDay then
        self.currentDay = day
        self:onNewDay()
    end

end

function DynamicMarket:onNewDay()

    -- Update season
    self.currentSeason = math.floor(self.currentDay / self.seasonLength) % 4 + 1

    -- Recover prices slowly
    for fillType, liters in pairs(self.soldLiters) do
        self.soldLiters[fillType] = math.max(liters - 20000, 0)
    end

    -- Random event every 5 days
    if self.currentDay % 5 == 0 then
        self:triggerRandomEvent()
    end

end

function DynamicMarket:getSeasonMultiplier(fillType)

    local multipliers = {
        [1] = 0.95, -- Spring
        [2] = 1.05, -- Summer
        [3] = 1.15, -- Autumn
        [4] = 1.10  -- Winter
    }

    return multipliers[self.currentSeason] or 1.0
end

function DynamicMarket:getDemandMultiplier(fillType)

    local sold = self.soldLiters[fillType] or 0
    local penalty = (sold / 100000) * 0.03
    penalty = math.min(penalty, 0.4)

    return 1 - penalty
end

function DynamicMarket:triggerRandomEvent()

    local event = math.random(1,3)

    if event == 1 then
        print("EVENT: Drought")
        self.eventMultiplier = 1.25
    elseif event == 2 then
        print("EVENT: Export Boom")
        self.eventMultiplier = 1.30
    else
        print("EVENT: Market Crash")
        self.eventMultiplier = 0.75
    end

    self.eventActive = true
    self.eventTimer = 3 -- lasts 3 days

end

-- Hook into price calculation
function DynamicMarket:calculatePrice(superFunc, fillType, useGreatDemand)

    local basePrice = superFunc(fillType, useGreatDemand)

    local seasonMulti = self:getSeasonMultiplier(fillType)
    local demandMulti = self:getDemandMultiplier(fillType)
    local eventMulti = self.eventActive and self.eventMultiplier or 1.0

    local finalPrice = basePrice * seasonMulti * demandMulti * eventMulti

    return finalPrice
end

-- Track selling
function DynamicMarket:onSell(fillType, liters)

    if self.soldLiters[fillType] == nil then
        self.soldLiters[fillType] = 0
    end

    self.soldLiters[fillType] = self.soldLiters[fillType] + liters

end


addModEventListener(DynamicMarket)

-- Override economy function
if EconomyManager ~= nil then
    EconomyManager.getPricePerLiter = Utils.overwrittenFunction(
        EconomyManager.getPricePerLiter,
        DynamicMarket.calculatePrice
    )
end
