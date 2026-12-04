scope VoidSickle
    /* ----------------------------------------------------------------------------------------- */
    /*                                       Configuration                                       */
    /* ----------------------------------------------------------------------------------------- */
    private constant function GetBonusDamage takes nothing returns integer
        return 1
    endfunction

    private constant function GetBonusSpellPower takes nothing returns integer
        return 2
    endfunction

    private constant function GetMaxCharges takes nothing returns integer
        return 100
    endfunction

    private constant function GetPermanentLevel takes nothing returns integer
        return 6
    endfunction

    private constant function GetDuration takes nothing returns real
        return 10.
    endfunction

    /* ----------------------------------------------------------------------------------------- */
    /*                                            Item                                           */
    /* ----------------------------------------------------------------------------------------- */
    struct VoidSickle extends Item
        static constant integer code = 'I029'
        private static thistype array array

        // Attributes
        real damage = 25
        real agility = 15
        real strength = 15
        real spellPower = 50
        real intelligence = 15

        private unit unit
        private timer timer
        private integer key
        private integer charges

        private method destroy takes nothing returns nothing
            call ReleaseTimer(timer)
            call SetUnitItemTypeCharges(unit, code, 0)
            call AddUnitBonus(unit, BONUS_DAMAGE, -charges * GetBonusDamage())
            call AddUnitBonus(unit, BONUS_SPELL_POWER, -charges * GetBonusSpellPower())

            set unit = null
            set timer = null
            set array[key] = 0

            call deallocate()
        endmethod

        private static method onExpire takes nothing returns nothing
            local thistype this = GetTimerData(GetExpiredTimer())

            call destroy()
        endmethod

        private method onPickup takes unit u, item i returns nothing
            set this = array[GetUnitUserData(u)]

            if this != 0 then
                call SetItemCharges(i, charges)
            endif
        endmethod

        private method onDrop takes unit u, item i returns nothing
            set this = array[GetUnitUserData(u)]

            if this != 0 then
                call SetItemCharges(i, 0)
            endif
        endmethod

        private static method onDeath takes nothing returns nothing
            local unit source = GetKillingUnit()
            local unit target = GetTriggerUnit()
            local integer id = GetUnitUserData(source)
            local thistype this = array[id]

            if UnitHasItemOfType(source, code) then
                if this == 0 then
                    set this = thistype.allocate(0)
                    set key = id
                    set unit = source
                    set charges = 0
                    set timer = NewTimerEx(this)
                    set array[id] = this
                endif

                if IsUnitType(target, UNIT_TYPE_HERO) or GetWidgetLevel(target) >= GetPermanentLevel() then
                    call AddUnitBonus(unit, BONUS_DAMAGE, GetBonusDamage())
                    call AddUnitBonus(unit, BONUS_SPELL_POWER, GetBonusSpellPower())
                else
                    if charges < GetMaxCharges() then
                        set charges = charges + 1

                        call AddUnitBonus(source, BONUS_DAMAGE, GetBonusDamage())
                        call AddUnitBonus(source, BONUS_SPELL_POWER, GetBonusSpellPower())
                    endif
                endif
                
                call SetUnitItemTypeCharges(source, code, charges)
                call TimerStart(timer, GetDuration(), false, function thistype.onExpire)
            endif

            set source = null
            set target = null
        endmethod

        private static method onInit takes nothing returns nothing
            call RegisterItem(allocate(code), HunterScythe.code, MageStaff.code, WarriorBlade.code, 0, 0)
            call RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_DEATH, function thistype.onDeath)
        endmethod
    endstruct
endscope