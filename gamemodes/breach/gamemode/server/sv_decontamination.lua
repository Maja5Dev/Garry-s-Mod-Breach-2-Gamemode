
-- these spawn in the light containment zone
local lcz_support_spawns = {
	doctor = true,
	janitor = true,
	engineer = true,
	cont_spec = true,
	researcher = true,
	class_d = true,
}

hook.Add("BR2_PreparingStart", "BR2_ResetDecontaminationStatus", function()
    round_system.lcz_decontaminated = false

    timer.Remove("LCZDecontamination")
    timer.Remove("LCZDecontaminationWarning1")
    timer.Remove("LCZDecontaminationWarning2")
end)

hook.Add("BR2_RoundStart", "BR2_DecontaminationTimers", function()
	timer.Create("LCZDecontamination", BR_GetRoundTime() * (GetConVar("br2_time_decontamination"):GetInt() / 100), 1, function()
        round_system.lcz_decontaminated = true
        round_system.AddEventLog("Light Containment Zone decontamination activated.")
		BroadcastLua('BR_EnableDecontamination()')

        for k,v in pairs(player.GetAll()) do
            if istable(v.br_support_spawns) then
                -- iterate backwards because we are removing the elements
                for i=#v.br_support_spawns, 1, -1 do
                    if lcz_support_spawns[v.br_support_spawns[i][1]] then
                        table.remove(v.br_support_spawns, i)
                    end
                end
                v:UpdateSupportSpawns()
            end
        end
	end)

	-- 90 seconds before decontamination
	timer.Create("LCZDecontaminationWarning1", (BR_GetRoundTime() * (GetConVar("br2_time_decontamination"):GetInt() / 100)) - 90, 1, function()
		round_system.AddEventLog("WARNING: LCZ Decontamination will commence in 90 seconds. Please evacuate the area immediately.", nil, true, "lcz")
	end)

	-- 20 seconds before decontamination
	timer.Create("LCZDecontaminationWarning2", (BR_GetRoundTime() * (GetConVar("br2_time_decontamination"):GetInt() / 100)) - 20, 1, function()
		BroadcastLua('BR_EnableDecontaminationWarning()')
	end)
end)

/*
hook.Add("BR2_PlayerUseKeypadCheck", "BR2_BlockDecontUse", function(ply, ent, lvl, klvl, card)
    if round_system.lcz_decontaminated == true and ent.br_info != nil and ent.br_info.dis_after_decon == true then
        ply:BR2_ShowNotification("The decontamination process is active, I cannot use this keypad right now.")
        return false
    end
end)
*/
