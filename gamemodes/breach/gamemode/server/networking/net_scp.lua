
net.Receive("br_scp173_mode", function(len, ply)
	if len < 200 and ply.br_role == ROLE_SCP_173 then
		local wep = ply:GetActiveWeapon()
		if IsValid(wep) and isfunction(wep.HandleMovementModeToggle) then
			wep:HandleMovementModeToggle()
		end
	end
end)

net.Receive("br_scp173_teleport", function(len, ply)
	if len < 200 and ply.br_role == ROLE_SCP_173 then
		local wep = ply:GetActiveWeapon()
		if IsValid(wep) and isfunction(wep.HandleTeleportFromFreeRoam) then
			wep:HandleTeleportFromFreeRoam()
		end
	end
end)

print("[Breach2] server/networking/net_scp.lua loaded!")
