
util.AddNetworkString("br_mtf_teams_update")
util.AddNetworkString("br_mtf_teams_join")
util.AddNetworkString("br_mtf_teams_leave")
util.AddNetworkString("br_mtf_team_ready")

net.Receive("br_mtf_teams_leave", function(len, ply)
	for k,v in pairs(BR2_MTF_TEAMS) do
		for k2,v2 in pairs(v) do
			if v2 == ply then
				table.RemoveByValue(v, ply)

				net.Start("br_mtf_teams_update")
					net.WriteTable(BR2_MTF_TEAMS)
				net.Send(ply)

				return
			end
		end
	end
end)

function br2_mtf_teams_check()
    for teamIndex, teamTable in pairs(BR2_MTF_TEAMS) do
        for i = #teamTable, 1, -1 do
            local pl = teamTable[i]
            if not IsValid(pl) or pl.br_downed == true or !pl:IsSpectator() then
                table.remove(teamTable, i)

				devprint("Removed invalid player from MTF team " .. teamIndex, pl)
            end
        end
    end
end


MTF_NEEDED_TO_SPAWN = 3

function MTF_GetEvacInfo()
	local evac_code = nil

	for k,v in pairs(MAPCONFIG.KEYPADS) do
		if v.evac_shelter then
			evac_code = v.code
			break
		end
	end

	return evac_code
end

