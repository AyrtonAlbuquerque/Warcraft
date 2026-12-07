OnInit("Avatar", function (requires)
    requires "Class"
    requires "Spell"
    requires "Bonus"
    requires "Modules"
    requires "Utilities"

    -- -------------------------------- Avatar v1.5 by Chopinski ------------------------------- --

    -- ----------------------------------------------------------------------------------------- --
    --                                       Configuration                                       --
    -- ----------------------------------------------------------------------------------------- --
    -- The raw code of the Avatar ability
    Avatar_ABILITY = S2A('Mrd5')
    -- The raw code of the Avatar buff
    Avatar_BUFF    = S2A('BHav')

    -- The Health Bonus
    local function GetBonusHealth(level)
        return 1000 * level
    end

    -- The Damage Bonus
    local function GetBonusDamage(source, level)
        return 50 * level + R2I(BlzGetUnitMaxHP(source) * 0.01 * level)
    end

    -- The Armor Bonus
    local function GetBonusArmor(level)
        return 10*level
    end

    -- The cooldown reduced with every auto attack
    local function GetCooldownReduction(source, level)
        return 1.
    end

    -- The required level cutoff for cooldown reduction
    local function GetRequiredLevelThreshold(source, level)
        return 10
    end

    -- ----------------------------------------------------------------------------------------- --
    --                                           System                                          --
    -- ----------------------------------------------------------------------------------------- --
    do
        Avatar = Class(Spell)

        local array = {}

        function Avatar:destroy()
            array[self.unit] = nil
            
            self.abilities:destroy()
            self.abilities = nil
        end

        function Avatar:onTooltip(source, level, ability)
            return "When activated, |cffffcc00Muradin|r gains |cffff0000" .. N2S(GetBonusDamage(source, level), 0) .. " Damage|r, |cff00ff00" .. N2S(GetBonusHealth(level), 0) .. " Health|r, |cff808080" .. N2S(GetBonusArmor(level), 0) .. " Armor|r and becomes immune to |cff00ffffMagic|r. While in |cffffcc00Avatar|r form, |cffffcc00Double Thunder|r has |cffffcc00100%|r of occuring and every attack reduces the cooldown of |cffffcc00Muradin|r active abilities by |cffffcc00" .. N2S(GetCooldownReduction(source, level), 0) .. "|r second."
        end

        function Avatar:onCast()
            LinkBonusToBuff(Spell.source.unit, BONUS_DAMAGE, GetBonusDamage(Spell.source.unit, Spell.level), Avatar_BUFF)
            LinkBonusToBuff(Spell.source.unit, BONUS_HEALTH, GetBonusHealth(Spell.level), Avatar_BUFF)
            LinkBonusToBuff(Spell.source.unit, BONUS_ARMOR, GetBonusArmor(Spell.level), Avatar_BUFF)
        end

        function Avatar.onDamage()
            local level = GetUnitAbilityLevel(Damage.source.unit, Avatar_ABILITY)
            local self = array[Damage.source.unit]

            if GetUnitAbilityLevel(Damage.source.unit, Avatar_BUFF) > 0 and Damage.isEnemy and self then
                for i = self.abilities.size, 1, -1 do
                    local ability = self.abilities:at(i)

                    if GetUnitAbilityLevel(Damage.source.unit, ability) > 0 then
                        if BlzGetUnitAbilityCooldownRemaining(Damage.source.unit, ability) <= GetCooldownReduction(Damage.source.unit, level) then
                            BlzEndUnitAbilityCooldown(Damage.source.unit, ability)
                            self.abilities:remove(ability)
                        else
                            BlzSetUnitAbilityCooldownRemaining(Damage.source.unit, ability, BlzGetUnitAbilityCooldownRemaining(Damage.source.unit, ability) - GetCooldownReduction(Damage.source.unit, level))
                        end
                    else
                        self.abilities:remove(ability)
                    end
                end
            end
        end

        function Avatar.onSpell()
            local ultimate = BlzGetAbilityIntegerField(Spell.ability, ABILITY_IF_REQUIRED_LEVEL) >= GetRequiredLevelThreshold(Spell.source.unit, Spell.level)
            local order = GetUnitCurrentOrder(Spell.source.unit)
            local isItem = order >= 852008 and order <= 852013
            local self = array[Spell.source.unit]

            if GetUnitAbilityLevel(Spell.source.unit, Avatar_ABILITY) > 0 and Spell.cooldown > 0 and not ultimate and not isItem and order > 0 then
                if not self then
                    self = {
                        unit = Spell.source.unit,
                        abilities = List.create(),
                        destroy = Avatar.destroy
                    }

                    array[Spell.source.unit] = self
                end

                self.abilities:insert(Spell.id)
            end
        end

        function Avatar.onDeindex()
            local self = array[GetIndexUnit()]

            if self then
                self:destroy()
            end
        end

        function Avatar.onInit()
            RegisterSpell(Avatar.allocate(), Avatar_ABILITY)
            RegisterAnySpellEvent(Avatar.onSpell)
            RegisterAttackDamageEvent(Avatar.onDamage)
            RegisterUnitDeindexEvent(Avatar.onDeindex)
        end
    end
end)