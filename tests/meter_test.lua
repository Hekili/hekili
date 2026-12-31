-- Simulator-only test: Blizzard damage meter integration (Midnight's only
-- sanctioned damage source, since the combat log is closed to addons).
test( "damage meter dps is read", function()
    if not Enum.DamageMeterSessionType then Enum.DamageMeterSessionType = { Current = 1 } end
    if not Enum.DamageMeterType then Enum.DamageMeterType = { DamageDone = 1 } end

    local saved = C_DamageMeter
    C_DamageMeter = {
        IsDamageMeterAvailable = function() return true end,
        GetSessionDurationSeconds = function() return 10 end,
        GetCombatSessionFromType = function()
            return {
                combatSources = {
                    { unitToken = "Player-1", totalAmount = 1000 },
                    { unitToken = "Player-2", totalAmount = 2000 },
                },
            }
        end,
    }

    local ok, dps = pcall( Hekili.GetDamageMeterDps )
    C_DamageMeter = saved

    assertTrue( ok )
    assertEquals( 300, dps )
end )

test( "damage meter unavailable degrades to nil", function()
    local saved = C_DamageMeter
    C_DamageMeter = { IsDamageMeterAvailable = function() return false, "nope" end }

    local ok, dps = pcall( Hekili.GetDamageMeterDps )
    C_DamageMeter = saved

    assertTrue( ok )
    assertNil( dps )
end )
