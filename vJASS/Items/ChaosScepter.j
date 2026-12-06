scope ChaosScepter
    /* ----------------------------------------------------------------------------------------- */
    /*                                       Configuration                                       */
    /* ----------------------------------------------------------------------------------------- */
    private constant function GetEntropyIncrease takes nothing returns real
        return 0.05
    endfunction

    private constant function GetMaxEntropy takes nothing returns real
        return 1.
    endfunction

    private constant function GetEntropyDuration takes nothing returns real
        return 5.
    endfunction

    private constant function GetReductionFactor takes nothing returns real
        return 1.
    endfunction

    private constant function GetDuration takes nothing returns real
        return 6.
    endfunction

    private function GetDamage takes unit source, integer level returns real
        return (50 * level) + (0.6 * GetUnitBonus(source, BONUS_SPELL_POWER))
    endfunction

    /* ----------------------------------------------------------------------------------------- */
    /*                                            Item                                           */
    /* ----------------------------------------------------------------------------------------- */
    struct ChaosScepter extends Item
        static constant integer code = 'I02C'
        static constant integer ability = 'A00G'
        private static HashTable entropy
        private static HashTable debuff

        // Attributes
        real health = 400
        real intelligence = 15
        real spellPower = 80
        real magicPenetration = 0.2

        private method onTooltip takes unit u, item i, integer id returns string
            return "|cffffcc00Gives:|r\n+ |cffffcc00400|r Health\n+ |cffffcc0015|r Intelligence\n+ |cffffcc0080|r Spell Power\n+ |cffffcc0020%|r Magic Penetration\n\n|cff00ff00Passive|r: |cffffcc00Entropy|r: Dealing |cff00ffffMagic|r damage to an enemy unit causes subsquent |cff00ffffMagic|r damage dealt to that unit to be increased by |cffffcc00" + N2S(GetEntropyIncrease() * 100, 0) + "%|r, stacking up to |cffffcc00" + N2S(GetMaxEntropy() * 100, 0) + "%|r. Stacks lasts for |cffffcc00" + N2S(GetEntropyDuration(), 0) + "|r seconds.\n\n|cffffcc00Active|r: |cffffcc00Chaos Burst|r: Creates a chaos explosion at the targeted location dealing |cff00ffff" + N2S(GetDamage(u, GetWidgetLevel(u)), 0) + " Magic|r damage and reducing the |cffffcc00Magic Resistance|r of all enemy units within |cffffcc00600 AoE|r by |cffffcc00" + N2S(GetReductionFactor() * 100, 0) + "%|r for |cffffcc00" + N2S(GetDuration(), 0) + "|r seconds.\n\n|cffffcc00120|r seconds cooldown."
        endmethod

        private static method forGroup takes thistype this, unit u returns nothing
            call DestroyEffectTimed(AddSpecialEffectTarget("Armor Penetration Blue.mdl", u, "overhead"), GetDuration())

            if GetUnitBonus(u, BONUS_MAGIC_RESISTANCE) > 0 then
                call AddUnitBonusTimed(u, BONUS_MAGIC_RESISTANCE, -GetUnitBonus(u, BONUS_MAGIC_RESISTANCE) * GetReductionFactor(), GetDuration())
            endif
        endmethod

        private static method onCast takes nothing returns nothing
            call DestroyEffect(AddSpecialEffectEx("ChaosBurst.mdl", Spell.x, Spell.y, 0, 2))
            call Group.create()
                .inRange(Spell.x, Spell.y, Spell.aoe)
                .isAlive()
                .enemyOf(Spell.source.player)
                .isNot().ofType(UNIT_TYPE_STRUCTURE)
                .damage(Spell.source.unit, GetDamage(Spell.source.unit, Spell.source.level), ATTACK_TYPE_NORMAL, DAMAGE_TYPE_MAGIC, 0, thistype.forGroup)
                .destroy()
        endmethod

        private static method onDamage takes nothing returns nothing
            if UnitHasItemOfType(Damage.source.unit, code) then
                if Damage.amount > 0 and Damage.isEnemy and not Damage.target.isStructure then
                    if debuff[Damage.target.id].timer[Damage.source.id] == null then
                        set debuff[Damage.target.id].timer[Damage.source.id] = CreateTimer()
                    endif

                    if TimerGetRemaining(debuff[Damage.target.id].timer[Damage.source.id]) == 0 then
                        set entropy[Damage.target.id].real[Damage.source.id] = 0
                    endif

                    if entropy[Damage.target.id].real[Damage.source.id] < GetMaxEntropy() then
                        set entropy[Damage.target.id].real[Damage.source.id] = entropy[Damage.target.id].real[Damage.source.id] + GetEntropyIncrease()
                    endif

                    set Damage.amount = Damage.amount * (1 + entropy[Damage.target.id].real[Damage.source.id])

                    call TimerStart(debuff[Damage.target.id].timer[Damage.source.id], GetEntropyDuration(), false, null)
                endif
            else
                if debuff[Damage.target.id].timer[Damage.source.id] != null then
                    call DestroyTimer(debuff[Damage.target.id].timer[Damage.source.id])
                    call debuff[Damage.target.id].flush()
                    call entropy[Damage.target.id].flush()
                endif
            endif
        endmethod

        private static method onInit takes nothing returns nothing
            set debuff = HashTable.create()
            set entropy = HashTable.create()

            call RegisterItem(allocate(code), MageStaff.code, AncientStone.code, 0, 0, 0)
            call RegisterSpellEffectEvent(ability, function thistype.onCast)
            call RegisterSpellDamagingEvent(function thistype.onDamage)
        endmethod
    endstruct
endscope