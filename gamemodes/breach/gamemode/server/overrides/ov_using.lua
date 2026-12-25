
function ShouldPlayerUse(ply, ent)
	ent.lastUse = CurTime()

	if SafeBoolConVar("br2_debug_mode") and ent:GetClass() == "func_button" then
		local pos = ent:GetPos()
		ply:PrintMessage(HUD_PRINTCONSOLE, "Vector(" .. pos.x .. ", " .. pos.y .. ", " .. pos.z .. ")")
	end
	
	if ply:IsSpectator() then return false end

	if istable(ent.br_info) then
		ply.use_delay = ply.use_delay or 0
		if ply.use_delay > CurTime() then return false end
		
		local lvl, card = ply:GetKeycardLevel()
		local klvl = ent.br_info.level or 0
		local usesounds = false

		local res = hook.Run("BR2_PlayerUseKeypadCheck", ply, ent, lvl, klvl, card)
		if res == false then return false end
		
		if isfunction(ent.br_info.customcheck) == true and ent.br_info.customcheck(ply, ent) == false then
			return false
		end

		if isnumber(ent.br_info.code) == true then
			if ply:HasSpecialItem("severed_hand") then
				ent:EmitSound("breach2/items/ScannerUse1.ogg", 75, 100, 0.7)
				return true
			end

			ply.use_delay = CurTime() + 0.1
			ply.lastkeypad = ent

			net.Start("br_keypad")
			net.Send(ply)
			return false
		end
		
		if card == true then
			if ent.br_info.sounds != nil then
				usesounds = ent.br_info.sounds
			end
		end
		
		if lvl < klvl then
			ply.use_delay = CurTime() + 1.2
			if usesounds == true then ply:EmitSound("breach2/items/keycarduse2.ogg", 75, 100, 0.7) end

			if ent.br_info.unusable != true then
				ply:BR2_ShowNotification("I need a keycard level " .. tostring(klvl) .. " to unlock this keypad...")
			end
			
			return false
		else
			if usesounds == true then ply:EmitSound("breach2/items/keycarduse1.ogg", 75, 100, 0.7) end
		end
		
		ply.use_delay = CurTime() + 1.2
	end
	
	return true
end

function GM:PlayerUse(ply, ent)
	if ent.SI_Class then
		if !ply:Alive() or ply:IsSpectator() or table.HasValue(BR2_ROLES_DISALLOWED_PICKUP_SITEMS, ply.br_role) then return false end
		if ply:IsBackPackFull() then
			ply:PrintMessage(HUD_PRINTTALK, "Your inventory is full.")
			return true
		end

		for k,v in pairs(BR2_DOCUMENTS) do
			if v.class == ent.SI_Class then
				table.ForceInsert(ply.br_special_items, {
					class = "document",
					type = v.class,
					name = v.name,
					attributes = ent.DocAttributes or ent.Attributes
				})
				ent:Remove()
				return false
			end
		end

		for k,v in pairs(BR2_SPECIAL_ITEMS) do
			if v.class == ent.SI_Class then
				if v.func(ply, ent) == true then
					ent:Remove()
				end
				return false
			end
		end

		return false
	end

	local wep = ply:GetActiveWeapon()

	if ply.entity173 then
		if IsValid(wep) and wep.FreeRoamMode then
			return false
		end
	end

	-- Used by 173
	if ply.usingBlock then
		ply.usingBlock = false
		return true
	end

	if ent.triggers then
		for k,v in pairs(ent.triggers) do
			v[1].active = CurTime() + 4
		end
	end

	return ShouldPlayerUse(ply, ent)
end

print("[Breach2] server/overrides/ov_using.lua loaded!")
