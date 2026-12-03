scope RuneStone
    /* ----------------------------------------------------------------------------------------- */
    /*                                       Configuration                                       */
    /* ----------------------------------------------------------------------------------------- */
    private constant function GetCooldown takes nothing returns real
        return 15.
    endfunction
    
    private constant function GetDamageReduction takes nothing returns real
        return 0.1
    endfunction

    /* ----------------------------------------------------------------------------------------- */
    /*                                            Item                                           */
    /* ----------------------------------------------------------------------------------------- */
    struct RuneStone extends Item
        static constant integer code = 'I026'
        private static timer array cooldown
        private static thistype array array
        
        // Attributes
        real tenacity = 0.1
        real movementSpeed = 20

        private unit unit
        private integer key
        private effect effect

        private method destroy takes nothing returns nothing
            call DestroyEffect(effect)

            set unit = null
            set effect = null
            set array[key] = 0

            call deallocate()
        endmethod

        private static method onPeriod takes nothing returns nothing
            local thistype this = GetTimerData(GetExpiredTimer())

            if UnitHasItemOfType(unit, code) then
                if IsUnitCrowdControlled(unit) then
                    call DestroyEffect(effect)
                    call UnitDispelAllCrowdControl(unit)
                    call TimerStart(cooldown[key], GetCooldown(), false, function thistype.onPeriod)
                    call UnitStartItemTypeCooldown(unit, code, TimerGetRemaining(cooldown[key]))
                    call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Human\\DispelMagic\\DispelMagicTarget.mdl", unit, "origin"))
                else
                    set effect = AddSpecialEffectTarget("RuneShield.mdl", unit, "origin")
                endif
            else
                call destroy()
            endif
        endmethod

        private method onPickup takes unit u, item i returns nothing
            local integer id = GetUnitUserData(u)

            set this = array[id]

            if this == 0 then
                set this = thistype.allocate(0)
                set unit = u
                set key = id
                set array[id] = this
            endif

            if cooldown[id] == null then
                set cooldown[id] = NewTimerEx(this)
            endif

            if UnitCountItemOfType(u, code) == 1 then
                if IsUnitCrowdControlled(u) then
                    call UnitDispelAllCrowdControl(u)
                    call TimerStart(cooldown[id], GetCooldown(), false, function thistype.onPeriod)
                    call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Human\\DispelMagic\\DispelMagicTarget.mdl", u, "origin"))
                else
                    set effect = AddSpecialEffectTarget("RuneShield.mdl", u, "origin")
                endif
            endif

            call UnitStartItemTypeCooldown(unit, code, TimerGetRemaining(cooldown[id]))
        endmethod

        private method onDrop takes unit u, item i returns nothing
            set this = array[GetUnitUserData(u)]

            if this != 0 and not UnitHasItemOfType(u, code) then
                call destroy()
            endif
        endmethod

        private static method onCrowdControl takes nothing returns nothing
            local unit target = GetCrowdControlTarget()
            local integer id = GetUnitUserData(target)
            local thistype this = array[id]

            if UnitHasItemOfType(target, code) and TimerGetRemaining(cooldown[id]) <= 0 then
                call SetCrowdControlDuration(0)
                call UnitDispelAllCrowdControl(target)
                call TimerStart(cooldown[id], GetCooldown(), false, function thistype.onPeriod)
                call UnitStartItemTypeCooldown(target, code, GetCooldown())
                call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Human\\DispelMagic\\DispelMagicTarget.mdl", target, "origin"))

                if this != 0 then
                    call DestroyEffect(effect)
                endif
            endif

            set target = null
        endmethod

        private static method onDamage takes nothing returns nothing
            if UnitHasItemOfType(Damage.target.unit, code) and Damage.amount > 0 and Damage.damagetype != DAMAGE_TYPE_UNIVERSAL then
                set Damage.amount = Damage.amount * (1 - GetDamageReduction())
            endif
        endmethod

        private static method onInit takes nothing returns nothing
            call RegisterItem(allocate(code), 0, 0, 0, 0, 0)
            call RegisterAnyDamageEvent(function thistype.onDamage)
            call RegisterAnyCrowdControlEvent(function thistype.onCrowdControl)
        endmethod
    endstruct
endscope