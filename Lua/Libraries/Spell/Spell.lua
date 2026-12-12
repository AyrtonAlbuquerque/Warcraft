OnInit("Spell", function(requires)
    requires "Class"
    requires "Unit"
    requires "Indexer"
    requires "RegisterPlayerUnitEvent"

    Spell = Class()

    local any = {}
    local array = {}
    local event = {}
    local struct = {}
    local learned = {}
    local castPoint = {}
    local unitPoint = {}
    local timer = CreateTimer()
    local location = Location(0, 0)

    Spell.sources = Unit.create(nil)
    Spell.targets = Unit.create(nil)

    Spell:property("x", { get = function(self) return GetSpellTargetX() end })

    Spell:property("y", { get = function(self) return GetSpellTargetY() end })

    Spell:property("z", { 
        get = function(self)
            MoveLocation(location, self.x, self.y)

            if self.target.unit then
                return self.target.z
            else
                return GetLocationZ(location)
            end
        end
    })

    Spell:property("id", { get = function(self) return GetSpellAbilityId() end })

    Spell:property("level", { get = function(self) return GetUnitAbilityLevel(self.source.unit, self.id) end })

    Spell:property("ability", { get = function(self) return BlzGetUnitAbility(self.source.unit, self.id) end })

    Spell:property("source", { 
        get = function(self) return Spell.sources end,
        set = function(self, unit) Spell.sources.unit = unit end
    })

    Spell:property("target", { 
        get = function(self) return Spell.targets end,
        set = function(self, unit) Spell.targets.unit = unit end
    })

    Spell:property("item", { get = function(self) return GetSpellTargetItem() end })

    Spell:property("destructable", { get = function(self) return GetSpellTargetDestructable() end })

    Spell:property("aoe", { 
        get = function(self) return BlzGetAbilityRealLevelField(self.ability, ABILITY_RLF_AREA_OF_EFFECT, self.level - 1) end,
        set = function(self, value) BlzSetAbilityRealLevelField(self.ability, ABILITY_RLF_AREA_OF_EFFECT, self.level - 1, value) end
    })

    Spell:property("cost", { 
        get = function(self) return BlzGetAbilityIntegerLevelField(self.ability, ABILITY_ILF_MANA_COST, self.level - 1) end,
        set = function(self, value) BlzSetAbilityIntegerLevelField(self.ability, ABILITY_ILF_MANA_COST, self.level - 1, value) end
    })

    Spell:property("castRange", { 
        get = function(self) return BlzGetAbilityRealLevelField(self.ability, ABILITY_RLF_CAST_RANGE, self.level - 1) end,
        set = function(self, value) BlzSetAbilityRealLevelField(self.ability, ABILITY_RLF_CAST_RANGE, self.level - 1, value) end
    })

    Spell:property("castTime", { 
        get = function(self) return BlzGetAbilityRealLevelField(self.ability, ABILITY_RLF_CASTING_TIME, self.level - 1) end,
        set = function(self, value) BlzSetAbilityRealLevelField(self.ability, ABILITY_RLF_CASTING_TIME, self.level - 1, value) end
    })

    Spell:property("cooldown", { 
        get = function(self) return BlzGetAbilityRealLevelField(self.ability, ABILITY_RLF_COOLDOWN, self.level - 1) end,
        set = function(self, value) BlzSetAbilityRealLevelField(self.ability, ABILITY_RLF_COOLDOWN, self.level - 1, value) end
    })

    Spell:property("duration", { 
        get = function(self) return BlzGetAbilityRealLevelField(self.ability, ABILITY_RLF_DURATION_NORMAL, self.level - 1) end,
        set = function(self, value) BlzSetAbilityRealLevelField(self.ability, ABILITY_RLF_DURATION_NORMAL, self.level - 1, value) end
    })

    Spell:property("durationHero", { 
        get = function(self) return BlzGetAbilityRealLevelField(self.ability, ABILITY_RLF_DURATION_HERO, self.level - 1) end,
        set = function(self, value) BlzSetAbilityRealLevelField(self.ability, ABILITY_RLF_DURATION_HERO, self.level - 1, value) end
    })

    Spell:property("tooltip", { 
        get = function(self) return BlzGetAbilityStringLevelField(self.ability, ABILITY_SLF_TOOLTIP_NORMAL_EXTENDED, self.level - 1) end,
        set = function(self, value) BlzSetAbilityStringLevelField(self.ability, ABILITY_SLF_TOOLTIP_NORMAL_EXTENDED, self.level - 1, value) end
    })

    Spell:property("isItem", { 
        get = function(self) 
            local order = GetUnitCurrentOrder(self.source.unit)

            return order >= 852008 and order <= 852013
        end 
    })

    Spell:property("isAlly", { get = function(self) return IsUnitAlly(self.target.unit, self.source.player) end })

    Spell:property("isEnemy", { get = function(self) return IsUnitEnemy(self.target.unit, self.source.player) end })

    function Spell.__restorePoint(unit)
        if unitPoint[unit] then
            BlzSetUnitRealField(unit, UNIT_RF_CAST_POINT, BlzGetUnitRealField(unit, UNIT_RF_CAST_POINT) - unitPoint[unit])

            unitPoint[unit] = nil
        end
    end

    function Spell.__applyPoint(unit)
        Spell.__restorePoint(unit)

        local point = castPoint[Spell.id]

        if point then
            local current = BlzGetUnitRealField(unit, UNIT_RF_CAST_POINT)

            if point < current then
                unitPoint[unit] = point - current

                BlzSetUnitRealField(unit, UNIT_RF_CAST_POINT, point)
            end
        end
    end

    function Spell.setCastPoint(id, value)
        castPoint[id] = value
    end

    function Spell.getCastPoint(id)
        return castPoint[id] or 0
    end

    function Spell.register(spell, id)
        if spell and id > 0 then
            struct[id] = spell
        end
    end

    function Spell.registerEffectEvent(ability, code)
        if type(code) == "function" then
            if not event[ability] then
                event[ability] = {}
            end

            table.insert(event[ability], code)
        end
    end

    function Spell.registerAnyEvent(code)
        if type(code) == "function" then
            table.insert(any, code)
        end
    end

    function Spell.__setup(source, target)
        if GetUnitAbilityLevel(source, FourCC('Aloc')) == 0 then
            Spell.source = source
            Spell.target = target
        end
    end

    function Spell.__onPeriod()
        for i = 1, #array do
            local this = array[i]
            local level = GetUnitAbilityLevel(this.unit, this.code)

            if level > 0 then
                BlzSetAbilityStringLevelField(this.ability, ABILITY_SLF_TOOLTIP_NORMAL_EXTENDED, level - 1, this.type:onTooltip(this.unit, level, this.ability))
            end
        end
    end

    function Spell.__onLearning()
        local source = GetLearningUnit()
        local skill = GetLearnedSkill()
        local level = GetUnitAbilityLevel(source, skill)
        local this = struct[skill]
        local spell

        if this then
            if this.onLearn then
                this:onLearn(source, skill, level)
            end

            if this.onTooltip and level == 1 and not (learned[skill] and learned[skill][source]) then
                spell = {}
                spell.type = this
                spell.code = skill
                spell.unit = source
                spell.ability = BlzGetUnitAbility(source, skill)

                if not learned[skill] then
                    learned[skill] = {}
                end

                learned[skill][source] = spell

                table.insert(array, spell)

                if #array == 1 then
                    TimerStart(timer, 1, true, Spell.__onPeriod)
                end
            end
        end
    end

    function Spell.__onCasting()
        local this = struct[Spell.id]
        local prevSrc = Spell.sources.unit
        local prevTgt = Spell.targets.unit
        local spell

        Spell.__restorePoint(GetTriggerUnit())
        Spell.__setup(GetTriggerUnit(), GetSpellTargetUnit())

        if event[Spell.id] then
            for i = 1, #event[Spell.id] do
                event[Spell.id][i]()
            end
        end

        for i = 1, #any do
            any[i]()
        end

        if this then
            if this.onTooltip then
                Spell.tooltip = this:onTooltip(Spell.source.unit, Spell.level, Spell.ability)

                if not learned[Spell.id] then
                    learned[Spell.id] = {}
                end

                if not learned[Spell.id][Spell.source.unit] then
                    spell = {}
                    spell.type = this
                    spell.code = Spell.id
                    spell.unit = Spell.source.unit
                    spell.ability = Spell.ability
                    
                    learned[Spell.id][Spell.source.unit] = spell

                    table.insert(array, spell)

                    if #array == 1 then
                        TimerStart(timer, 1, true, Spell.__onPeriod)
                    end
                end
            end

            if this.onCast then
                this:onCast()
            end
        end

        if prevSrc ~= nil then
            Spell.sources.unit = prevSrc
        end

        if prevTgt ~= nil then
            Spell.targets.unit = prevTgt
        end
    end

    function Spell.__onEnding()
        local this = struct[Spell.id]
        local prevSrc = Spell.sources.unit
        local prevTgt = Spell.targets.unit

        Spell.__restorePoint(GetTriggerUnit())
        Spell.__setup(GetTriggerUnit(), GetSpellTargetUnit())

        if this then
            if this.onEnd then
                this:onEnd()
            end
        end

        if prevSrc ~= nil then
            Spell.sources.unit = prevSrc
        end

        if prevTgt ~= nil then
            Spell.targets.unit = prevTgt
        end
    end

    function Spell.__onStarting()
        local this = struct[Spell.id]
        local prevSrc = Spell.sources.unit
        local prevTgt = Spell.targets.unit

        Spell.__setup(GetTriggerUnit(), GetSpellTargetUnit())

        if this then
            if this.onStart then
                this:onStart()
            end
        end

        if prevSrc ~= nil then
            Spell.sources.unit = prevSrc
        end

        if prevTgt ~= nil then
            Spell.targets.unit = prevTgt
        end
    end

    function Spell.__onFinishing()
        local this = struct[Spell.id]
        local prevSrc = Spell.sources.unit
        local prevTgt = Spell.targets.unit

        Spell.__setup(GetTriggerUnit(), GetSpellTargetUnit())

        if this then
            if this.onFinish then
                this:onFinish()
            end
        end

        if prevSrc ~= nil then
            Spell.sources.unit = prevSrc
        end

        if prevTgt ~= nil then
            Spell.targets.unit = prevTgt
        end
    end

    function Spell.__onChanneling()
        local this = struct[Spell.id]
        local prevSrc = Spell.sources.unit
        local prevTgt = Spell.targets.unit

        Spell.__applyPoint(GetTriggerUnit())
        Spell.__setup(GetTriggerUnit(), GetSpellTargetUnit())

        if this then
            if this.onChannel then
                this:onChannel()
            end
        end

        if prevSrc ~= nil then
            Spell.sources.unit = prevSrc
        end

        if prevTgt ~= nil then
            Spell.targets.unit = prevTgt
        end
    end

    function Spell.__onDeindex()
        local source = GetIndexUnit()
        local i = 1

        unitPoint[source] = nil

        if #array > 0 then
            while i <= #array do
                local self = array[i]

                if self.unit == source then
                    learned[self.code][source] = nil

                    array[i] = array[#array]
                    array[#array] = nil
                else
                    i = i + 1
                end
            end

            if #array == 0 then
                PauseTimer(timer)
            end
        end
    end

    function Spell.onInit()
        RegisterUnitDeindexEvent(Spell.__onDeindex)
        RegisterPlayerUnitEvent(EVENT_PLAYER_HERO_SKILL, Spell.__onLearning)
        RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_SPELL_CAST, Spell.__onStarting)
        RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_SPELL_EFFECT, Spell.__onCasting)
        RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_SPELL_ENDCAST, Spell.__onEnding)
        RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_SPELL_FINISH, Spell.__onFinishing)
        RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_SPELL_CHANNEL, Spell.__onChanneling)
    end

    -- ----------------------------------------------------------------------------------------- --
    --                                          Lua API                                          --
    -- ----------------------------------------------------------------------------------------- --
    function RegisterSpell(spell, id)
        Spell.register(spell, id)
    end

    function RegisterSpellEffectEvent(ability, code)
        Spell.registerEffectEvent(ability, code)
    end

    function RegisterAnySpellEvent(code)
        Spell.registerAnyEvent(code)
    end

    function GetAbilityCastingPoint(id)
        return Spell.getCastPoint(id)
    end

    function SetAbilityCastingPoint(id, value)
        Spell.setCastPoint(id, value)
    end
end)