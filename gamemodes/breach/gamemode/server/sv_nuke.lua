

br2_nuke_exploded = false
br2_nuke_activated_for = nil
br2_nuke_activator = nil

br2_nuke_deactivated_for = nil
br2_nuke_deactivator = nil

function NukeKillPlayers()
    if br2_nuke_exploded then return end

    br2_nuke_exploded = true
    print("nuke exploded!")

    for k,v in pairs(player.GetAll()) do
        if v:Alive() and !v:IsSpectator() and v.br_role != "SCP-682" then
            local zone = v:GetZone()

            if zone == nil or zone.name != "Outside" then
                local dmg = DamageInfo()
                dmg:SetDamage(v:Health() * 4)
                dmg:SetDamageType(DMG_BLAST)

                v:TakeDamageInfo(dmg)

                net.Start("br_was_nuked")
                    net.WriteBool(true)
                net.Send(v)
            else
                net.Start("br_was_nuked")
                    net.WriteBool(false)
                net.Send(v)
            end
        end
    end

    br2_round_state_end = CurTime()
end

function BR_ActivateNuke()
    print("nuke activated")

    local nuke_time = cvars.Number("br2_time_nuke", 90)

    local time_since_end = CurTime() - br2_round_state_end

    if time_since_end >= 0 and time_since_end < 10 then
        -- round timer has ended, quicken the explosion
        nuke_time = nuke_time * 0.3
    end

    br2_round_state_end = CurTime() + nuke_time
    round_system.AddEventLog("Omega warhead detonation sequence initiated (T-"..nuke_time.." seconds).")

    net.Start("br_nuke_activation")
        net.WriteBool(true)
    net.Broadcast()

    timer.Create("BR_NukeExplosion", nuke_time, 1, function()
        NukeKillPlayers()
    end)
end

local function muchPlayersAlive()
    local alive_count = 0

    for k,v in pairs(player.GetAll()) do
        if v:Alive() and !v:IsSpectator() and v.br_role != "SCP-682" then
            alive_count = alive_count + 1
        end
    end

    return alive_count >= 3
end

hook.Add("BR2_RoundStateChange", "PreventRoundEndNuke", function()
    if game_state == GAMESTATE_ROUND
    and br2_nuke_exploded == false
    and muchPlayersAlive()
    and WinCheck() == 0 -- round hasnt ended due to something else
    --and (CurTime() - br2_round_state_start) > ((br2_round_state_end - br2_round_state_start) * 0.5) -- at least 30% of the round time elapsed
    then
        if !timer.Exists("BR_NukeExplosion") then
            BR_ActivateNuke()
        end
        
        return true -- prevent round from ending
    end
end)

function BR_DeactivateNuke()
    timer.Remove("BR_NukeExplosion")

    net.Start("br_nuke_activation")
        net.WriteBool(false)
    net.Broadcast()
end

hook.Add("BR2_PreparingStart", "BR2_RemoveNukeTimer", function()
    timer.Remove("BR_NukeExplosion")
    br2_nuke_exploded = false
    br2_nuke_activated_for = nil
    br2_nuke_activator = nil
    br2_nuke_deactivated_for = nil
    br2_nuke_deactivator = nil
end)

hook.Add("BR2_CalculatePlayerSpeeds", "BR2_NukeSpeedBoost", function(ply)
    if timer.Exists("BR_NukeExplosion") then
        return 1.06, 1.06, 1
    end
end)
