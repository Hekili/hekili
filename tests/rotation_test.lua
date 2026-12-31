-- Simulator-only test: a successful cast must enter the state history and
-- the recommendation queue must advance afterwards.
local function pump( n )
    local f = Hekili.Engine
    local onUpdate = f:GetScript( "OnUpdate" )
    if not onUpdate then return end
    for _ = 1, n or 400 do onUpdate( f, 0.5 ) end
end

test( "cast enters history and queue advances", function()
    pump( 400 )

    local disp = Hekili.DisplayPool and Hekili.DisplayPool.Primary
    assertNotNil( disp, "Primary display exists" )

    -- Find a recommendation backed by an ability with a real cooldown, so it
    -- cannot legitimately repeat right after the cast.
    local target, targetKey
    for _, rec in ipairs( disp.Recommendations or {} ) do
        local ability = rec.actionName and Hekili.Class.abilities[ rec.actionName ]
        local cd = ability and ( tonumber( ability.cooldown ) or 0 ) or 0
        if ability and cd >= 10 then
            target, targetKey = ability, ability.key
            break
        end
    end
    assertNotNil( target, "queue contains an ability with a cooldown" )

    Hekili.FeignEvent( "UNIT_SPELLCAST_SUCCEEDED", "player", "test-guid", target.id )

    assertEquals( targetKey, Hekili.State.prev.history[ 1 ] )

    Hekili:ForceUpdate( "TEST_CAST" )
    pump( 400 )

    local stillFirst = disp.Recommendations[ 1 ] and disp.Recommendations[ 1 ].actionName == targetKey
    assertFalse( stillFirst, "cast spell is no longer the top recommendation" )
end )

test( "secret cast id advances via the displayed suggestion", function()
    pump( 400 )

    local disp = Hekili.DisplayPool and Hekili.DisplayPool.Primary
    local rec = disp and disp.Recommendations[ 1 ]
    assertNotNil( rec and rec.actionName, "queue has a first recommendation" )

    local ability = Hekili.Class.abilities[ rec.actionName ]
    assertNotNil( ability, "recommendation resolves to an ability" )

    -- Secret spell ID: nil is exactly what the sanitizer yields for secrets.
    Hekili.FeignEvent( "UNIT_SPELLCAST_SENT", "player", nil, nil, nil )
    Hekili.FeignEvent( "UNIT_SPELLCAST_SUCCEEDED", "player", nil, nil )

    assertEquals( ability.key, Hekili.State.prev.history[ 1 ] )
end )
