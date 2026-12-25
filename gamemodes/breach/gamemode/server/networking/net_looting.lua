
net.Receive("br_loot_crate", function(len, ply)
	if len < 500 and ply:Alive() and ply:IsSpectator() == false and istable(MAPCONFIG) and ply.startedLockpicking == nil then
		local pos_got = net.ReadVector()

		for k,v in pairs(MAPCONFIG.BUTTONS_2D.ITEM_CONTAINERS_CRATES.buttons) do
			if v.pos == pos_got then
				if v.locked == true then
					for k2,v2 in pairs(ply.br_special_items) do
						if v2.class == "lockpick" then
							LockPickFunc(ply, v)
							return
						end
					end

					ply:PrintMessage(HUD_PRINTTALK, "This crate seems to be locked...")
					return
				end

				net.Start("br_get_loot_info")
					net.WriteTable(v.items)
					net.WriteTable({"container", pos_got})
				net.Send(ply)

				if SafeBoolConVar("br2_debug_mode") then
					print(NiceVector(v.pos))
				end

				return
			end
		end
	end
end)

net.Receive("br_loot_container", function(len, ply)
	if len < 500 and ply:Alive() and ply:IsSpectator() == false and istable(MAPCONFIG) then
		local pos_got = net.ReadVector()

		for k,v in pairs(MAPCONFIG.BUTTONS_2D.ITEM_CONTAINERS.buttons) do
			if v.pos == pos_got then
				if v.locked then
					ply:PrintMessage(HUD_PRINTTALK, "This seems to be locked...")
					return
				end

				net.Start("br_get_loot_info")
					net.WriteTable(v.items)
					net.WriteTable({"container", pos_got})
				net.Send(ply)

				if SafeBoolConVar("br2_debug_mode") then
					print(NiceVector(v.pos))
				end

				return
			end
		end
	end
end)

net.Receive("br_get_body_notepad", function(len, ply)
	if ply:Alive() and ply:IsSpectator() == false then
		local ent = ply:GetAllEyeTrace().Entity

		if IsValid(ent) and ent:GetClass() == "prop_ragdoll" and ent:GetPos():Distance(ply:GetPos()) < 150 and istable(ent.Info) and istable(ent.Info.notepad) then
			net.Start("br_get_body_notepad")
				net.WriteTable(ent.Info.notepad)
			net.Send(ply)
		end
	end
end)

net.Receive("br_get_loot_info", function(len, ply)
	if ply:Alive() and ply:IsSpectator() == false then
		local ent = ply:GetAllEyeTrace().Entity

		if IsValid(ent) and ent:GetClass() == "prop_ragdoll" and ent:GetPos():Distance(ply:GetPos()) < 150 and istable(ent.Info) and istable(ent.Info.Loot) then
			net.Start("br_get_loot_info")
				net.WriteTable(ent.Info.Loot)
				net.WriteTable({"body", ent})
			net.Send(ply)
		end
	end
end)

local function get_loot_class(item)
	if istable(item.class) then
		return item.class.class
	end
	return item.class
end

-- Finds the item the player asked for, prefers an exact match because there can be a few items of the same class
local function find_loot(source_tab, item)
	local class = get_loot_class(item)
	local found = nil

	for k,v in pairs(source_tab) do
		if get_loot_class(v) == class then
			local v_attributes = v.attributes or {}
			local item_attributes = istable(item.attributes) and item.attributes or {}

			if v.name == item.name and v.type == item.type and v.ammo == item.ammo and v.code == item.code
			and v.battery_level == item.battery_level and v_attributes.doc_code == item_attributes.doc_code
			and v_attributes.uses == item_attributes.uses
			then
				return v
			end

			found = found or v
		end
	end

	return found
end

local function apply_loot_info(wep, item)
	if isnumber(item.ammo) and item.ammo > 0 then
		wep:SetClip1(item.ammo)
	end
	if item.code != nil then
		wep.Code = item.code
	end
	if item.battery_level != nil then
		wep.BatteryLevel = item.battery_level
	end
