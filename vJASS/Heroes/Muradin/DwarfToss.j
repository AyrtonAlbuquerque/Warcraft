library DwarfToss requires Spell, Missiles, Utilities, NewBonus, Slow optional Avatar
    /* ------------------------------ Dwarf Toss v1.0 by Chopinski ----------------------------- */
    // Credits:
    //     Zipfinator    - Icon
    //     AZ            - Model
    /* ------------------------------------------ END ------------------------------------------ */
    
    /* ----------------------------------------------------------------------------------------- */
    /*                                       Configuration                                       */
    /* ----------------------------------------------------------------------------------------- */
    globals
        // The raw code of the ability
        private constant integer ABILITY    = 'Mrd3'
        // The leap duration
        private constant real   SPEED       = 1500
        // The impact model
        private constant string MODEL       = "Abilities\\Weapons\\AncientProtectorMissile\\AncientProtectorMissile.mdl"
        // The impact scale
        private constant real   SCALE       = 1.
        // The trail model
        private constant string TRAIL_MODEL = "Abilities\\Weapons\\RexxarMissile\\RexxarMissile.mdl"
        // The trail scale
        private constant real   TRAIL_SCALE = 1.2
        // The buff model
        private constant string BUFF_MODEL  = "Armor Stimulus Purple.mdl"
        // The buff point
        private constant string BUFF_POINT  = "overhead"
        // The slow model
        private constant string SLOW_MODEL  = "Abilities\\Spells\\Orc\\StasisTrap\\StasisTotemTarget.mdl"
        // The slow model attachment point
        private constant string SLOW_POINT  = "overhead"
    endglobals

    // The Leap max distance
    private function GetMaxDistance takes unit source, integer level returns real
         return BlzGetAbilityRealLevelField(BlzGetUnitAbility(source, ABILITY), ABILITY_RLF_CAST_RANGE, level - 1)
    endfunction

    // The damage on landing
    private function GetDamage takes unit source, integer level returns real
         return 40. * level + (0.25 * level * GetHeroStr(source, true)) + (0.1 * level * GetUnitBonus(source, BONUS_SPELL_POWER))
    endfunction

    // The leap AoE
    private function GetAoE takes unit source, integer level returns real
        static if LIBRARY_Avatar then
            if GetUnitAbilityLevel(source, Avatar_BUFF) > 0 then
                return 2 * BlzGetAbilityRealLevelField(BlzGetUnitAbility(source, ABILITY), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
            else
                return BlzGetAbilityRealLevelField(BlzGetUnitAbility(source, ABILITY), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
            endif
        else
            return BlzGetAbilityRealLevelField(BlzGetUnitAbility(source, ABILITY), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
        endif
    endfunction

    // The Slow amount
    private function GetSlow takes unit source, integer level returns real
        return 0.1 + 0.05 * level
    endfunction

    // The duration of the slow
    private function GetSlowDuration takes unit source, integer level returns real
        return 3. + 0.*level
    endfunction

    // The bonus armor gained
    private function GetBonusArmor takes unit source, integer level returns real
        return 5. * level
    endfunction

    // The bonus magic resistance gained
    private function GetBonusMagicResistance takes unit source, integer level returns real
        return 5. * level
    endfunction

    // The duration of the bonus armor and magic resistance
    private function GetDuration takes unit source, integer level returns real
        return 6. +  0.*level
    endfunction

    // The leap unit filter.
    private function UnitFilter takes player p, unit u returns boolean
        return UnitAlive(u) and IsUnitEnemy(u, p) and not IsUnitType(u, UNIT_TYPE_STRUCTURE)
    endfunction

    /* ----------------------------------------------------------------------------------------- */
    /*                                           System                                          */
    /* ----------------------------------------------------------------------------------------- */
    private struct Leap extends Missile
        real aoe
        real slow
        real timeout
        integer level
        real slowDuration
        
        private method onPause takes nothing returns boolean
            return true
        endmethod
        
        private method onFinish takes nothing returns boolean
            local group g = CreateGroup()
            local unit u

            call DestroyEffect(AddSpecialEffectEx(MODEL, x, y, 0, SCALE))
            call GroupEnumUnitsInRange(g, x, y, aoe, null)
            call SetUnitAnimation(unit, "Stand")
            call SetUnitFlyHeight(unit, 0, 0)

            loop
                set u = FirstOfGroup(g)
                exitwhen u == null
                    if UnitFilter(owner, u) then
                        if UnitDamageTarget(unit, u, damage, false, false, ATTACK_TYPE_NORMAL, DAMAGE_TYPE_MAGIC, null) then
                            call SlowUnit(unit, u, slow, slowDuration, SLOW_MODEL, SLOW_POINT, false)
                        endif
                    endif
                call GroupRemoveUnit(g, u)
            endloop

            if UnitAlive(unit) then
                call AddUnitBonusTimed(unit, BONUS_ARMOR, GetBonusArmor(unit, level), timeout)
                call AddUnitBonusTimed(unit, BONUS_MAGIC_RESISTANCE, GetBonusMagicResistance(unit, level), timeout)
                call DestroyEffectTimed(AddSpecialEffectTarget(BUFF_MODEL, unit, BUFF_POINT), timeout)
            endif

            call DestroyGroup(g)

            set g = null

            return false
        endmethod
    endstruct

    private struct DwarfToss extends Spell
        private method onTooltip takes unit source, integer level, ability spell returns string
            return "|cffffcc00Muradin|r leaps towards the target location, dealing |cff00ffff" + N2S(GetDamage(source, level), 0) + " Magic|r damage and |cffffcc00Slowing|r enemy units within |cffffcc00" + N2S(GetAoE(source, level), 0) + " AoE|r by |cffffcc00" + N2S(GetSlow(source, level) * 100, 0) + "%|r for |cffffcc00" + N2S(GetSlowDuration(source, level), 0) + "|r seconds. Upon landing |cffffcc00Muradin|r gains |cffffcc00" + N2S(GetBonusArmor(source, level), 0) + "|r |cff808080Armor|r and |cff00ffffMagic Resistance|r for |cffffcc00" + N2S(GetDuration(source, level), 0) + "|r seconds."
        endmethod

        private method onCast takes nothing returns nothing
            local real point = DistanceBetweenCoordinates(Spell.source.x, Spell.source.y, Spell.x, Spell.y)
            local real angle = AngleBetweenCoordinates(Spell.source.x, Spell.source.y, Spell.x, Spell.y)
            local real distance = GetMaxDistance(Spell.source.unit, Spell.level)
            local Leap leap
            
            if point < distance then
                set distance = point
            endif
            
            set leap = Leap.create(Spell.source.x, Spell.source.y, 0, Spell.source.x + distance*Cos(angle), Spell.source.y + distance*Sin(angle), 0)
            set leap.speed = SPEED
            set leap.owner = Spell.source.player
            set leap.unit = Spell.source.unit
            set leap.source = Spell.source.unit
            set leap.arc = 60 * bj_DEGTORAD
            set leap.level = Spell.level
            set leap.aoe = GetAoE(Spell.source.unit, Spell.level)
            set leap.slow = GetSlow(Spell.source.unit, Spell.level)
            set leap.damage = GetDamage(Spell.source.unit, Spell.level)
            set leap.timeout = GetDuration(Spell.source.unit, Spell.level)
            set leap.slowDuration = GetSlowDuration(Spell.source.unit, Spell.level)
            
            call BlzSetAbilityRealLevelField(Spell.ability, ABILITY_RLF_FOLLOW_THROUGH_TIME, Spell.level - 1, distance/SPEED)
            call SetUnitAnimation(Spell.source.unit, "Spell Slam")
            call leap.attach(TRAIL_MODEL, 0, 0, 0, TRAIL_SCALE)
            call leap.launch()
        endmethod
        
        private static method onInit takes nothing returns nothing
            call RegisterSpell(thistype.allocate(), ABILITY)
            call SetAbilityCastingPoint(ABILITY, 0)
        endmethod
    endstruct
endlibrary