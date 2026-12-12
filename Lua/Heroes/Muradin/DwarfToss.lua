OnInit("DwarfToss", function (requires)
    requires "Class"
    requires "Spell"
    requires "Bonus"
    requires "Slow"
    requires "Missiles"
    requires "Utilities"
    requires.optional "Avatar"

    -- ------------------------------ Dwarf Toss v1.0 by Chopinski ----------------------------- --

    -- ----------------------------------------------------------------------------------------- --
    --                                       Configuration                                       --
    -- ----------------------------------------------------------------------------------------- --
    -- The raw code of the ability
    local ABILITY     = S2A('Mrd3')
    -- The leap duration
    local SPEED       = 1500
    -- The impact model
    local MODEL       = "Abilities\\Weapons\\AncientProtectorMissile\\AncientProtectorMissile.mdl"
    -- The impact scale
    local SCALE       = 1.
    -- The trail model
    local TRAIL_MODEL = "Abilities\\Weapons\\RexxarMissile\\RexxarMissile.mdl"
    -- The trail scale
    local TRAIL_SCALE = 1.2
    -- The buff model
    local BUFF_MODEL  = "Armor Stimulus Purple.mdl"
    -- The buff point
    local BUFF_POINT  = "overhead"
    -- The slow model
    local SLOW_MODEL  = "Abilities\\Spells\\Orc\\StasisTrap\\StasisTotemTarget.mdl"
    -- The slow model attachment point
    local SLOW_POINT  = "overhead"

    -- The Leap max distance
    local function GetMaxDistance(source, level)
         return BlzGetAbilityRealLevelField(BlzGetUnitAbility(source, ABILITY), ABILITY_RLF_CAST_RANGE, level - 1)
    end

    -- The damage on landing
    local function GetDamage(source, level)
         return 40. * level + (0.25 * level * GetHeroStr(source, true)) + (0.1 * level * GetUnitBonus(source, BONUS_SPELL_POWER))
    end

    -- The leap AoE
    local function GetAoE(source, level)
        if Avatar then
            if GetUnitAbilityLevel(source, Avatar_BUFF) > 0 then
                return 2 * BlzGetAbilityRealLevelField(BlzGetUnitAbility(source, ABILITY), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
            else
                return BlzGetAbilityRealLevelField(BlzGetUnitAbility(source, ABILITY), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
            end
        else
            return BlzGetAbilityRealLevelField(BlzGetUnitAbility(source, ABILITY), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
        end
    end

    -- The Slow amount
    local function GetSlow(source, level)
        return 0.1 + 0.05 * level
    end

    -- The duration of the slow
    local function GetSlowDuration(source, level)
        return 3. + 0.*level
    end

    -- The bonus armor gained
    local function GetBonusArmor(source, level)
        return 5. * level
    end

    -- The bonus magic resistance gained
    local function GetBonusMagicResistance(source, level)
        return 5. * level
    end

    -- The duration of the bonus armor and magic resistance
    local function GetDuration(source, level)
        return 6. +  0.*level
    end

    -- The leap unit filter.
    local function UnitFilter(player, unit)
        return UnitAlive(unit) and IsUnitEnemy(unit, player) and not IsUnitType(unit, UNIT_TYPE_STRUCTURE)
    end

    -- ----------------------------------------------------------------------------------------- --
    --                                           System                                          --
    -- ----------------------------------------------------------------------------------------- --
    local Leap = Class(Missile)
    
    do
        function Leap:onPause()
            return true
        end

        function Leap:onFinish()
            local group = CreateGroup()
            local unit

            DestroyEffect(AddSpecialEffectEx(MODEL, self.x, self.y, 0, SCALE))
            GroupEnumUnitsInRange(group, self.x, self.y, self.aoe, nil)
            SetUnitAnimation(self.unit, "Stand")
            SetUnitFlyHeight(self.unit, 0, 0)

            unit = FirstOfGroup(group)

            while unit do
                if UnitFilter(self.owner, unit) then
                    if UnitDamageTarget(self.unit, unit, self.damage, false, false, ATTACK_TYPE_NORMAL, DAMAGE_TYPE_MAGIC, nil) then
                        SlowUnit(self.unit, unit, self.slow, self.slowDuration, SLOW_MODEL, SLOW_POINT, false)
                    end
                end
                
                GroupRemoveUnit(group, unit)
                unit = FirstOfGroup(group)
            end

            if UnitAlive(self.unit) then
                AddUnitBonusTimed(self.unit, BONUS_ARMOR, GetBonusArmor(self.unit, self.level), self.timeout)
                AddUnitBonusTimed(self.unit, BONUS_MAGIC_RESISTANCE, GetBonusMagicResistance(self.unit, self.level), self.timeout)
                DestroyEffectTimed(AddSpecialEffectTarget(BUFF_MODEL, self.unit, BUFF_POINT), self.timeout)
            end

            DestroyGroup(group)

            return false
        end
    end

    do
        DwarfToss = Class(Spell)

        function DwarfToss:onTooltip(source, level, ability)
            return "|cffffcc00Muradin|r leaps towards the target location, dealing |cff00ffff" .. N2S(GetDamage(source, level), 0) .. " Magic|r damage and |cffffcc00Slowing|r enemy units within |cffffcc00" .. N2S(GetAoE(source, level), 0) .. " AoE|r by |cffffcc00" .. N2S(GetSlow(source, level) * 100, 0) .. "%|r for |cffffcc00" .. N2S(GetSlowDuration(source, level), 0) .. "|r seconds. Upon landing |cffffcc00Muradin|r gains |cffffcc00" .. N2S(GetBonusArmor(source, level), 0) .. "|r |cff808080Armor|r and |cff00ffffMagic Resistance|r for |cffffcc00" .. N2S(GetDuration(source, level), 0) .. "|r seconds."
        end

        function DwarfToss:onCast()
            local point = DistanceBetweenCoordinates(Spell.source.x, Spell.source.y, Spell.x, Spell.y)
            local angle = AngleBetweenCoordinates(Spell.source.x, Spell.source.y, Spell.x, Spell.y)
            local distance = GetMaxDistance(Spell.source.unit, Spell.level)
            
            if point < distance then
                distance = point
            end
            
            local leap = Leap.create(Spell.source.x, Spell.source.y, 0, Spell.source.x + distance*math.cos(angle), Spell.source.y + distance*math.sin(angle), 0)
            
            leap.speed = SPEED
            leap.owner = Spell.source.player
            leap.unit = Spell.source.unit
            leap.source = Spell.source.unit
            leap.arc = 60 * bj_DEGTORAD
            leap.level = Spell.level
            leap.aoe = GetAoE(Spell.source.unit, Spell.level)
            leap.slow = GetSlow(Spell.source.unit, Spell.level)
            leap.damage = GetDamage(Spell.source.unit, Spell.level)
            leap.timeout = GetDuration(Spell.source.unit, Spell.level)
            leap.slowDuration = GetSlowDuration(Spell.source.unit, Spell.level)

            BlzSetAbilityRealLevelField(Spell.ability, ABILITY_RLF_FOLLOW_THROUGH_TIME, Spell.level - 1, distance/SPEED)
            SetUnitAnimation(Spell.source.unit, "Spell Slam")
            leap:attach(TRAIL_MODEL, 0, 0, 0, TRAIL_SCALE)
            leap:launch()
        end

        function DwarfToss.onInit()
            RegisterSpell(DwarfToss.allocate(), ABILITY)
            SetAbilityCastingPoint(ABILITY, 0)
        end
    end
end)