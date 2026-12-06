scope WarMace
    /* ----------------------------------------------------------------------------------------- */
    /*                                       Configuration                                       */
    /* ----------------------------------------------------------------------------------------- */
    private constant function GetChance takes nothing returns real
        return 0.1
    endfunction

    private constant function GetShatteringBlowFactor takes nothing returns real
        return 1.
    endfunction

    private constant function GetShatteringBlowDuration takes nothing returns real
        return 3.
    endfunction

    private constant function GetArmorReduction takes nothing returns integer
        return 1
    endfunction

    private constant function GetDuration takes nothing returns real
        return 5.
    endfunction

    private constant function GetCleaveFactor takes nothing returns real
        return 1.
    endfunction

    private constant function GetAoE takes nothing returns real
        return 400.
    endfunction

    /* ----------------------------------------------------------------------------------------- */
    /*                                            Item                                           */
    /* ----------------------------------------------------------------------------------------- */
    struct WarMace extends Item
        static constant integer code = 'I02B'
        private static thistype array array

        // Attributes
        real health = 400
        real damage = 30
        real pierce = 0.4
        real strength = 15

        private unit unit
        private timer timer
        private integer key
        private effect effect
        private real reduction

        method destroy takes nothing returns nothing
            call ReleaseTimer(timer)
            call DestroyEffect(effect)

            if reduction > 0 and UnitAlive(unit) then
                call AddUnitBonus(unit, BONUS_ARMOR, reduction)
            endif

            set unit = null
            set timer = null
            set effect = null
            set array[key] = 0

            call deallocate()
        endmethod

        private method onTooltip takes unit u, item i, integer id returns string
            return "|cffffcc00Gives|r:\n+ |cffffcc00400|r Health\n+ |cffffcc0030|r Damage\n+ |cffffcc0015|r Strength\n+ |cffffcc0040%|r True Strike\n\n|cff00ff00Passive|r: |cffffcc00Vicious Strike|r: Attacks reduce the target |cff808080Armor|r by |cffffcc00" + N2S(GetArmorReduction(), 0) + "|r for |cffffcc00" + N2S(GetDuration(), 0) + "|r seconds. When attacking an enemy unit with |cffffcc000|r or |cffffcc00Negative|r |cff808080Armor|r, deal |cffffcc00" + N2S(GetCleaveFactor() * 100, 0) + "%|r of the damage dealt as |cff00ff00Cleave|r damage to nearby enemy units within |cffffcc00" + N2S(GetAoE(), 0) + " AoE|r.\n\n|cff00ff00Passive|r: |cffffcc00Shattering Blow|r: Attacks have a |cffffcc00" + N2S(GetChance() * 100, 0) + "%|r chance to completely shatter the target defenses, reducing its |cff808080Armor|r by |cffffcc00" + N2S(GetShatteringBlowFactor() * 100, 0) + "%|r for |cffffcc00" + N2S(GetShatteringBlowDuration(), 0) + "|r seconds. "
        endmethod

        private static method forGroup takes thistype this, unit u returns nothing
            call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Cleave\\CleaveDamageTarget.mdl", u, "chest"))
        endmethod

        private static method onExpire takes nothing returns nothing
            local thistype this = GetTimerData(GetExpiredTimer())

            call destroy()
        endmethod

        private static method onDamage takes nothing returns nothing
            local thistype this = array[Damage.target.id]

            if UnitHasItemOfType(Damage.source.unit, code) and Damage.isEnemy and not Damage.target.isStructure then
                call AddUnitBonusTimed(Damage.target.unit, BONUS_ARMOR, -GetArmorReduction(), GetDuration())

                if GetRandomReal(0, 1) <= GetChance() then
                    if this == 0 then
                        set this = thistype.allocate(0)
                        set unit = Damage.target.unit
                        set timer = NewTimerEx(this)
                        set key = Damage.target.id
                        set reduction = 0
                        set effect = AddSpecialEffectTarget("Armor Penetration Orange.mdl", Damage.target.unit, "overhead")
                        set array[key] = this
                    endif

                    if Damage.target.armor > 0 then
                        if reduction > 0 then
                            call AddUnitBonus(Damage.target.unit, BONUS_ARMOR, reduction)
                        endif

                        set reduction = Damage.target.armor * GetShatteringBlowFactor()

                        call AddUnitBonus(Damage.target.unit, BONUS_ARMOR, -reduction)
                    endif

                    call TimerStart(timer, GetShatteringBlowDuration(), false, function thistype.onExpire)
                endif

                if Damage.target.armor <= 0 then
                    call Group.create()
                        .inRange(Damage.target.x, Damage.target.y, GetAoE())
                        .remove(Damage.target.unit)
                        .isAlive()
                        .enemyOf(Damage.source.player)
                        .isNot().ofType(UNIT_TYPE_STRUCTURE)
                        .damage(Damage.source.unit, Damage.amount * GetCleaveFactor(), ATTACK_TYPE_HERO, DAMAGE_TYPE_ENHANCED, 0, thistype.forGroup)
                        .destroy()
                endif
            endif
        endmethod

        private static method onDeath takes nothing returns nothing
            local thistype this = array[GetUnitUserData(GetTriggerUnit())]

            if this != 0 then
                call destroy()
            endif
        endmethod

        private static method onInit takes nothing returns nothing
            call RegisterItem(allocate(code), LifeCrystal.code, LifeCrystal.code, EnhancedHammer.code, RitualDagger.code, 0)
            call RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_DEATH, function thistype.onDeath)
            call RegisterAttackDamageEvent(function thistype.onDamage)
        endmethod
    endstruct
endscope