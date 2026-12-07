scope AttackRange
    globals
        integer BONUS_ATTACK_RANGE
    endglobals
    
    private struct AttackRange extends Bonus
        private static real array range
        private static real array acquisition

        method get takes unit u returns real
            return range[GetUnitUserData(u)]
        endmethod

        method Set takes unit u, real value returns real
            local integer id = GetUnitUserData(u)

            if acquisition[id] == 0 then
                set acquisition[id] = BlzGetUnitRealField(u, UNIT_RF_ACQUISITION_RANGE)
            endif

            if BlzSetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_RANGE, 1, value) then
                set range[id] = value
            endif

            if value >= acquisition[id] then
                call BlzSetUnitRealField(u, UNIT_RF_ACQUISITION_RANGE, value)
            else
                call BlzSetUnitRealField(u, UNIT_RF_ACQUISITION_RANGE, acquisition[id])
            endif
        
            return range[id]
        endmethod

        method add takes unit u, real value returns real
            local integer id = GetUnitUserData(u)

            if acquisition[id] == 0 then
                set acquisition[id] = BlzGetUnitRealField(u, UNIT_RF_ACQUISITION_RANGE)
            endif

            if BlzSetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_RANGE, 1, BlzGetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_RANGE, 1) + value) then
                set range[id] = range[id] + value

                if BlzGetUnitRealField(u, UNIT_RF_ACQUISITION_RANGE) + value >= acquisition[id] then
                    call BlzSetUnitRealField(u, UNIT_RF_ACQUISITION_RANGE, BlzGetUnitRealField(u, UNIT_RF_ACQUISITION_RANGE) + value)
                else
                    call BlzSetUnitRealField(u, UNIT_RF_ACQUISITION_RANGE, acquisition[id])
                endif

                return value
            else
                return 0.
            endif
        endmethod

        method reset takes integer id returns nothing
            set range[id] = 0
            set acquisition[id] = 0
        endmethod
    
        private static method onInit takes nothing returns nothing
            set BONUS_ATTACK_RANGE = RegisterBonus(thistype.allocate())
        endmethod
    endstruct
endscope