-- Simulator-only: the queue must keep filling in combat with a target.
local function pump( n )
    local f = Hekili.Engine
    local onUpdate = f:GetScript( "OnUpdate" )
    if not onUpdate then return end
    for _ = 1, n or 400 do onUpdate( f, 0.5 ) end
end

test( "in-combat queue fills", function()
    assertNotNil( A_Admin, "A_Admin available" )

    if type( Screenshot ) ~= "function" then Screenshot = function() end end

    A_Admin.SetTarget( "Test Dummy", 80, 1, true )
    A_Admin.SetInCombat( true )

    Hekili:ReviewPacks()
    Hekili:ForceUpdate( "TEST_COMBAT", true )
    pump( 500 )

    local disp = Hekili.DisplayPool and Hekili.DisplayPool.Primary
    local first = disp and disp.Recommendations[ 1 ] and disp.Recommendations[ 1 ].actionName

    A_Admin.SetInCombat( false )

    assertNotNil( first, "in-combat queue has a first recommendation" )
end )
