-- DemonHunterDevourer.lua
-- December 2026
-- Patch 12.0 (Midnight)
--
-- Initial Midnight module for the new Devourer specialization (1480).
-- Ability IDs come from SimulationCraft's midnight branch (sc_demon_hunter.cpp)
-- and the client spell dump; the action list is the SimC devourer APL
-- converted by the project's pack pipeline.
--
-- This is a scaffold: cooldown/aura/action modeling outside the APL is
-- intentionally minimal, so live aura and cooldown reads drive most
-- conditions. Proc/resource handlers should be extended in-game.

if UnitClassBase( "player" ) ~= "DEMON_HUNTER" then return end

local addon, ns = ...
local Hekili = _G[ addon ]
local class, state = Hekili.Class, Hekili.State
local spec = Hekili:NewSpecialization( 1480 )

---- Local function declarations for increased performance
-- Strings
local strformat = string.format
-- Tables
local insert, remove, sort, wipe = table.insert, table.remove, table.sort, table.wipe
-- Math
local abs, ceil, floor, max, min, sqrt = math.abs, math.ceil, math.floor, math.max, math.min, math.sqrt

-- Common WoW APIs
local GetPlayerAuraBySpellID = C_UnitAuras.GetPlayerAuraBySpellID
local FindUnitBuffByID, FindUnitDebuffByID = ns.FindUnitBuffByID, ns.FindUnitDebuffByID
local IsSpellKnownOrOverridesKnown = C_SpellBook.IsSpellInSpellBook

-- Specialization-specific local functions (if any)
local RC = LibStub("LibRangeCheck-3.0")

spec:RegisterResource( Enum.PowerType.Fury )

