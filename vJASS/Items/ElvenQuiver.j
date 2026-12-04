scope ElvenQuiver
    /* ----------------------------------------------------------------------------------------- */
    /*                                       Configuration                                       */
    /* ----------------------------------------------------------------------------------------- */
    private constant function GetChance takes nothing returns real
        return 0.25
    endfunction

    private function GetDamage takes unit source, integer level returns real
        if IsUnitType(source, UNIT_TYPE_RANGED_ATTACKER) then
            return 0.025 * level * BlzGetUnitWeaponRealField(source, UNIT_WEAPON_RF_ATTACK_RANGE, 0)
        else
            return 0.05 * level * BlzGetUnitWeaponRealField(source, UNIT_WEAPON_RF_ATTACK_RANGE, 0)
        endif
    endfunction

    /* ----------------------------------------------------------------------------------------- */
    /*                                            Item                                           */
    /* ----------------------------------------------------------------------------------------- */
    struct ElvenQuiver extends Item
        static constant integer code = 'I02A'
        private static boolean array trigger

        // Attributes
        real agility = 20
        real manaRegen = 6
        real attackRange = 150
        real movementSpeed = 25

        private method onTooltip takes unit u, item i, integer id returns string
            return "|cffffcc00Gives|r:\n+ |cffffcc0020|r Agility\n+ |cffffcc00150|r Attack Range\n+ |cffffcc0025|r Movement Speed\n+ |cffffcc006|r Mana Regeneration\n\n|cff00ff00Passive|r: |cffffcc00Quick Draw|r: Attacks have a |cffffcc00" + N2S(GetChance() * 100, 0) + "%|r chance of resetting.\n\n|cff00ff00Passive|r: |cffffcc00Ranger's Lethality|r: Attacks deal |cff00ffff" + N2S(GetDamage(u, GetWidgetLevel(u)), 0) + " Magic|r damage."
        endmethod

        private static method onAttack takes nothing returns nothing
            local unit source = GetAttacker()
            local integer id = GetUnitUserData(source)

            if UnitHasItemOfType(source, code) then
                if GetRandomReal(0, 1) <= GetChance() then
                    if not trigger[id] then
                        set trigger[id] = true
                        
                        call AddUnitBonus(source, BONUS_ATTACK_SPEED, 10)
                    endif
                else
                    if trigger[id] then
                        set trigger[id] = false
                        
                        call AddUnitBonus(source, BONUS_ATTACK_SPEED, -10)
                    endif
                endif
            endif

            set source = null
        endmethod

        private static method onDamage takes nothing returns nothing
            if UnitHasItemOfType(Damage.source.unit, code) and Damage.isEnemy then
                call UnitDamageTarget(Damage.source.unit, Damage.target.unit, GetDamage(Damage.source.unit, Damage.source.level), true, false, ATTACK_TYPE_NORMAL, DAMAGE_TYPE_MAGIC, null)
            endif
        endmethod

        private static method onInit takes nothing returns nothing
            call RegisterItem(allocate(code), ElementalShard.code, CurvedBow.code, RuneStone.code, 0, 0)
            call RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_ATTACKED, function thistype.onAttack)
            call RegisterAttackDamageEvent(function thistype.onDamage)
        endmethod
    endstruct
endscope