end

net.Receive("br_take_loot", function(len, ply)
	if len > 1500 or !ply:Alive() or ply:IsSpectator() or table.HasValue(BR2_ROLES_DISALLOWED_PICKUP_SITEMS, ply.br_role) then return end

	if ply:IsBackPackFull() then
		ply:PrintMessage(HUD_PRINTTALK, "Your inventory is full.")
		return
	end

	local item = net.ReadTable()
	local source = net.ReadTable()

	if istable(item.class) then
		item.class = item.class.class
	end

	if isstring(item.class) and table.Count(source) > 1 and isstring(source[1]) then
		local source_tab = nil

		if ply.br_role == ROLE_SCP_049 or ply.br_role == ROLE_SCP_173 then
			local swep = weapons.Get(item.class)

			if (swep or item.ammo_info or string.find(item.class, "ammo") or string.find(item.class, "food") or string.find(item.class, "drink"))
				and !string.find(item.class, "keycard")
			then
				ply:PrintMessage(HUD_PRINTTALK, "You cannot pick up weapons.")
				return
			end
		end

		if ply.br_uses_hunger_system != true and (string.find(item.class, "food") or string.find(item.class, "drink")) then
			ply:PrintMessage(HUD_PRINTTALK, "You don't want food or drinks.")
			return
		end

		if source[1] == "container" and isvector(source[2]) and source[2]:Distance(ply:GetPos()) < 160 then
			for k,v in pairs(MAPCONFIG.BUTTONS_2D.ITEM_CONTAINERS.buttons) do
				if v.pos == source[2] and !v.locked then
					source_tab = v.items
				end
			end

			for k,v in pairs(MAPCONFIG.BUTTONS_2D.ITEM_CONTAINERS_CRATES.buttons) do
				if v.pos == source[2] and !v.locked then
					source_tab = v.items
				end
			end
			
		elseif source[1] == "body" and isentity(source[2]) and IsValid(source[2]) and source[2]:GetPos():Distance(ply:GetPos()) < 160 and istable(source[2].Info) then
			source_tab = source[2].Info.Loot
		end

		if istable(source_tab) then
			-- only use the information that the server has, not what the client sent
			local loot = find_loot(source_tab, item)
			if loot == nil then return end

			local class = get_loot_class(loot)
			local swep = weapons.Get(class)

			if swep == nil then
				for k,v in pairs(BR2_DOCUMENTS) do
					if v.class == class or v.class == loot.type then
						table.RemoveByValue(source_tab, loot)
						table.ForceInsert(ply.br_special_items, {class = "document", name = v.name, type = v.class, attributes = loot.attributes})
						return
					end
				end

				for k,v in pairs(BR2_SPECIAL_ITEMS) do
					if v.class == class then
						-- pickup functions expect a dropped entity
						local res = v.func(ply, {
							SI_Class = class,
							PrintName = loot.name or v.name,
							Attributes = loot.attributes,
							DocAttributes = loot.attributes,
							DocType = loot.type,
							CupType = loot.type,
						})
						if res == true then
							table.RemoveByValue(source_tab, loot)
						end
						return
					end
				end

				return
			end

			for k,v in pairs(ply:GetWeapons()) do
				if v.Slot == swep.Slot then
					local dropped_wep = ents.Create(class)
					if IsValid(dropped_wep) then
						dropped_wep:SetPos(ply:GetPos() + Vector(0,0,30))
						dropped_wep:Spawn()
						dropped_wep:SetNWBool("isDropped", true)
						apply_loot_info(dropped_wep, loot)
					end
					table.RemoveByValue(source_tab, loot)
					return
				end
			end

			local wep = ply:Give(class)
			if IsValid(wep) then
				apply_loot_info(wep, loot)
			end

			table.RemoveByValue(source_tab, loot)
		end
	end
end)

print("[Breach2] server/networking/net_looting.lua loaded!")