-- Talents
-- Midnight talent trees are rebuilt per expansion, so node IDs stored here
-- would be stale. Tokens used by the APL/handlers resolve by spell name at
-- runtime (see State.lua's talent metatable) instead of hard-coded node IDs.
spec:RegisterTalents( {
    devourers_bite = { 0, 1240201, 1 }, -- [Midnight SimC sync]
    eradicate = { 0, 1225826, 1 }, -- [Midnight SimC sync]
    scythes_embrace = { 0, 1246558, 1 }, -- [Midnight SimC sync]
    the_hunt = { 0, 345335, 1 }, -- [Midnight SimC sync]
    voidrush = { 0, 1272422, 1 }, -- [Midnight SimC sync]
} )

-- Auras
spec:RegisterAuras( {
    soul_fragments = {
        id = 1245577,
        duration = 0,
        max_stack = 10
    },
    collapsing_star = {
        id = 1221150,
        duration = 20,
        max_stack = 1
    },
    collapsing_star_stacking = {
        duration = 20,
        max_stack = 30
    },
    soulburst = {
        id = 1297432,
        duration = 20,
        max_stack = 1
    },
    void_metamorphosis_stack = {
        duration = 30,
        max_stack = 5
    },
    voidfall_spending = {
        duration = 10,
        max_stack = 1
    },
    moment_of_craving = {
        id = 1238488,
        duration = 10,
        max_stack = 1
    },
    hungering_slash = {
        id = 1239123,
        duration = 20,
        max_stack = 1
    },
    voidstep = {
        id = 1223157,
        duration = 10,
        max_stack = 1
    },
    metamorphosis = {
        id = 162264,
        duration = 30,
        max_stack = 1
    },
    eradicate = {
        id = 1225826,
        duration = 20,
        max_stack = 1
    },
    soul_immolation = {
        id = 1241937,
        duration = 20,
        max_stack = 1
    },
    impending_apocalypse = {
        id = 1227338,
        duration = 20,
        max_stack = 1
    },
} )

-- Abilities
spec:RegisterAbilities( {
    consume = {
        id = 473662,
        cast = 1.5,
        cooldown = 0,
        gcd = "spell",

        spendType = "fury",

        handler = function () end
    },

    devour = {
        id = 1217610,
        cast = 0,
        cooldown = 0,
        gcd = "spell",

        handler = function () end
    },

    voidblade = {
        id = 1241285,
        known = 1245414,
        cast = 0,
        cooldown = 0,
        gcd = "spell",

        handler = function () end
    },

    reap = {
        id = 1226019,
        cast = 0,
        cooldown = 0,
        gcd = "spell",

        handler = function () end
    },

    cull = {
        id = 1245453,
        cast = 0,
        cooldown = 0,
        gcd = "spell",

        handler = function () end
    },

    soul_immolation = {
        id = 1241937,
        cast = 0,
        cooldown = 0,
        gcd = "spell",

        handler = function () end
    },

    void_ray = {
        id = 473728,
        cast = 2,
        channeled = true,
        cooldown = 0,
        gcd = "spell",

        handler = function () end
    },

    metamorphosis = {
        id = 1217605,
        cast = 0,
        cooldown = 0,
        gcd = "off",

        handler = function () end
    },

    collapsing_star = {
        id = 1221150,
        cast = 0,
        cooldown = 0,
        gcd = "spell",

        handler = function () end
    },

    eradicate = {
        id = 1225826,
        cast = 0,
        cooldown = 0,
        gcd = "spell",

        handler = function () end
    },

    the_hunt = {
        id = 345335,
        known = 1246167,
        cast = 0,
        cooldown = 90,
        gcd = "spell",

        handler = function () end
    },

    hungering_slash = {
        id = 1239123,
        cast = 0,
        cooldown = 0,
        gcd = "spell",

        handler = function () end
    },

    vengeful_retreat = {
        id = 198793,
        cast = 0,
        cooldown = 25,
        gcd = "off",

        handler = function () end
    },

    pierce_the_veil = {
        id = 1245483,
        cast = 0,
        cooldown = 60,
        gcd = "off",

        handler = function () end
    },

    predators_wake = {
        id = 1259431,
        cast = 0,
        cooldown = 0,
        gcd = "spell",

        handler = function () end
    },
} )

spec:RegisterPack( "Devourer", 20261218, [[Hekili:fVX2UTno2VLGbyB6mOkrooPPfPZdB3xMbl6lEMxLmTeTnrKefiPCIbgOV99qkjADHuIk2n7dTWw8OZ97moWp4VcwjoMJdwLJIEgTt9HJjuuS8KyKah8Jf3U4b)f(p65Viyfphhf8d)LpElajJULKaVYV8lLR)7CUGHrPFTC9EHiN)1BUzhrSVyJxen9gojTibji0SigARq(9OB2Kq3CtkjoJSBV4gC2osg(MOeeNhMsJlsW8Bq5j3eJtPzH7lYeyg8Ld0cgM5jXqWQxqSms2oEWQ)inNYe44Y1(3vUgfjPv56ecxW9k)Z)lGA4KhaU7VZ4f5nW2a3hIqjjHvFlu(sFaEP)Ap8oBPjj0xaAaaxWq8Y1VGzWZl4Y3NaVRqcwBcwUEtHObUmQqIKISoqhhlbg0VOnio(RL)z56pvUocOfkNdelKlqmZpv(FrplzOQJXmumjcSu1Fhuu7Wmf0GQCF9tjP54Sy5tr5uqypMZBEHuSaLsz57PCcV(zCArsijnLwz0A90nfmqcR((bkjMlW5A9Rv1lRiRV2T6vwmNx5D3G0t1mLuEaXiOnjyxeV2W(Ulx99zm5cinUBLrf8ApN5jtNG970Sd4ki)GaCmFgl8892J4HBk2U1JaX1jj4iXhaEM2cgHfGU2)1pEjjaOGva(gqDkcC)zhhJZpbYLf5NbxdNXHW6eIyuoVlyxEICgsWEPQzmEVbGljIpd(nIrg19U(8liATXS3nJG37SWblCj2YcqdyMZKaJjNtGABXxgb5YI8ZGRhlUYkyxEICgsG5ymdaCjr8zWVgJYgE(feT2y2LZi4DPvoaABpYdLDmmoN7fdTAiXHboXgCdyjxidElQireEaLuyYenkWorqFhLl7W9MiZOY1ea3HG3pdB79wv6KKGvQzEKJVPAppcXy44qzhEWZ(HAIpPRhmIakyvv0EDB8Ef5bRWzsAfh8VdwvXbaEGrZWBHbcyy5iEIGvshu62TH7IILOuadj2fVn8SxgnKHogk2t4HqZTX0xkx)VarVC9vG2cLGZeE6Ur9QjE56)5FQuahWH4mCkbdTd)nO17Y1F0mlcIGKqsw5UUSseLMaKnZRbgpgofrYam(u5AqcGC1VQyQRK9td6d9yo2uiAgwsULDjNDzQffoDArU6G(Y6VdY6Kc69gSL9gw0MeKd(eibLbgf0ZkX4bJIHKCSc((osXSiebZIWG9hhEadENaL(SKsgaThgLG(ObjCsRt1kcKV(x6(6guY3PeibjfRM5PQ0D7HH8GzOfHqa2oyOALhJ)9NucTTJUk((36ixDL2TiMk86prUndHE9aEQpuZYgzUEOuXC(JZCvXGoXCBlyhbP5Bvtsg2rRgkhgnmMbHHH5aA)vOD3tsKPDv0ins8TWzPzX4sdOAw6SzRxALMq5ERBX9ao)Lo6h4Kv(3Akyaz3q5kdcpmIcfusLrTs12D3oDYm)7TeCAsJ8Wqbym6VuXLlvw7RnNYZCKfK03A(5MQjMXMSmYKUupPu0AqViA6k8nEPNASOpd)koQqa6yv2iZ156VMYQQ9HzOuCWkj)WvwgBPyBx9W)rJ(FgdNbz62wb1pnDmTZHOFXcRQZIlAeSMUxMYhEHT6lfjj6(dmCUKkv0RvJt26zQBrclb99wHzhJ1GMZA4ClWqleorJkbOU9RrvAnaP(ulkQw6xCrkitu4FCScHqlRNs6nO)LRRpyWsdBN3UkDgKj8GSXrOv6g3XwrFdraywIeAe8XXSWMKOHnGouS6hjQQ5xT31NMSPGknoklJSNKitX)tZLPfnS6Y0gMz5YaMLiA6gO7(HUmoPYBPuB091ZLe6RMMLR13cZ7QQYn499WXsi4KSTWMSTymM4D5WGHtNabW6rZ6zDubNdoCrZHs6y)0Quax3HvmoNTQw(VocCTNrwb8Vpa1wgHFaQhB87(fyhAyZzekO3oAo9cGIqCch(SV29GSv7fSiy48ztP7nDEBfClvgj5qsvkXwcR8HwKPyukAho8YjApyjKbXIqzaHOqnRmzEfRt7zOxGhTv4UQ5QbjAvj4gMSTE01MBkgAmH0Bm8(nl(0360RTHEBuvX8qIWu0RvFXChoYxDtck(uJioUzG(Su3UHDJJ6n2L)TMB4FWUsmathAzipYG(WNWW1pwWqh7FRBh7MgaOUoT9jmoJEMFyqW6K2RXyLhpdwXLU3718UoXrVg4EZ8G5vNm(WbJogMDTP5jDmnRWTZnbXyB9CWuKMCihF0elr4MZ8yevY5PL)LTOJfDez2tJnDAPEHYBL)13e2EWuFZ5nmSFU7Vez4mnuXK()9cxnmuHRYWNn4BmCkex2eS5bQnelyDVaUYZFXappyMSRSosvnavtLqtbBwiDByedDOAGRAxH6L2uxur2)ejIiQ8Z(SzFKtHg9xZ5pPm(ns616mmZiGrVntNxRrZQkpRTZ4pVsnkLZfARuUOsphrBIfU6s5a5PDAIP9Jat09MxMDNvBD3p5QJ93D77TjQYPDqI7LMvnoktZjz(8Ys2S5ntBmEYUkMrSzBOxQ7jrNTvPp16R5EfJMAiXwNATxEzd552AeP)EHQ937zDTVa)CAn)igUXWHK8Q5psX4W3AbFJdOgRQRAZ3wlJ6KYkf(wgANSavD5iFZ2nDVe6BYRoekNe9CyrUgn9wTNV392m3VGic5OVrbRU1727n0TNwAp37o)ox6oD06NJNnThcnE93wkODAaoZxZDt)RUvMDgoEZprwBxFjlb0xWmDp52lkDQs8q5Q(CDYeneGvn2CZMD66(HjBzRlhmR)OimLWW61(oy2(ppJe)wJ8EtDX3RJzDYBvvFD2C9TgowDXFt(wv7)RI)5rhbBepeNUHHIAjf62kCOsBxzB6fE4uLwBx5vVRs2ux0wv)tvk15sAg(da4D)sDpdDRV1lQyK(dTMW6IPvNZFKqg0HvlNSZyJQelJo3y7Dly9E97S6elPqh2eXBol4IZap9RKAPYzF4ctPhWQA)wCSAPNeYw3u3sGwOBxHrFRQo5FkgE7CN6f0vmmyPqSDYT9dT5ekOHXeCvRHl))x2SEU27XmAiO4XETVsutO3XR60qf8t0OLh7SPr73Dyb6t0iJMHNV(roy0gOtMkVk93g5(4BhkkKoZKeXFKfSr66Z4sq0)u8a2JehJvhgJ5qpQYt(K)Ip5)4xlxV6ywu56xiI9WNjPFVCDZVYoW0Zqzr7bQwi2lnmR0)Y8(U8xMNk9flceG3VFfFcJ)sdRuJ)NAibGc(Fp]] )
