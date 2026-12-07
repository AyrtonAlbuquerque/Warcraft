library Avatar requires Spell, NewBonus, Utilities, Modules
    /* ------------------------ Avatar v1.5 by Chopinski ------------------------ */
    // Credits:
    //     Blizzard - Icon
    /* ----------------------------------- END ---------------------------------- */
    
    /* -------------------------------------------------------------------------- */
    /*                                Configuration                               */
    /* -------------------------------------------------------------------------- */
    globals
        // The raw code of the Avatar ability
        public  constant integer ABILITY = 'Mrd5'
        // The raw code of the Avatar buff
        public  constant integer BUFF    = 'BHav'
    endglobals

    // The Health Bonus
    private function GetBonusHealth takes integer level returns integer
        return 1000 * level
    endfunction

    // The Damage Bonus
    private function GetBonusDamage takes unit source, integer level returns integer
        return 50 * level + R2I(BlzGetUnitMaxHP(source) * 0.01 * level)
    endfunction

    // The Armor Bonus
    private function GetBonusArmor takes integer level returns integer
        return 10 * level
    endfunction

    // The cooldown reduced with every auto attack
    private function GetCooldownReduction takes unit source, integer level returns real
        return 1.
    endfunction

    // The required level cutoff for cooldown reduction
    private function GetRequiredLevelThreshold takes unit source, integer level returns integer
        return 10
    endfunction

    /* -------------------------------------------------------------------------- */
    /*                                   System                                   */
    /* -------------------------------------------------------------------------- */
    private struct Avatar extends Spell
        private static thistype array array

        private integer key
        private List abilities

        method destroy takes nothing returns nothing
            set array[key] = 0

            call abilities.destroy()
            call deallocate()
        endmethod

        private method onTooltip takes unit source, integer level, ability spell returns string
            return "When activated, |cffffcc00Muradin|r gains |cffff0000" + N2S(GetBonusDamage(source, level), 0) + " Damage|r, |cff00ff00" + N2S(GetBonusHealth(level), 0) + " Health|r, |cff808080" + N2S(GetBonusArmor(level), 0) + " Armor|r and becomes immune to |cff00ffffMagic|r. While in |cffffcc00Avatar|r form, |cffffcc00Double Thunder|r has |cffffcc00100%|r of occuring and every attack reduces the cooldown of |cffffcc00Muradin|r active abilities by |cffffcc00" + N2S(GetCooldownReduction(source, level), 0) + "|r second."
        endmethod   

        private method onCast takes nothing returns nothing
            call LinkBonusToBuff(Spell.source.unit, BONUS_DAMAGE, GetBonusDamage(Spell.source.unit, Spell.level), BUFF)
            call LinkBonusToBuff(Spell.source.unit, BONUS_HEALTH, GetBonusHealth(Spell.level), BUFF)
            call LinkBonusToBuff(Spell.source.unit, BONUS_ARMOR, GetBonusArmor(Spell.level), BUFF)
        endmethod

        private static method onDamage takes nothing returns nothing
            local integer level = GetUnitAbilityLevel(Damage.source.unit, ABILITY)
            local thistype this = array[Damage.source.id]
            local List node
            local List next

            if GetUnitAbilityLevel(Damage.source.unit, BUFF) > 0 and Damage.isEnemy and this != 0 then
                if abilities.size > 0 then
                    set node = abilities.next

                    loop
                        exitwhen node == abilities
                            set next = node.next

                            if GetUnitAbilityLevel(Damage.source.unit, node.data) > 0 then
                                if BlzGetUnitAbilityCooldownRemaining(Damage.source.unit, node.data) <= GetCooldownReduction(Damage.source.unit, level) then
                                    call BlzEndUnitAbilityCooldown(Damage.source.unit, node.data)
                                    call abilities.remove(node.data)
                                else
                                    call BlzSetUnitAbilityCooldownRemaining(Damage.source.unit, node.data, BlzGetUnitAbilityCooldownRemaining(Damage.source.unit, node.data) - GetCooldownReduction(Damage.source.unit, level))
                                endif
                            else
                                call abilities.remove(node.data)
                            endif
                        set node = next
                    endloop 
                endif
            endif
        endmethod

        private static method onSpell takes nothing returns nothing
            local boolean ultimate = BlzGetAbilityIntegerField(Spell.ability, ABILITY_IF_REQUIRED_LEVEL) >= GetRequiredLevelThreshold(Spell.source.unit, Spell.level)
            local integer order = GetUnitCurrentOrder(Spell.source.unit)
            local boolean isItem = order >= 852008 and order <= 852013
            local thistype this = array[Spell.source.id]

            if GetUnitAbilityLevel(Spell.source.unit, ABILITY) > 0 and Spell.cooldown > 0 and not ultimate and not isItem and order > 0 then
                if this == 0 then
                    set this = thistype.allocate()
                    set key = Spell.source.id
                    set array[key] = this
                    set abilities = List.create()
                endif

                call abilities.insert(Spell.id)
            endif
        endmethod

        private static method onDeindex takes nothing returns nothing
            local thistype this = array[GetUnitUserData(GetIndexUnit())]

            if this != 0 then
                call destroy()
            endif
        endmethod

        private static method onInit takes nothing returns nothing
            call RegisterSpell(thistype.allocate(), ABILITY)
            call RegisterAnySpellEvent(function thistype.onSpell)
            call RegisterAttackDamageEvent(function thistype.onDamage)
            call RegisterUnitDeindexEvent(function thistype.onDeindex)
        endmethod
    endstruct
endlibrary