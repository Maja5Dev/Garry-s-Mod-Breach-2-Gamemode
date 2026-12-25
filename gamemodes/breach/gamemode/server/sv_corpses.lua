
function CreateRagdollPL(victim, attacker, dmgtype, distance)
	if not IsValid(victim) then
		error("CreateRagdollPL null victim")
		return NULL
	end

	local rag = ents.Create("prop_ragdoll")
	if IsValid(rag) == false then
		error("CreateRagdollPL null ragdoll")
		return NULL
	end

	rag:SetNWString("ExamineDmgInfo", " - Cause of death is unknown")

	if victim == attacker then
		if dmgtype == DMG_CLUB then
			rag:SetNWString("ExamineDmgInfo", " - They starved to death")
			
		elseif dmgtype == DMG_ENERGYBEAM then
			rag:SetNWString("ExamineDmgInfo", " - They died of dehydration")

		elseif dmgtype == DMG_SLOWBURN then
			if victim.br_temperature < -400 then
				rag:SetNWString("ExamineDmgInfo", " - They froze to death")
				
			elseif victim.br_temperature > 400 then
				rag:SetNWString("ExamineDmgInfo", " - Extreme heat lead to their death")
			end

		elseif dmgtype == DMG_PARALYZE and victim.br_sanity < 50 then
			rag:SetNWString("ExamineDmgInfo", " - They died of despair")
		end

	elseif IsValid(attacker) and attacker:IsPlayer() then
		local inflictor = attacker:GetActiveWeapon()

		if IsValid(inflictor) and isstring(BR2_WEAPON_DEATH_DESCRIPTIONS[inflictor:GetClass()]) then
			rag:SetNWString("ExamineDmgInfo", BR2_WEAPON_DEATH_DESCRIPTIONS[inflictor:GetClass()])
		end
	end

	rag:SetNWInt("DeathTime", CurTime())

	victim.retrievingNotes = rag
	victim.lastRetrievingNotes = CurTime()
	net.Start("br_retrieve_own_notes")
	net.Send(victim)

	rag:SetPos(victim:GetPos())
	rag:SetModel(victim:GetModel())
	rag:SetAngles(victim:GetAngles())
	rag:SetColor(victim:GetColor())
	rag:Spawn()
	rag:Activate()

	rag.Info = {}
	rag.Info.charid = victim.charid
	rag.Info.CorpseID = rag:GetCreationID()
	rag.Info.Victim = victim
	rag.Info.br_showname = victim.br_showname
	rag.Info.br_role = victim.br_role
	rag.Info.DamageType = dmgtype
	rag.Info.Time = CurTime()

	rag:SetNWInt("VictimMaxHealth", victim:GetMaxHealth())

	--if victim:HasAttachmentModel("models/scp_035_real/scp_035_real.mdl") then
		--tag.Info.Has035Attached = true
	--end

	if victim:HasAttachmentModel("models/scp_035_real/scp_035_real.mdl") then
		local mask035 = ents.Create("breach_035mask")
		if IsValid(mask035) then
			mask035:Spawn()
			mask035:SetPos(rag:GetPos() + Vector(0,0,15))
		end
	end

	if istable(notepad_system.AllNotepads[victim.charid]) then
		rag.Info.notepad = table.Copy(notepad_system.AllNotepads[victim.charid])
	end

	rag.Info.Loot = {}
	for k,v in pairs(victim.br_special_items) do
		for k2,v2 in pairs(BR2_SPECIAL_ITEMS) do
			if v2.class == v.class then
				v.ammo = 0
				table.ForceInsert(rag.Info.Loot, v)
			end
		end
	end

	for k,v in pairs(victim:GetAmmoItems()) do
		table.ForceInsert(rag.Info.Loot, v)
	end

	for k,v in pairs(victim:GetWeapons()) do
		if v.Pickupable != false then
			if v.ShouldDrop == true then
				v:CustomDrop()
				continue
			end
			
			local item_info = {class = v:GetClass(), ammo = 0, name = v:GetName()}
			if isfunction(v.Clip1) and v:Clip1() > 0 then
				item_info.ammo = v:Clip1()
			end
			if v.Code != nil then
				item_info.code = v.Code
			end
			if v.BatteryLevel != nil then
				item_info.battery_level = v.BatteryLevel
			end
			if isfunction(v.GetPrintName) then
				item_info.name = v:GetPrintName()
			end
			table.ForceInsert(rag.Info.Loot, item_info)
		end
	end
	rag.RagdollHealth = 100
	rag.nextReviveMove = 0
	
	rag:SetCollisionGroup(COLLISION_GROUP_DEBRIS_TRIGGER)
	timer.Simple(1, function() if IsValid(rag) then rag:CollisionRulesChanged() end end)
	
	local num = rag:GetPhysicsObjectCount() - 1
	local v = victim:GetVelocity() * 0.35
	
	for i = 0, num do
		local bone = rag:GetPhysicsObjectNum(i)
		if IsValid(bone) then
			local bp, ba = victim:GetBonePosition(rag:TranslatePhysBoneToBone(i))
			if bp and ba then
				bone:SetPos(bp)
				bone:SetAngles(ba)
			end
			bone:SetVelocity(v)
		end
	end

	if rag:GetModel() != SCP_173_MODEL then
		victim:Spectate(OBS_MODE_IN_EYE)
		victim:SpectateEntity(rag)
	end

	victim.Body = rag
	return rag
end

function ApplyCorpseInfo(ent, info, blood)
	if IsValid(ent) and ent:GetClass() == "prop_ragdoll" then
		local ragdoll_pos = nil
		local bone_tab = nil

		-- legacy setup
		if isvector(info.ragdoll_pos) then
			ragdoll_pos = info.ragdoll_pos
		end
		if istable(info.bones) then
			bone_tab = info.bones
		end

		-- new setup
		if istable(info.positions) then
			local random_pos = table.Random(info.positions)
			ragdoll_pos = random_pos.ragdoll_pos
			bone_tab = random_pos.bones
		end

		if ragdoll_pos then
			ent:SetPos(ragdoll_pos)
		end
		ent:SetAngles(Angle(0,0,0))
		ent:SetVelocity(Vector(0,0,0))

		local num = ent:GetPhysicsObjectCount() - 1
		for i=0, num do
			local bone = ent:GetPhysicsObjectNum(i)

			if IsValid(bone) and istable(bone_tab) and istable(bone_tab[i]) then
				bone:SetPos(bone_tab[i].pos)
				bone:SetAngles(bone_tab[i].ang)
				bone:SetVelocity(Vector(0,0,0))
				bone:EnableMotion(false)
			end
		end
		
		ent:SetCollisionGroup(COLLISION_GROUP_DEBRIS_TRIGGER)
		timer.Simple(1, function() if IsValid(ent) then ent:CollisionRulesChanged() end end)
	end
end

print("[Breach2] server/sv_corpses.lua loaded!")
