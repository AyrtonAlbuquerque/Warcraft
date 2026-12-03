scope DespotCrown
    /* ----------------------------------------------------------------------------------------- */
    /*                                       Configuration                                       */
    /* ----------------------------------------------------------------------------------------- */
    private function GetDamage takes unit source returns real
        return 0.2 * GetUnitBonus(source, BONUS_SPELL_POWER)
    endfunction

    private function GetBonus takes unit source, integer bonusType returns real
        if bonusType == BONUS_DAMAGE then
            return 0.3 * GetUnitBonus(source, BONUS_SPELL_POWER)
        else
            return 1 * ((BlzGetUnitBaseDamage(source, 0) + GetUnitBonus(source, BONUS_DAMAGE)))
        endif
    endfunction

    /* ----------------------------------------------------------------------------------------- */
    /*                                            Item                                           */
    /* ----------------------------------------------------------------------------------------- */
    struct DespotCrown extends Item
        static constant integer code = 'I025'
        static constant integer ability = 'A00D'
        private static integer array type

        //Attributes
        real spellPower = 65
        real intelligence = 25
        real attackSpeed = 0.3
        real magicPenetration = 0.15

        private unit unit
        private integer key
        private integer prev
        private integer bonus

        private method destroy takes nothing returns nothing
            call AddUnitBonus(unit, type[key], -bonus)

            set prev = 0
            set bonus = 0
            set unit = null
            set type[key] = 0

            call deallocate()
        endmethod

        private method onTooltip takes unit u, item i, integer id returns string
            return "|cffffcc00Gives|r:\n+ |cffffcc0025|r Intelligence\n+ |cffffcc0065|r Spell Power\n+ |cffffcc0030%|r Attack Speed\n+ |cffffcc0015%|r Magic Penetration\n\n|cff00ff00Passive|r: |cffffcc00Despot Strike|r: Deal |cff00ffff" + N2S(GetDamage(u), 0) + " Magic|r damage on every attack.\n\n|cffffcc00Active|r: |cffffcc00Duality|r: Gain |cffff0000" + N2S(GetBonus(u, BONUS_DAMAGE), 0) + "|r (|cffffcc0030%|r of |cff00ffffSpell Power|r) as |cffff0000Damage|r or |cff00ffff" + N2S(GetBonus(u, BONUS_SPELL_POWER), 0) + "|r (|cffffcc00100%|r of |cffff0000Damage|r) as |cff00ffffSpell Power|r."
        endmethod

        private method onPeriod takes nothing returns boolean
            local integer value = R2I(GetBonus(unit, type[key]))

            if type[key] != prev then
                call AddUnitBonus(unit, prev, -bonus)

                set bonus = 0
                set prev = type[key]
            endif

            call AddUnitBonus(unit, type[key], value - bonus)

            set bonus = value

            return UnitHasItemOfType(unit, code)
        endmethod

        private method onPickup takes unit u, item i returns nothing
            local integer id = GetUnitUserData(u)

            if not HasStartedTimer(id) then
                set this = thistype.allocate(0)
                set unit = u
                set key = id
                set prev = BONUS_DAMAGE
                set type[id] = BONUS_DAMAGE
                set bonus = R2I(GetBonus(u, type[id]))

                call AddUnitBonus(unit, type[id], bonus)
                call StartTimer(0.5, true, this, id)
            endif

            if type[id] == BONUS_DAMAGE then
                call SetUnitItemTypeIconPath(u, code, "ReplaceableTextures\\CommandButtons\\BTNDespotCrownBlue.blp")
            else
                call SetUnitItemTypeIconPath(u, code, "ReplaceableTextures\\CommandButtons\\BTNDespotCrown.blp")
            endif
        endmethod

        private method onDrop takes unit u, item i returns nothing
            call BlzSetItemIconPath(i, "ReplaceableTextures\\CommandButtons\\BTNDespotCrown.blp")
        endmethod

        private static method onDamage takes nothing returns nothing
            if UnitHasItemOfType(Damage.source.unit, code) and Damage.isEnemy and not Damage.source.isStructure then
                if UnitDamageTarget(Damage.source.unit, Damage.target.unit, GetDamage(Damage.source.unit), true, false, ATTACK_TYPE_NORMAL, DAMAGE_TYPE_MAGIC, null) then
                    call DestroyEffect(AddSpecialEffectTarget("Ephemeral Cut Jade.mdl", Damage.target.unit, "chest"))
                endif
            endif
        endmethod
        
        private static method onCast takes nothing returns nothing
            if type[Spell.source.id] == BONUS_DAMAGE then
                set type[Spell.source.id] = BONUS_SPELL_POWER

                call SetUnitItemTypeIconPath(Spell.source.unit, code, "ReplaceableTextures\\CommandButtons\\BTNDespotCrownBlue.blp")
            else
                set type[Spell.source.id] = BONUS_DAMAGE

                call SetUnitItemTypeIconPath(Spell.source.unit, code, "ReplaceableTextures\\CommandButtons\\BTNDespotCrown.blp")
            endif
        endmethod

        implement Periodic

        private static method onInit takes nothing returns nothing
            call RegisterAttackDamageEvent(function thistype.onDamage)
            call RegisterSpellEffectEvent(ability, function thistype.onCast)
            call RegisterItem(allocate(code), GlovesOfSteel.code, MageStaff.code, PrinceCrown.code, 0, 0)
        endmethod
    endstruct
endscope