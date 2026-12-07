OnInit("EagleEye", function (requires)
    requires "Class"
    requires "Spell"
    requires "Bonus"
    requires "Missiles"
    requires "Utilities"

    -- ----------------------------- Eagle's Eye v1.2 by Chopinski ----------------------------- --

    -- ----------------------------------------------------------------------------------------- --
    --                                       Configuration                                       --
    -- ----------------------------------------------------------------------------------------- --
    -- The ability raw code
    local ABILITY       = S2A('Rex4')
    -- The missile model
    local MODEL         = "Eagle.mdl"
    -- The missile scale
    local SCALE         = 0.75
    -- The model used for the blind effect
    local BLIND_MODEL   = "Blindness.mdl"
    -- The blind model attachment point
    local ATTACH        = "overhead"
    -- The model used when the eagle hits its target
    local DEATH_MODEL   = "Ephemeral Slash Silver.mdl"
    -- The death model scale
    local DEATH_SCALE   = 1.5
    -- The model used for the dash effect
    -- The model used for the dash effect
    local DASH_MODEL    = "Windwalk.mdl"
    -- The dash model scale
    local DASH_SCALE    = 1.
    -- The model used for the damage effect
    local DAMAGE_MODEL  = "Ephemeral Cut Jade.mdl"
    -- The damage model attachment point
    local DAMAGE_ATTACH = "chest"
    -- The missile speed
    local SPEED         = 1500
    -- The missile final height
    local HEIGHT        = 250
    -- The eagle search period
    local PERIOD        = 0.5

    -- The amount of damage dealt
    local function GetDamage(source, level, isTree)
        if isTree then
            return (100. * level) + (0.3 * level * GetUnitBonus(source, BONUS_SPELL_POWER)) + (0.5 * (BlzGetUnitBaseDamage(source, 0) + GetUnitBonus(source, BONUS_DAMAGE)))
        else
            return (100. * level) + (0.5 * level * (BlzGetUnitBaseDamage(source, 0) + GetUnitBonus(source, BONUS_DAMAGE))) + (0.25 * GetUnitBonus(source, BONUS_SPELL_POWER))
        end
    end

    -- How far the eagle will go when targeting the ground 
    local function GetMaxDistance(source, level)
        return 1000. + 0. * level
    end

    -- The amount of vision granted while the missile travels and the aoe used to detect units
    local function GetVisionRange(source, level)
        return 1000. + 200. * level
    end

    -- The AoE for the damage
    local function GetAoE(source, level, isTree)
        if isTree then
            return 400. + 0. * level
        else
            return BlzGetAbilityRealLevelField(BlzGetUnitAbility(source, ABILITY), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
        end
    end

    local function GetSearchAoE(source, level)
        return 600. + 0. * level
    end

    -- The duration of the vision debuff
    local function GetBlindDuration(source, level)
        return 6. + 0.*level
    end

    -- The duration that the ealge will stay in place searching
    local function GetDuration(source, level)
        return BlzGetAbilityRealLevelField(BlzGetUnitAbility(source, ABILITY), ABILITY_RLF_DURATION_HERO, level - 1)
    end

    -- The unit detection filter
    local function UnitFilter(owner, target)
        return UnitAlive(target) and IsUnitEnemy(target, owner) and not IsUnitType(target, UNIT_TYPE_STRUCTURE)
    end

    -- The unit damage filter
    local function DamageFilter(owner, target)
        return UnitAlive(target) and IsUnitEnemy(target, owner) and not IsUnitType(target, UNIT_TYPE_STRUCTURE)
    end

    -- ----------------------------------------------------------------------------------------- --
    --                                           System                                          --
    -- ----------------------------------------------------------------------------------------- --
    do
        Eagle = Class(Missile)

        function Eagle:onUnit(unit)
            if DamageFilter(self.owner, unit) then
                if UnitDamageTarget(self.source, unit, self.damage, false, false, ATTACK_TYPE_NORMAL, DAMAGE_TYPE_MAGIC, nil) then
                    if UnitAlive(unit) then
                        AddUnitBonusTimed(unit, BONUS_SIGHT_RANGE, -10000, self.time) 
                        DestroyEffect(AddSpecialEffectTarget(DAMAGE_MODEL, unit, DAMAGE_ATTACH))
                        DestroyEffectTimed(AddSpecialEffectTarget(BLIND_MODEL, unit, ATTACH), self.time)
                    end
                end
            end

            return false
        end

        function Eagle:onFinish()
            if self.targeted then
                if not self.target then
                    self.timer = CreateTimer()
                    self.group = CreateGroup()
                    self.animation = "Stand"

                    self:pause(true)
                    self:detach(self.attachment)
                    TimerStart(self.timer, PERIOD, true, function()
                        self.timeout = self.timeout - PERIOD

                        if self.timeout > 0 then
                            GroupEnumUnitsInRange(self.group, self.x, self.y, self.search, nil)

                            local u = FirstOfGroup(self.group)

                            while u do
                                if UnitFilter(self.owner, u) then
                                    self:deflect(GetUnitX(u), GetUnitY(u), 50)

                                    self.target = u
                                    self.animation = "Walk Fast 2"
                                    self.attachment = self:attach(DASH_MODEL, 0, 0, 0, DASH_SCALE)

                                    self:pause(false)
                                    PauseTimer(self.timer)
                                    DestroyTimer(self.timer)

                                    break
                                end

                                GroupRemoveUnit(self.group, u)
                                u = FirstOfGroup(self.group)
                            end
                        else
                            PauseTimer(self.timer)
                            DestroyTimer(self.timer)
                            self:terminate()
                        end
                    end)
                else
                    GroupEnumUnitsInRange(self.group, self.x, self.y, self.aoe, nil)

                    local u = FirstOfGroup(self.group)

                    while u do
                        if DamageFilter(self.owner, u) then
                            if UnitDamageTarget(self.source, u, self.damage, false, false, ATTACK_TYPE_NORMAL, DAMAGE_TYPE_MAGIC, nil) then
                                if UnitAlive(u) then
                                    AddUnitBonusTimed(u, BONUS_SIGHT_RANGE, -10000, self.time) 
                                    DestroyEffect(AddSpecialEffectTarget(DAMAGE_MODEL, u, DAMAGE_ATTACH))
                                    DestroyEffectTimed(AddSpecialEffectTarget(BLIND_MODEL, u, ATTACH), self.time)
                                end
                            end
                        end

                        GroupRemoveUnit(self.group, u)
                        u = FirstOfGroup(self.group)
                    end

                    DestroyEffect(AddSpecialEffectEx(DEATH_MODEL, self.x, self.y, 50, DEATH_SCALE))

                    self.targeted = false
                end
            end

            return not self.targeted
        end

        function Eagle:onRemove()
            DestroyGroup(self.group)

            self.alpha = 0
            self.group = nil
            self.timer = nil
            self.attachment = nil
        end
    end

    do
        EagleEye = Class(Spell)

        function EagleEye:onTooltip(source, level, ability)
            return "|cffffcc00Rexxar|r sends an eagle to the targeted |cff00ff00Location|r or |cff00ff00Tree|r. When targeting the ground, in its path the eagle will deal |cff00ffff" .. N2S(GetDamage(source, level, false), 0) .. " Magic|r damage and |cffffcc00Blind|r enemy units within |cffffcc00" .. N2S(GetAoE(source, level, false), 0) .. " AoE|r for |cffffcc00" .. N2S(GetBlindDuration(source, level), 0) .. "|r seconds. When targeting a |cff00ff00Tree|r the eagle will remain in its position for |cffffcc00" .. N2S(GetDuration(source, level), 0) .. "|r seconds , revealing |cffffcc00" .. N2S(GetVisionRange(source, level), 0) .. "|r |cffffcc00AoE|r. When any enemy unit comes in range, the eagle will lunge towards it, dealing |cff00ffff" .. N2S(GetDamage(source, level, true), 0) .. " Magic|r damage and |cffffcc00Blinding|r all enemy units within |cffffcc00" .. N2S(GetAoE(source, level, true), 0) .. " AoE|r for |cffffcc00" .. N2S(GetBlindDuration(source, level), 0) .. "|r seconds.\n\n|cffffcc00Eagle's Eye|r can hold up to |cffffcc003|r Charges"
        end

        function EagleEye:onCast()
            local eagle

            if Spell.destructable then
                eagle = Eagle.create(Spell.source.x, Spell.source.y, 50, Spell.x, Spell.y, HEIGHT)
                eagle.targeted = true
                eagle.aoe = GetAoE(Spell.source.unit, Spell.level, true)
                eagle.search = GetSearchAoE(Spell.source.unit, Spell.level)
                eagle.damage = GetDamage(Spell.source.unit, Spell.level, true)
            else
                local offset = GetMaxDistance(Spell.source.unit, Spell.level)
                local angle = AngleBetweenCoordinates(Spell.source.x, Spell.source.y, Spell.x, Spell.y)

                eagle = Eagle.create(Spell.source.x, Spell.source.y, 50, Spell.source.x + offset * math.cos(angle), Spell.source.y + offset * math.sin(angle), 50)
                eagle.targeted = false
                eagle.flatPath = true
                eagle.collision = GetAoE(Spell.source.unit, Spell.level, false)
                eagle.damage = GetDamage(Spell.source.unit, Spell.level, false)
            end

            eagle.model = MODEL
            eagle.scale = SCALE
            eagle.speed = SPEED
            eagle.source = Spell.source.unit
            eagle.owner = Spell.source.player
            eagle.level = Spell.level
            eagle.animation = "Walk Fast 2"
            eagle.vision = GetVisionRange(Spell.source.unit, Spell.level)
            eagle.time = GetBlindDuration(Spell.source.unit, Spell.level)
            eagle.timeout = GetDuration(Spell.source.unit, Spell.level)
            eagle.attachment = eagle:attach(DASH_MODEL, 0, 0, 0, DASH_SCALE)

            eagle:launch()
        end

        function EagleEye.onInit()
            RegisterSpell(EagleEye.allocate(), ABILITY)
        end
    end
end)