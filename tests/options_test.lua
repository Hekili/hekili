-- Simulator-only test: the options system must be fully constructed and
-- writable. Not part of the shipped addon.
test( "options table is built", function()
    assertNotNil( Hekili )
    assertEquals( "function", type( Hekili.GetDefaults ) )
    assertNotNil( Hekili.Options )
    assertNotNil( Hekili.Options.args )
end )

test( "profile defaults exist", function()
    assertNotNil( Hekili.DB )
    assertNotNil( Hekili.DB.profile )
    assertNotNil( Hekili.DB.profile.displays )
    assertNotNil( Hekili.DB.profile.toggles )
end )

test( "options can be changed", function()
    local before = Hekili.DB.profile.displays.Primary.numIcons
    Hekili.DB.profile.displays.Primary.numIcons = 5
    assertEquals( 5, Hekili.DB.profile.displays.Primary.numIcons )
    Hekili.DB.profile.displays.Primary.numIcons = before
end )

test( "errors command opens a copyable window", function()
    local handler = SlashCmdList[ "ACECONSOLE_HEKILI" ]
    assertNotNil( handler )

    handler( "errors" )

    local window = HekiliErrorWindow
    assertNotNil( window, "error window created" )
    assertTrue( window:IsShown(), "error window shown" )

    local text = window.box:GetText()
    assertTrue( type( text ) == "string" and #text > 0, "error window has text" )

    handler( "errors clear" )
end )

test( "why command shows the evaluation reasons", function()
    local handler = SlashCmdList[ "ACECONSOLE_HEKILI" ]
    assertNotNil( handler )

    handler( "why" )

    local window = HekiliErrorWindow
    assertNotNil( window, "why window created" )
    assertTrue( window:IsShown(), "why window shown" )

    local text = window.box:GetText() or ""
    assertTrue( #text > 0 and text:find( "Why: Primary" ) ~= nil, "why window has the debug log" )
end )

test( "slash command can enable and disable", function()
    local handler = SlashCmdList[ "ACECONSOLE_HEKILI" ]
    assertNotNil( handler )
    local before = Hekili.DB.profile.enabled
    handler( before and "disable" or "enable" )
    assertNotEquals( before, Hekili.DB.profile.enabled )
    handler( before and "enable" or "disable" )
    assertEquals( before, Hekili.DB.profile.enabled )
end )

-- Every dynamic option function (name/desc/get defaults) must run without
-- error for the whole options tree, mirroring what AceConfigDialog does when
-- the menu is opened.
test( "every options member builds", function()
    local failures = {}
    local visited = {}

    local function buildInfo( path )
        local info = { [ 0 ] = "Hekili" }
        for i, part in ipairs( path ) do info[ i ] = part end
        return info
    end

    local function walk( node, path, handler )
        if type( node ) ~= "table" or visited[ node ] then return end
        visited[ node ] = true

        handler = node.handler or handler

        if type( node.args ) == "table" then
            for key, member in pairs( node.args ) do
                if type( member ) == "table" then
                    local childPath = {}
                    for i, part in ipairs( path ) do childPath[ i ] = part end
                    childPath[ #childPath + 1 ] = key

                    local info = buildInfo( childPath )
                    info.type = member.type
                    info.handler = member.handler or handler
                    info.appName = "Hekili"
                    info.uiName = "AceConfigDialog-3.0"
                    info.uiType = "dialog"

                    for _, field in ipairs( { "name", "desc" } ) do
                        if type( member[ field ] ) == "function" then
                            local ok, err = pcall( member[ field ], info )
                            if not ok then
                                failures[ #failures + 1 ] = table.concat( childPath, "." ) .. "." .. field .. ": " .. tostring( err )
                            end
                        end
                    end

                    walk( member, childPath, info.handler )
                end
            end
        end
    end

    walk( Hekili.Options, {} )

    if #failures > 0 then
        error( table.concat( failures, "\n" ) )
    end
end )
