OnInit(function(requires)
    requires "Class"
    requires "Bonus"

    local AttackRange = Class(Bonus)
    
    local range = {}
    local acquisition = {}

    function AttackRange:get(unit)
        return range[unit] or 0
    end

    function AttackRange:set(unit, value)
        if (acquisition[unit] or 0) == 0 then
            acquisition[unit] = BlzGetUnitRealField(unit, UNIT_RF_ACQUISITION_RANGE)
        end

        if BlzSetUnitWeaponRealField(unit, UNIT_WEAPON_RF_ATTACK_RANGE, 1, value) then
            range[unit] = value
        end

        if value >= acquisition[unit] then
            BlzSetUnitRealField(unit, UNIT_RF_ACQUISITION_RANGE, value)
        else
            BlzSetUnitRealField(unit, UNIT_RF_ACQUISITION_RANGE, acquisition[unit])
        end
    
        return range[unit] or 0
    end

    function AttackRange:add(unit, value)
        if (acquisition[unit] or 0) == 0 then
            acquisition[unit] = BlzGetUnitRealField(unit, UNIT_RF_ACQUISITION_RANGE)
        end

        if BlzSetUnitWeaponRealField(unit, UNIT_WEAPON_RF_ATTACK_RANGE, 1, BlzGetUnitWeaponRealField(unit, UNIT_WEAPON_RF_ATTACK_RANGE, 1) + value) then
            range[unit] = (range[unit] or 0) + value

            if BlzGetUnitRealField(unit, UNIT_RF_ACQUISITION_RANGE) + value >= acquisition[unit] then
                BlzSetUnitRealField(unit, UNIT_RF_ACQUISITION_RANGE, BlzGetUnitRealField(unit, UNIT_RF_ACQUISITION_RANGE) + value)
            else
                BlzSetUnitRealField(unit, UNIT_RF_ACQUISITION_RANGE, acquisition[unit])
            end

            return value
        else
            return 0
        end
    end

    function AttackRange:reset(unit)
        range[unit] = nil
        acquisition[unit] = nil
    end

    BONUS_ATTACK_RANGE = RegisterBonus(AttackRange.allocate())
end)