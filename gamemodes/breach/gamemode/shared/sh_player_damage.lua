
BR2_BODY_GROUPS = {
	ignore = {
		"forward",
		"ulna",
		"tie",
		"attachment",
	},
	head = {
		"head",
		"neck",
	},
	body = {
		"spine",
		"clavicle",
		"trapezius",
		"pelvis",
	},
	l_arms = {
		"l_upperarm",
		"l_forearm",
		"l_hand",
		"l_shoulder",
		"l_bicep",
		"l_wrist",
		"l_finger",
		"l_elbow",
	},
	r_arms = {
		"r_upperarm",
		"r_forearm",
		"r_hand",
		"r_shoulder",
		"r_bicep",
		"r_wrist",
		"r_finger",
		"r_elbow",
	},
	r_legs = {
		"r_foot",
		"r_toe",
		"r_leg",
		"r_calf",
	},
	l_legs = {
		"l_foot",
		"l_toe",
		"l_leg",
		"l_calf",
	}
}

function GM:ScalePlayerDamage(victim, hitgroup, dmginfo)
	local attacker = dmginfo:GetAttacker()
	local inflictor = dmginfo:GetInflictor()

	if victim:GetNoDraw() then
		dmginfo:ScaleDamage(0)
		return true
	end

	-- Cases when there is no damage
	if attacker:IsPlayer() and attacker:Alive() and attacker:IsSpectator() == false then
		local same_team = victim.br_team == attacker.br_team
		if (SERVER and round_system.current_scenario.friendly_fire_enabled == false and same_team)
		or (victim.br_team == TEAM_MTF and attacker.br_team == TEAM_MTF)
		or (victim.br_role == ROLE_CI_SOLDIER and attacker.br_role == ROLE_CI_SOLDIER)
		or (victim.br_role == ROLE_SCP_049 and attacker.br_role == ROLE_SCP_049_2)
		or (victim.br_role == ROLE_SCP_049_2 and attacker.br_role == ROLE_SCP_049)
		or (game_state == GAMESTATE_PREPARING) then
			return true
		end
	end

	local dmg_mul = 1

	-- ALTERNATE HITGROUP DETECTION - NO NEED TO HAVE MODELS WITH HITGROUPS
	if SERVER and hitgroup == HITGROUP_GENERIC then
		local hit_pos = dmginfo:GetDamagePosition()
		local ply_pos = victim:GetPos()
		local max_ply_z = victim:OBBMaxs().z

		if victim:KeyDown(IN_DUCK) then
			max_ply_z = max_ply_z * 1.2
		end

		local wep = victim:GetActiveWeapon()
		if IsValid(wep) then
			local hold_type = wep:GetHoldType()
			
			if hold_type == "smg" or hold_type == "ar2" or hold_type == "grenade"
			or hold_type == "shotgun" or hold_type == "rpg" or hold_type == "melee"
			or hold_type == "slam" or hold_type == "fist" or hold_type == "melee2" or hold_type == "knife" then
				max_ply_z = max_ply_z * 0.9
			end
		end
		
		local hit_level =  math.Round((hit_pos - ply_pos).z / max_ply_z, 2)
		local closest_bone = nil
		local hitbox = "body"
		
		for i = 0, victim:GetBoneCount() - 1 do
			local bone_name = victim:GetBoneName(i)
			local bone_pos ,bone_ang = victim:GetBonePosition(i)
			local dist = hit_pos:Distance(bone_pos)
			local use_bone = true
			
			for k,v in pairs(BR2_BODY_GROUPS["ignore"]) do
				if string.find(bone_name:lower(), v) then
					use_bone = false
				end
			end
			if use_bone == true and (closest_bone == nil or dist < closest_bone[3]) then
				closest_bone = {i, bone_name, dist}
			end
		end
		
		for k1,v1 in pairs(BR2_BODY_GROUPS) do
			for k,v in pairs(v1) do
				if string.find(closest_bone[2]:lower(), v) then
					hitbox = k1
				end
			end
		end
		if hitbox == "head" and hit_level < 0.88 then hitbox = "body" end
		
		if hitbox == "head" then
			hitgroup = HITGROUP_HEAD
		elseif hitbox == "l_arms" then
			hitgroup = HITGROUP_LEFTARM
		elseif hitbox == "r_arms" then
			hitgroup = HITGROUP_RIGHTARM
		elseif hitbox == "l_legs" then
			hitgroup = HITGROUP_LEFTLEG
		elseif hitbox == "r_legs" then
			hitgroup = HITGROUP_RIGHTLEG
		else
			hitgroup = HITGROUP_GENERIC
		end
	else
		if hitgroup == HITGROUP_CHEST or hitgroup == HITGROUP_STOMACH or hitgroup == HITGROUP_GEAR then
			hitgroup = HITGROUP_GENERIC
		end
	end
	
	if hitgroup == HITGROUP_HEAD then
		dmg_mul = dmg_mul * math.Rand(1.5, 2.5)

		if victim:CheckAttachmentSlot("eyes") or victim:CheckAttachmentSlot("head") or victim:CheckAttachmentSlot("face") then
			if HasGasmaskOn(victim) then
				dmg_mul = 0.3
				RemoveGasmask(victim)

				local wep = victim:GetWeapon("item_gasmask")
				local wep2 = victim:GetWeapon("item_gasmask2")

				if (IsValid(wep) and wep.Enabled == true) then
					victim:StripWeapon("item_gasmask")
					
				elseif (IsValid(wep2) and wep2.Enabled == true) then
					victim:StripWeapon("item_gasmask2")
				end

				victim:PrintMessage(HUD_PRINTTALK, "Your gasmask protected you from a headshot, but it is now broken.")

			elseif HasNVGOn(victim) then
				dmg_mul = 0.3
				RemoveNVG(victim)

				local wep = victim:GetWeapon("item_nvg")
				local wep2 = victim:GetWeapon("item_nvg2")
				local wep3 = victim:GetWeapon("item_nvg3")
				local wep4 = victim:GetWeapon("item_nvg_military")

				if (IsValid(wep) and wep.Enabled == true) then
					victim:StripWeapon("item_nvg")
					
				elseif (IsValid(wep2) and wep2.Enabled == true) then
					victim:StripWeapon("item_nvg2")

				elseif (IsValid(wep3) and wep3.Enabled == true) then
					victim:StripWeapon("item_nvg3")

				elseif (IsValid(wep4) and wep4.Enabled == true) then
					victim:StripWeapon("item_nvg_military")
				end

				victim:PrintMessage(HUD_PRINTTALK, "Your night vision goggles protected you from a headshot, but they are now broken.")
			end
		end
		
	elseif hitgroup == HITGROUP_LEFTARM then
		dmg_mul = dmg_mul * math.Rand(0.8, 1)
		
	elseif hitgroup == HITGROUP_RIGHTARM then
		dmg_mul = dmg_mul * math.Rand(0.8, 1)
		
	elseif hitgroup == HITGROUP_LEFTLEG then
		dmg_mul = dmg_mul * math.Rand(0.8, 1)
		
	elseif hitgroup == HITGROUP_RIGHTLEG then
		dmg_mul = dmg_mul * math.Rand(0.8, 1)
	end
	
	-- Outfit damage scaling
	local outfit = victim:GetOutfit()

	if SERVER and IsValid(inflictor) and isBreachWeapon(inflictor)
	and (dmginfo:IsDamageType(DMG_BULLET) or dmginfo:IsDamageType(DMG_BUCKSHOT) or dmginfo:IsDamageType(DMG_SNIPER))
	then
		dmg_mul = dmg_mul * SafeFloatConVar("br2_gun_damage")

		if outfit.bullet_damage then
			dmg_mul = dmg_mul * outfit.bullet_damage
		end
	end

	if outfit.explosion_damage and dmginfo:IsDamageType(DMG_BLAST) then
		dmg_mul = dmg_mul * outfit.explosion_damage
	end

	if outfit.fire_damage and (dmginfo:IsDamageType(DMG_BURN) or dmginfo:IsDamageType(DMG_SLOWBURN)) then
		dmg_mul = dmg_mul * outfit.fire_damage
	end

	local can_start_bleeding = false

	if victim.br_role == ROLE_SCP_173 then
		dmginfo:ScaleDamage(0)
		dmg_mul = 0
		dmginfo:SetDamage(0)
		
	elseif victim.br_team != TEAM_SCP then
		-- Getting downed
		if SERVER and SafeBoolConVar("br2_down_players") and round_system.current_scenario.downing_enabled == true then
			if victim:IsDowned() == false then
				local next_health = victim:Health() - dmginfo:GetDamage()

				if next_health > 4 and next_health < 41 then
					local chances = GetBR2conVar("br2_chance_to_get_downed")

					if chances == nil then
						chances = 0
					else
						chances = math.Clamp(chances, 0, 100)
					end

					if math.random(0, 100) <= chances then
						victim:SetDowned(dmginfo)
						-- being downed replaces the damage, otherwise they could die right away
						dmginfo:ScaleDamage(0)
						return
					end
				end
			else
				dmginfo:ScaleDamage(0)
				dmg_mul = 0
				dmginfo:SetDamage(0)
			end

			can_start_bleeding = true

			if IsValid(inflictor) and inflictor.IsStunBaton == true and inflictor.StunningEnabled then
				can_start_bleeding = false
				victim:ViewPunch(Angle(math.random(-30,30), math.random(-30,30), 0))
				victim:SendLua("StunBaton_GotStunned()")
			end

			if can_start_bleeding and victim.canStartBleeding == true and !victim.br_isBleeding
				and round_system.current_scenario.bleeding_enabled == true and dmginfo:GetDamage() > 12 and math.random(1,4) == 3
			then
				victim.br_isBleeding = true
				devprint(victim:Nick() .. " started bleeding")
			end
		end
	end
	
	-- Debug
	if SERVER and attacker:IsPlayer() then
		devprint(victim:Nick() .. " (" .. victim:GetNiceBrTeam() .. ") got attacked by " .. attacker:Nick() .. " (" .. attacker:GetNiceBrTeam() .. ") health: "..victim:Health() - dmginfo:GetDamage().."")
	end

	-- Lower sanity on damage
	if SERVER then
		if victim.br_team != TEAM_SCP and victim.br_usesSanity then
			local lower_sanity_by = math.Round(math.Clamp(dmginfo:GetDamage(), 1, 90) * 0.4)
			victim:AddSanity(-lower_sanity_by)
		end
		
		if IsValid(attacker) and attacker:IsPlayer() and attacker.br_team != TEAM_SCP and attacker.br_usesSanity and victim.br_team != TEAM_SCP then
			local lower_sanity_by = math.Round(math.Clamp(dmginfo:GetDamage(), 1, 90) * 0.3)
			attacker:AddSanity(-lower_sanity_by)
		end
	end

	-- Take more damage when infected
	if SERVER and victim.br_isInfected then
		dmg_mul = dmg_mul * 1.2
		victim:AddSanity(-1)
	end

	-- Punching people lowers sanity
	if SERVER and IsValid(inflictor) and inflictor:GetClass() == "br_hands" and IsValid(attacker) and attacker:IsPlayer() then
		if attacker.br_sanity < 10 then
			dmg_mul = dmg_mul * 2.5
			attacker.br_sanity = 0
			attacker:SetHealth(math.Clamp(attacker:Health() + 6, 1, attacker:GetMaxHealth()))

		elseif attacker.br_sanity < 35 then
			dmg_mul = dmg_mul * 1.75
			attacker:AddSanity(-5)
			attacker:SetHealth(math.Clamp(attacker:Health() + 4, 1, attacker:GetMaxHealth()))
			
		elseif attacker.br_sanity < 65 then
			dmg_mul = dmg_mul * 1.5
			attacker:AddSanity(-3)
			attacker:SetHealth(math.Clamp(attacker:Health() + 2, 1, attacker:GetMaxHealth()))
		else
			attacker:AddSanity(-1)
		end
	end

	dmginfo:ScaleDamage(dmg_mul)
end

print("[Breach2] shared/sh_player_damage.lua loaded!")
