scope EmeraldHeart
    /* ----------------------------------------------------------------------------------------- */
    /*                                       Configuration                                       */
    /* ----------------------------------------------------------------------------------------- */
    private function GetBonusHealthRegenation takes unit source returns real
        return (0.005 + 0.001 * R2I(BlzGetUnitMaxHP(source) / 1000)) * BlzGetUnitMaxHP(source)
    endfunction

    private constant function GetDamageReduction takes nothing returns real
        return 0.15
    endfunction

    /* ----------------------------------------------------------------------------------------- */
    /*                                            Item                                           */
    /* ----------------------------------------------------------------------------------------- */
    struct EmeraldHeart extends Item
        static constant integer code = 'I027'
        static constant integer ability = 'A00E'
        
        // Attributes
        real health = 600 
        real healing = 0.2
        real tenacity = 0.15

        private unit unit
        private real bonus
        private effect effect
        private boolean onCooldown

        private method destroy takes nothing returns nothing
            call DestroyEffect(effect)
            call BlzUnitDisableAbility(unit, ability, true, true)
            call AddUnitBonus(unit, BONUS_HEALTH_REGEN, -bonus)

            set unit = null
            set effect = null

            call deallocate()
        endmethod

        method onTooltip takes unit u, item i, integer id returns string
            return "|cffffcc00Gives|r:\n+ |cffffcc00600|r Health\n+ |cffffcc0020%|r Healing\n+ |cffffcc0015%|r Resolve\n\n|cff00ff00Passive|r: |cffffcc00Reincarnation|r: Revive upon taking lethal damage after |cffffcc005|r seconds. |cffffcc0090|r seconds cooldown.\n\n|cff00ff00Passive|r: |cffffcc00Will of Life|r: While |cffffcc00Reincarnation|r is on cooldown, gain |cffffcc00" + N2S(GetDamageReduction() * 100, 0) + "% Damage Reduction|r and |cff00ff00" + N2S(GetBonusHealthRegenation(u), 0) + " Health Regeneration|r."
        endmethod

        private method onPeriod takes nothing returns boolean
            local real value = GetBonusHealthRegenation(unit)
            local real cooldown = BlzGetUnitAbilityCooldownRemaining(unit, ability)

            if cooldown > 0 then
                call AddUnitBonus(unit, BONUS_HEALTH_REGEN, value - bonus)

                set bonus = value

                if not onCooldown then
                    set onCooldown = true
                    set effect = AddSpecialEffectTarget("GreenHeal.mdl", unit, "origin")

                    call UnitStartItemTypeCooldown(unit, code, cooldown)
                endif
            else
                if bonus > 0 then
                    call AddUnitBonus(unit, BONUS_HEALTH_REGEN, -bonus)

                    set bonus = 0
                    set onCooldown = false
                endif

                if effect != null then
                    call DestroyEffect(effect)
                    set effect = null
                endif
            endif

            return UnitHasItemOfType(unit, code)
        endmethod

        private method onPickup takes unit u, item i returns nothing
            local integer id = GetUnitUserData(u)

            if not HasStartedTimer(id) then
                set this = thistype.allocate(0)
                set unit = u
                set bonus = 0
                set onCooldown = false

                if GetUnitAbilityLevel(u, ability) == 0 then
                    call UnitAddAbility(u, ability)
                    call BlzUnitHideAbility(u, ability, true)
                    call UnitMakeAbilityPermanent(u, true, ability)
                else
                    call BlzUnitDisableAbility(u, ability, false, true)
                endif

                call StartTimer(0.5, true, this, id)
            endif

            call UnitStartItemTypeCooldown(u, code, BlzGetUnitAbilityCooldownRemaining(u, ability))
        endmethod

        private static method onDamage takes nothing returns nothing
            if UnitHasItemOfType(Damage.target.unit, code) and Damage.amount > 0 and Damage.damagetype != DAMAGE_TYPE_UNIVERSAL then
                if BlzGetUnitAbilityCooldownRemaining(Damage.target.unit, ability) > 0 then
                    set Damage.amount = Damage.amount * (1 - GetDamageReduction())
                endif
            endif
        endmethod

        implement Periodic

        private static method onInit takes nothing returns nothing
            call RegisterItem(allocate(code), VitalityStone.code, ElementalShard.code, RuneStone.code, 0, 0)
            call RegisterAnyDamageEvent(function thistype.onDamage)
        endmethod
    endstruct
endscope