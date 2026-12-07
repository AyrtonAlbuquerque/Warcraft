library EagleEye requires Spell, Missiles, NewBonus, TimerUtils
    /* ---------------------- Eagle's Eye v1.2 by Chopinski --------------------- */
    // Credits: SkriK
    //     SkriK           - Icon
    //     Vexorian        - TimerUtils
    //     Vinz            - Blind and Death models
    /* ----------------------------------- END ---------------------------------- */

    /* -------------------------------------------------------------------------- */
    /*                                Configuration                               */
    /* -------------------------------------------------------------------------- */
    globals
        // The ability raw code
        private constant integer ABILITY       = 'Rex4'
        // The missile model
        private constant string  MODEL         = "Eagle.mdl"
        // The missile scale
        private constant real    SCALE         = 0.75
        // The model used for the blind effect
        private constant string  BLIND_MODEL   = "Blindness.mdl"
        // The blind model attachment point
        private constant string  ATTACH        = "overhead"
        // The model used when the eagle hits its target
        private constant string  DEATH_MODEL   = "Ephemeral Slash Silver.mdl"
        // The death model scale
        private constant real    DEATH_SCALE   = 1.5
        // The model used for the dash effect
        private constant string  DASH_MODEL    = "Windwalk.mdl"
        // The dash model scale
        private constant real    DASH_SCALE    = 1.
        // The model used for the damage effect
        private constant string  DAMAGE_MODEL  = "Ephemeral Cut Jade.mdl"
        // The damage model attachment point
        private constant string  DAMAGE_ATTACH = "chest"
        // The missile speed
        private constant real    SPEED         = 1500
        // The missile final height
        private constant real    HEIGHT        = 250
        // The eagle search period
        private constant real    PERIOD        = 0.5
    endglobals

    // The amount of damage dealt
    private function GetDamage takes unit source, integer level, boolean isTree returns real
        if isTree then
            return (100. * level) + (0.3 * level * GetUnitBonus(source, BONUS_SPELL_POWER)) + (0.5 * (BlzGetUnitBaseDamage(source, 0) + GetUnitBonus(source, BONUS_DAMAGE)))
        else
            return (100. * level) + (0.5 * level * (BlzGetUnitBaseDamage(source, 0) + GetUnitBonus(source, BONUS_DAMAGE))) + (0.25 * GetUnitBonus(source, BONUS_SPELL_POWER))
        endif
    endfunction

    // How far the eagle will go when targeting the ground 
    private function GetMaxDistance takes unit source, integer level returns real
        return 1000. + 0. * level
    endfunction

    // The amount of vision granted while the missile travels and the aoe used to detect units
    private function GetVisionRange takes unit source, integer level returns real
        return 1000. + 200. * level
    endfunction

    // The AoE for the damage
    private function GetAoE takes unit source, integer level, boolean isTree returns real
        if isTree then
            return 400. + 0. * level
        else
            return BlzGetAbilityRealLevelField(BlzGetUnitAbility(source, ABILITY), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
        endif
    endfunction

    private function GetSearchAoE takes unit source, integer level returns real
        return 600. + 0. * level
    endfunction

    // The duration of the vision debuff
    private function GetBlindDuration takes unit source, integer level returns real
        return 6. + 0.*level
    endfunction

    // The duration that the ealge will stay in place searching
    private function GetDuration takes unit source, integer level returns real
        return BlzGetAbilityRealLevelField(BlzGetUnitAbility(source, ABILITY), ABILITY_RLF_DURATION_HERO, level - 1)
    endfunction

    // The unit detection filter
    private function UnitFilter takes player owner, unit target returns boolean
        return UnitAlive(target) and IsUnitEnemy(target, owner) and not IsUnitType(target, UNIT_TYPE_STRUCTURE)
    endfunction

    // The unit damage filter
    private function DamageFilter takes player owner, unit target returns boolean
        return UnitAlive(target) and IsUnitEnemy(target, owner) and not IsUnitType(target, UNIT_TYPE_STRUCTURE)
    endfunction

    /* -------------------------------------------------------------------------- */
    /*                                   System                                   */
    /* -------------------------------------------------------------------------- */
    private struct Eagle extends Missile
        real aoe
        real time
        real search
        timer timer
        group group
        real timeout
        integer level
        boolean targeted
        Effect attachment

        private static method onExpire takes nothing returns nothing
            local thistype this = GetTimerData(GetExpiredTimer())
            local unit u

            set timeout = timeout - PERIOD

            if timeout > 0 then
                call GroupEnumUnitsInRange(group, x, y, search, null)

                loop
                    set u = FirstOfGroup(group)
                    exitwhen u == null
                        if UnitFilter(owner, u) then
                            call deflect(GetUnitX(u), GetUnitY(u), 50)

                            set target = u
                            set animation = "Walk Fast 2"
                            set attachment = attach(DASH_MODEL, 0, 0, 0, DASH_SCALE)

                            call pause(false)
                            call ReleaseTimer(timer)

                            exitwhen true
                        endif
                    call GroupRemoveUnit(group, u)
                endloop
            else
                call ReleaseTimer(timer)
                call terminate()
            endif

            set u = null
        endmethod

        private method onUnit takes unit u returns boolean
            if DamageFilter(owner, u) then
                if UnitDamageTarget(source, u, damage, false, false, ATTACK_TYPE_NORMAL, DAMAGE_TYPE_MAGIC, null) then
                    if UnitAlive(u) then
                        call AddUnitBonusTimed(u, BONUS_SIGHT_RANGE, -10000, time) 
                        call DestroyEffect(AddSpecialEffectTarget(DAMAGE_MODEL, u, DAMAGE_ATTACH))
                        call DestroyEffectTimed(AddSpecialEffectTarget(BLIND_MODEL, u, ATTACH), time)
                    endif
                endif
            endif

            return false
        endmethod

        private method onFinish takes nothing returns boolean
            local unit u

            if targeted then
                if target == null then
                    set timer = NewTimerEx(this)
                    set group = CreateGroup()
                    set animation = "Stand"

                    call pause(true)
                    call detach(attachment)
                    call TimerStart(timer, PERIOD, true, function thistype.onExpire)
                else
                    call GroupEnumUnitsInRange(group, x, y, aoe, null)

                    loop
                        set u = FirstOfGroup(group)
                        exitwhen u == null
                            if DamageFilter(owner, u) then
                                if UnitDamageTarget(source, u, damage, false, false, ATTACK_TYPE_NORMAL, DAMAGE_TYPE_MAGIC, null) then
                                    if UnitAlive(u) then
                                        call AddUnitBonusTimed(u, BONUS_SIGHT_RANGE, -10000, time)
                                        call DestroyEffect(AddSpecialEffectTarget(DAMAGE_MODEL, u, DAMAGE_ATTACH))
                                        call DestroyEffectTimed(AddSpecialEffectTarget(BLIND_MODEL, u, ATTACH), time)
                                    endif
                                endif
                            endif
                        call GroupRemoveUnit(group, u)
                    endloop

                    call DestroyEffect(AddSpecialEffectEx(DEATH_MODEL, x, y, 50, DEATH_SCALE))

                    set targeted = false
                endif
            endif

            return not targeted
        endmethod

        private method onRemove takes nothing returns nothing
            call DestroyGroup(group)

            set alpha = 0
            set group = null
            set timer = null
            set attachment = 0
        endmethod
    endstruct

    private struct EagleEye extends Spell
        private method onTooltip takes unit source, integer level, ability spell returns string
            return "|cffffcc00Rexxar|r sends an eagle to the targeted |cff00ff00Location|r or |cff00ff00Tree|r. When targeting the ground, in its path the eagle will deal |cff00ffff" + N2S(GetDamage(source, level, false), 0) + " Magic|r damage and |cffffcc00Blind|r enemy units within |cffffcc00" + N2S(GetAoE(source, level, false), 0) + " AoE|r for |cffffcc00" + N2S(GetBlindDuration(source, level), 0) + "|r seconds. When targeting a |cff00ff00Tree|r the eagle will remain in its position for |cffffcc00" + N2S(GetDuration(source, level), 0) + "|r seconds , revealing |cffffcc00" + N2S(GetVisionRange(source, level), 0) + "|r |cffffcc00AoE|r. When any enemy unit comes in range, the eagle will lunge towards it, dealing |cff00ffff" + N2S(GetDamage(source, level, true), 0) + " Magic|r damage and |cffffcc00Blinding|r all enemy units within |cffffcc00" + N2S(GetAoE(source, level, true), 0) + " AoE|r for |cffffcc00" + N2S(GetBlindDuration(source, level), 0) + "|r seconds.\n\n|cffffcc00Eagle's Eye|r can hold up to |cffffcc003|r Charges"
        endmethod

        private method onCast takes nothing returns nothing
            local real angle
            local real offset
            local Eagle eagle

            if Spell.destructable != null then
                set eagle = Eagle.create(Spell.source.x, Spell.source.y, 50, Spell.x, Spell.y, HEIGHT)
                set eagle.targeted = true
                set eagle.aoe = GetAoE(Spell.source.unit, Spell.level, true)
                set eagle.search = GetSearchAoE(Spell.source.unit, Spell.level)
                set eagle.damage = GetDamage(Spell.source.unit, Spell.level, true)
            else
                set offset = GetMaxDistance(Spell.source.unit, Spell.level)
                set angle = AngleBetweenCoordinates(Spell.source.x, Spell.source.y, Spell.x, Spell.y)
                set eagle = Eagle.create(Spell.source.x, Spell.source.y, 50, Spell.source.x + offset * Cos(angle), Spell.source.y + offset * Sin(angle), 50)
                set eagle.targeted = false
                set eagle.flatPath = true
                set eagle.collision = GetAoE(Spell.source.unit, Spell.level, false)
                set eagle.damage = GetDamage(Spell.source.unit, Spell.level, false)
            endif

            set eagle.model = MODEL
            set eagle.scale = SCALE
            set eagle.speed = SPEED
            set eagle.source = Spell.source.unit
            set eagle.owner = Spell.source.player
            set eagle.level = Spell.level
            set eagle.animation = "Walk Fast 2"
            set eagle.vision = GetVisionRange(Spell.source.unit, Spell.level)
            set eagle.time = GetBlindDuration(Spell.source.unit, Spell.level)
            set eagle.timeout = GetDuration(Spell.source.unit, Spell.level)
            set eagle.attachment = eagle.attach(DASH_MODEL, 0, 0, 0, DASH_SCALE)

            call eagle.launch()
        endmethod

        private static method onInit takes nothing returns nothing
            call RegisterSpell(thistype.allocate(), ABILITY)
        endmethod        
    endstruct
endlibrary
