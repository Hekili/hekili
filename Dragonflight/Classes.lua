-- Classes.lua (for Dragonflight)
-- Overrides legacy class/spec registration methods as needed.

local addon, ns = ...
local Hekili = _G[ addon ]

if not Hekili.IsDragonflight() then return end

local C_ClassTalents, C_Traits = _G.C_ClassTalents, _G.C_Traits
local IsPlayerSpell = _G.IsPlayerSpell

local ResetDisabledGearAndSpells, WipeCovenantCache = ns.ResetDisabledGearAndSpells, ns.WipeCovenantCache
local getActiveHeroTreeName = ns.getActiveHeroTreeName

local state, class = Hekili.State, Hekili.Class

-- Revise state.talent to use trait metatables instead of legacy talent API.
table.wipe( state.talent )
setmetatable( state.talent, ns.metatables.mt_generic_traits )
state.talent.no_trait = { rank = 0, max = 1 }

-- Replace ns.updateTalents() as retail talents use the Traits and ClassTalents API.
do
    function ns.updateTalents()
        for _, data in pairs( state.talent ) do
            data.rank = 0
        end

        WipeCovenantCache()
        ResetDisabledGearAndSpells()

        if GetSpecialization() == 5 then return end

        local configID = C_ClassTalents.GetActiveConfigID() or -1
        local config = configID >= 0 and C_Traits.GetConfigInfo( configID )

        -- Midnight: talent trees are rebuilt each expansion, so the node IDs
        -- stored in class.talents are stale. Resolve by spell ID instead:
        -- one pass over the active config collects every committed entry's
        -- spell ID, rank and max rank, then registrations match against it.
        local rankBySpell, maxBySpell = {}, {}

        if type( config ) == "table" and type( config.treeIDs ) == "table" then
            for _, treeID in ipairs( config.treeIDs ) do
                local nodes = C_Traits.GetTreeNodes( treeID )

                for _, nodeID in ipairs( nodes or {} ) do
                    local node = C_Traits.GetNodeInfo( configID, nodeID )
                    local entries = node and node.entryIDsWithCommittedRanks

                    if type( entries ) == "table" and #entries > 0 then
                        for _, entryID in ipairs( entries ) do
                            local entry = C_Traits.GetEntryInfo( configID, entryID )
                            local defn = entry and entry.definitionID and C_Traits.GetDefinitionInfo( entry.definitionID )
                            local spellID = defn and defn.spellID

                            if spellID then
                                local rank = node.activeEntry and node.activeEntry.entryID == entryID and node.activeEntry.rank or 1

                                rankBySpell[ spellID ] = math.max( rankBySpell[ spellID ] or 0, rank )
                                maxBySpell[ spellID ] = math.max( maxBySpell[ spellID ] or 0, node.maxRanks or 1 )
                            end
                        end
                    end
                end
            end
        end

        for token, data in pairs( class.talents ) do
            local spellID = data[ 2 ]
            local talent = rawget( state.talent, token ) or {}
            local rank = spellID and rankBySpell[ spellID ] or 0

            -- Spell-known fallback covers entries the config does not expose
            -- (granted, overridden, passive or hero-tree talents).
            if rank == 0 and spellID and IsPlayerSpell and IsPlayerSpell( spellID ) then rank = 1 end

            talent.rank = rank
            talent.max = ( spellID and maxBySpell[ spellID ] ) or data[ 3 ] or 1

            state.talent[ token ] = talent
        end

        for k, _ in pairs( state.pvptalent ) do
            state.pvptalent[ k ]._enabled = false
        end

        local GetPvpTalentInfoByID = C_SpecializationInfo and C_SpecializationInfo.GetPvpTalentInfoByID

        for k, v in pairs( class.pvptalents ) do
            local enabled = false

            if type( GetPvpTalentInfoByID ) == "function" then
                local _, name, _, pvpEnabled, _, _, _, _, _, known = GetPvpTalentInfoByID( v, 1 )
                enabled = pvpEnabled or known or false
                if not name and IsPlayerSpell then enabled = IsPlayerSpell( v ) end
            elseif IsPlayerSpell then
                enabled = IsPlayerSpell( v )
            end

            if rawget( state.pvptalent, k ) then
                state.pvptalent[ k ]._enabled = enabled
            else
                state.pvptalent[ k ] = {
                    _enabled = enabled
                }
            end
        end

        state.hero_tree.current = getActiveHeroTreeName()

        ns.callHook( "TALENTS_UPDATED" )
    end
end