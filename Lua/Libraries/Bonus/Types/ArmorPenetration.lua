OnInit("ArmorPenetration", function(requires)
    requires "Class"
    requires "Bonus"
    requires "Damage"

    ARMOR_MULTIPLIER = 0.04

    local ArmorPenetration = Class(Bonus)

    ArmorPenetration.bonus = {}

    function ArmorPenetration:get(unit)
        return ArmorPenetration.bonus[unit] or 0.
    end

    function ArmorPenetration:set(unit, value)
        ArmorPenetration.bonus[unit] = value

        return value
    end

    function ArmorPenetration:add(unit, value)
        self:set(unit, self:get(unit) + value)

        return value
    end

    function ArmorPenetration:reset(unit)
        ArmorPenetration.bonus[unit] = nil
    end

    function ArmorPenetration.onDamage()
        if Damage.isAttack and Damage.premitigation > 0 then
            Damage.amount = Damage.premitigation * (1 - GetArmorReduction(Damage.source.unit, Damage.target.unit))
        end
    end

    function ArmorPenetration.onInit()
        RegisterAttackDamageEvent(ArmorPenetration.onDamage)
    end

    BONUS_ARMOR_PENETRATION = RegisterBonus(ArmorPenetration.allocate())

    local ArmorPenetrationFlat = Class(Bonus)

    ArmorPenetrationFlat.bonus = {}

    function ArmorPenetrationFlat:get(unit)
        return ArmorPenetrationFlat.bonus[unit] or 0.
    end

    function ArmorPenetrationFlat:set(unit, value)
        ArmorPenetrationFlat.bonus[unit] = value

        return value
    end

    function ArmorPenetrationFlat:add(unit, value)
        self:set(unit, self:get(unit) + value)

        return value
    end

    function ArmorPenetrationFlat:reset(unit)
        ArmorPenetrationFlat.bonus[unit] = nil
    end

    BONUS_ARMOR_PENETRATION_FLAT = RegisterBonus(ArmorPenetrationFlat.allocate())

    -- ----------------------------------------------------------------------------------------- --
    --                                          Lua API                                          --
    -- ----------------------------------------------------------------------------------------- --
    function GetUnitArmorPenetration(unit, flat)
        if flat then
            return ArmorPenetrationFlat:get(unit)
        else
            return ArmorPenetration:get(unit)
        end
    end

    function SetUnitArmorPenetration(unit, value, flat)
        if flat then
            ArmorPenetrationFlat:set(unit, value)
        else
            ArmorPenetration:set(unit, value)
        end

        return value
    end

    function UnitAddArmorPenetration(unit, value, flat)
        if flat then
            return ArmorPenetrationFlat:add(unit, value)
        else
            return ArmorPenetration:add(unit, value)
        end
    end

    function GetArmorReduction(source, target)
        local armor = BlzGetUnitArmor(target)
        local reduction

        if armor > 0 then
            armor = armor * (1 - GetUnitArmorPenetration(source, false))
        end

        armor = armor - GetUnitArmorPenetration(source, true)
        reduction = armor * ARMOR_MULTIPLIER

        if reduction >= 0 then
            reduction = reduction / (1 + reduction)
        else
            reduction = reduction / (1 - reduction)
        end

        return reduction
    end

    function GetUnitArmorReduction(unit)
        local reduction = BlzGetUnitArmor(unit) * ARMOR_MULTIPLIER

        if reduction >= 0 then
            reduction = reduction / (1 + reduction)
        else
            reduction = reduction / (1 - reduction)
        end

        return reduction
    end
end)