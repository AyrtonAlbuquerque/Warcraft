scope HandOfMidas
    /* ----------------------------------------------------------------------------------------- */
    /*                                       Configuration                                       */
    /* ----------------------------------------------------------------------------------------- */
    private constant function GetChance takes nothing returns real
        return 0.1
    endfunction

    private constant function GetDuration takes nothing returns real
        return 10.
    endfunction
    
    private constant function GetMaxDamage takes nothing returns real
        return 0.2
    endfunction

    private constant function GetGoldFactor takes nothing returns integer
        return 1000
    endfunction

    private constant function GetBountyMultiplier takes nothing returns integer
        return 5
    endfunction
    
    private function GetBonusDamage takes player owner returns real
        return RMinBJ((0.02 * R2I(GetPlayerState(owner, PLAYER_STATE_RESOURCE_GOLD) / GetGoldFactor())), GetMaxDamage())
    endfunction

    /* ----------------------------------------------------------------------------------------- */
    /*                                            Item                                           */
    /* ----------------------------------------------------------------------------------------- */
    struct HandOfMidas extends Item
        static constant integer code = 'I028'
        static constant integer buff = 'B005'
        static constant integer ability = 'A00F'
        private static integer array gained
        
        // Attributes
        real mana = 500 
        real lifeSteal = 0.08
        real attackSpeed = 0.6

        private unit unit
        private integer bounty

        method destroy takes nothing returns nothing
            if UnitAlive(unit) then
                call BlzSetUnitIntegerField(unit, UNIT_IF_GOLD_BOUNTY_AWARDED_BASE, bounty)
            endif

            set unit = null

            call deallocate()
        endmethod

        method onTooltip takes unit u, item i, integer id returns string
            return "|cffffcc00Gives|r:\n+ |cffffcc00500|r Mana\n+ |cffffcc008%|r Life Steal\n+ |cffffcc0060%|r Attack Speed\n\n|cff00ff00Passive|r: |cffffcc00Midas Touch|r: Every attack has |cffffcc00" + N2S(GetChance() * 100, 0) + "%|r chance to apply |cffffcc00Midas Touch|r to enemies for |cffffcc00" + N2S(GetDuration(), 0) + "|r seconds. Units under the effect of |cffffcc00Midas Touch|r takes |cffffcc00" + N2S(GetBonusDamage(GetOwningPlayer(u)) * 100, 0) + "%|r extra |cffff0000Physical|r damage up to a maximum of |cffffcc00" + N2S(GetMaxDamage() * 100, 0) + "%|r.\n\n|cff00ff00Passive|r: |cffffcc00Transmutation|r: Killing an enemy unit under the effect of |cffffcc00Midas Touch|r increases its bounty by |cffffcc00" + N2S(GetBountyMultiplier(), 0) + "x|r.\n\nGold Granted: |cffffcc00" + N2S(gained[id], 0) + "|r"
        endmethod

        private method onPeriod takes nothing returns boolean
            return UnitAlive(unit) and GetUnitAbilityLevel(unit, ability) > 0
        endmethod

        private static method onDamage takes nothing returns nothing
            local thistype this

            if UnitHasItemOfType(Damage.source.unit, code) and Damage.amount > 0 and Damage.isEnemy and not Damage.target.isStructure then
                if GetRandomReal(0, 1) <= GetChance() then
                    call UnitAddAbilityTimed(Damage.target.unit, ability, GetDuration(), 1, true)

                    if not HasStartedTimer(Damage.target.id) then
                        set this = thistype.allocate(0)
                        set unit = Damage.target.unit
                        set bounty = BlzGetUnitIntegerField(Damage.target.unit, UNIT_IF_GOLD_BOUNTY_AWARDED_BASE)

                        call StartTimer(0.3, true, this, Damage.target.id)
                        call BlzSetUnitIntegerField(Damage.target.unit, UNIT_IF_GOLD_BOUNTY_AWARDED_BASE, bounty * GetBountyMultiplier())
                    endif
                endif

                if GetUnitAbilityLevel(Damage.target.unit, buff) > 0 then
                    set Damage.amount = Damage.amount * (1 + GetBonusDamage(Damage.source.player))
                endif
            endif
        endmethod

        private static method onDeath takes nothing returns nothing
            local unit source = GetKillingUnit()
            local unit target = GetTriggerUnit()
            local integer id = GetUnitUserData(source)

            if UnitHasItemOfType(source, code) and GetUnitAbilityLevel(target, ability) > 0 then
                set gained[id] = gained[id] + BlzGetUnitIntegerField(target, UNIT_IF_GOLD_BOUNTY_AWARDED_BASE)

                call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Transmute\\PileofGold.mdl", target, "origin"))
            endif

            set source = null
            set target = null
        endmethod

        implement Periodic

        private static method onInit takes nothing returns nothing
            call RegisterItem(allocate(code), GlovesOfSteel.code, GlovesOfSteel.code, ClawOfAttack.code, 0, 0)
            call RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_DEATH, function thistype.onDeath)
            call RegisterAttackDamagingEvent(function thistype.onDamage)
        endmethod
    endstruct
endscope