function br2_mtf_teams_add(ply, num)
	if (num != 1 and num != 2) or !istable(ply.br_support_spawns) then return end

	if !istable(MAPCONFIG.SPAWNS_MTF) or table.Count(MAPCONFIG.SPAWNS_MTF) == 0 then
		ply:PrintMessage(HUD_PRINTTALK, "This map does not have any MTF spawns.")
		return
	end

	if SafeFloatConVar("br2_time_mtf_spawn") > (CurTime() - br2_round_state_start) then
		ply:PrintMessage(HUD_PRINTTALK, "MTF Support Spawns will be available in " .. math.Round(SafeFloatConVar("br2_time_mtf_spawn") - (CurTime() - br2_round_state_start)) .. " seconds")
		return
	end

	local has_mtf_spawn = false
	for k,v in pairs(ply.br_support_spawns) do
		if v[1] == "mtf" and v[2] > 0 then
			has_mtf_spawn = true
			break
		end
	end

	if not has_mtf_spawn then
		ply:PrintMessage(HUD_PRINTTALK, "You do not have any MTF support spawns left.")
		return
	end

	if (num == 1 or num == 2) and table.Count(BR2_MTF_TEAMS[num]) < MTF_NEEDED_TO_SPAWN and ply:IsSpectator() and ply.br_downed != true then
		local evac_code = MTF_GetEvacInfo()

		-- check for invalid players in teams
		br2_mtf_teams_check()

		-- remove from other teams
		for k,v in pairs(BR2_MTF_TEAMS) do
			for k2,pl in pairs(v) do
				if pl == ply then
					table.RemoveByValue(v, ply)
					break
				end
			end
		end

		-- add to the requested team
		if not table.HasValue(BR2_MTF_TEAMS[num], ply) then
			table.ForceInsert(BR2_MTF_TEAMS[num], ply)
		end

		-- if team is full, spawn them all, otherwise just update the team info
		if table.Count(BR2_MTF_TEAMS[num]) == MTF_NEEDED_TO_SPAWN then
			devprint("MTF Team " .. num .. " is ready to deploy")

			hook.Run("BR_OnMTFSpawn", BR2_MTF_TEAMS[num])
			
			local all_mtfs = table.Copy(BR2_MTF_TEAMS[num])
			local existingMTFs = {}

			-- get spawn positions
			local all_possible_mtf_spawns = {}
			for mtf_spawn_group_k, mtf_spawn_group in pairs(MAPCONFIG.SPAWNS_MTF) do
				if mtf_spawn_group.available() then
					table.ForceInsert(all_possible_mtf_spawns, mtf_spawn_group)
				end
			end

			-- get existing mtfs, spawned before this
			for k2,v2 in pairs(player.GetAll()) do
				if v2:Alive() and !v2:IsSpectator() and (v2.br_role == ROLE_MTF_OPERATIVE or v2.br_team == TEAM_MTF) then
					table.ForceInsert(existingMTFs, v2)
				end
			end

			if table.Count(all_possible_mtf_spawns) == 0 then
				table.ForceInsert(all_possible_mtf_spawns, table.Random(MAPCONFIG.SPAWNS_MTF))
			end

			local mtf_spawn_tab = table.Random(all_possible_mtf_spawns)
			local mtf_spawns = table.Copy(mtf_spawn_tab.spawns)

			mtf_spawn_tab.func()

			-- Spawn them
			for plk, pl_mtf in pairs(all_mtfs) do
				-- decrease their spawn count
				for k,v in pairs(pl_mtf.br_support_spawns) do
					if v[1] == "mtf" and v[2] > 0 then
						v[2] = v[2] - 1
					end
				end

				pl_mtf.br_team = TEAM_MTF
				pl_mtf:SendLua("BR_ClearMenus()")

				pl_mtf.charid = BR_GetUniqueCharID()
				pl_mtf:SetNWInt("BR_CharID", pl_mtf.charid)

				assign_system.Assign_MTF_NTF(pl_mtf)
				pl_mtf.br_team = TEAM_MTF

				local spawn = BR_TakeRandomSpawn(mtf_spawns, mtf_spawn_tab.spawns)
				pl_mtf:SetPos(spawn)

				table.ForceInsert(pl_mtf.br_special_items, {class="flashlight_tactical"})

				if IsValid(pl_mtf.Body) then
					pl_mtf.Body.Info.Victim = nil
				end

				-- Assign a new notepad and send the info from start of the round
				notepad_system.AssignNewNotepad(pl_mtf, false)

				for k_info, info in pairs(BR2_MTF_STARTING_INFORMATION) do
					notepad_system.AddPlayerInfo(pl_mtf, info.br_showname, info.br_role, info.br_team, info.br_ci_agent, info.health, info.isscp, nil, nil)
				end

				local login, password = BR2_GenerateTerminalAuth(pl_mtf)
				notepad_system.AddAutomatedInfo(pl_mtf, "Personal terminal account:\n - login: " .. login .. "\n - password: " .. password .. "\n")
			end

			-- Send info so they know eachother
			for k_mtf1,mtf1 in pairs(all_mtfs) do
				for k_mtf2,mtf2 in pairs(all_mtfs) do
					if mtf1 != mtf2 then
						notepad_system.AddPlayerInfo(mtf1, mtf2.br_showname, mtf2.br_role, mtf2.br_team, false, HEALTH_ALIVE, false, mtf2.charid, mtf2)
					end
				end

				for k2,v2 in pairs(existingMTFs) do
					notepad_system.AddPlayerInfo(mtf1, v2.br_showname, v2.br_role, v2.br_team, false, HEALTH_ALIVE, false, v2.charid, v2)
				end

				if evac_code != nil then
					notepad_system.AddAutomatedInfo(mtf1, "Evacuation code: " .. evac_code)
				end

				for i=1, 3 do
					timer.Simple(0.4, function()
						if IsValid(mtf1) then
							notepad_system.UpdateNotepad(mtf1)
						end
					end)
				end

				timer.Simple(0.5, function()
					if !IsValid(mtf1) then return end

					net.Start("br_update_own_info")
						net.WriteString(mtf1.br_showname)
						net.WriteString(mtf1.br_role)
						net.WriteInt(mtf1.br_team or TEAM_MTF, 8)
						net.WriteBool(false)
						net.WriteBool(false)
					net.Send(mtf1)

					BroadcastPlayerInfo(mtf1)
				end)
			end
			
			if round_system.AlreadyAnnouncedMTF == false then
				BroadcastLua('surface.PlaySound("breach2/mtf/Announc.ogg")')
				round_system.AlreadyAnnouncedMTF = true
			end

			net.Start("br_mtf_team_ready")
				--net.WriteTable({scps_alive = 0})
				-- TEAM NAME
				-- TEAM MEMBER NAMES
				-- NUMBER OF SCPS ALIVE
			net.Send(all_mtfs)
			
			BR2_MTF_TEAMS[num] = {}
		else
			net.Start("br_mtf_teams_update")
				net.WriteTable(BR2_MTF_TEAMS)
			net.Send(ply)
		end

		ply:PrintMessage(HUD_PRINTCONSOLE, "You have joined MTF Team " .. num)
		return true
	end
	
	ply:PrintMessage(HUD_PRINTTALK, "You could not join this team.")
	
	print("br2_mtf_teams_add failed for " .. ply:Nick() .. ", num: " .. tostring(num))
	print("Conditions: ", (num == 1 or num == 2), table.Count(BR2_MTF_TEAMS[num]) < MTF_NEEDED_TO_SPAWN, ply:IsSpectator(), ply.br_downed != true)
end

function br2_mtf_teams_remove(ply)
	br2_mtf_teams_check()

	for k,v in pairs(BR2_MTF_TEAMS) do
		for k2, pl in pairs(v) do
			if pl == ply then
				table.RemoveByValue(v, ply)
				break
			end
		end
	end
end

function br2_mtf_teams_reset()
	BR2_MTF_TEAMS = {
		{},
		{},
		{},
		{}
	}
end

br2_mtf_teams_reset()

net.Receive("br_mtf_teams_join", function(len, ply)
	local num = net.ReadInt(8)
	br2_mtf_teams_add(ply, num)
end)

net.Receive("br_mtf_teams_update", function(len, ply)
	--if ply.next_mtf_team_update < CurTime() then
		net.Start("br_mtf_teams_update")
			net.WriteTable(BR2_MTF_TEAMS)
		net.Send(ply)
	--	ply.next_mtf_team_update = CurTime() + 1
	--end
end)
