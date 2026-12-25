
include("shared.lua")

local material_173_1 = CreateMaterial("blinkGlow7", "UnlitGeneric", {
	["$basetexture"] = "particle/particle_glow_05",
	["$basetexturetransform"] = "center .5 .5 scale 1 1 rotate 0 translate 0 0",
	["$additive"] = 1,
	["$translucent"] = 1,
	["$vertexcolor"] = 1,
	["$vertexalpha"] = 1,
	["$ignorez"] = 0
})

function SWEP:SingleReload()
	net.Start("br_scp173_mode")
	net.SendToServer()
end

function draw.Circle(x, y, radius, seg, fraction)
	local cir = {}

	table.insert(cir, { x = x, y = y, u = 0.5, v = 0.5 })
	for i = 0, seg do
		local a = math.rad((i / seg) * -fraction)
		table.insert(cir, { x = x + math.sin(a) * radius, y = y + math.cos(a) * radius, u = math.sin(a) / 2 + 0.5, v = math.cos(a) / 2 + 0.5 })
	end

	local a = math.rad(0) -- This is needed for non absolute segment counts
	table.insert(cir, { x = x + math.sin(a) * radius, y = y + math.cos(a) * radius, u = math.sin(a) / 2 + 0.5, v = math.cos(a) / 2 + 0.5 })

	surface.DrawPoly(cir)
end

function SWEP:DrawHUD()
	local perc = LocalPlayer():Health() / LocalPlayer():GetMaxHealth()

	local x = 32
	local y = ScrH() - 100

	draw.Text({
		text = "Health:",
		pos = {32, y - 8},
		font = "BR2_ItemFont",
		color = Color(255,255,255,200),
		xalign = TEXT_ALIGN_LEFT,
		yalign = TEXT_ALIGN_BOTTOM,
	})

	surface.SetDrawColor(Color(255,255,255,200))
	surface.SetMaterial(mat_progress_bar_1)
	surface.DrawTexturedRect(x, y, 317, 34)
	
	surface.SetDrawColor(Color(255,255,255,200))
	surface.SetMaterial(mat_progress_bar_2)
	surface.DrawTexturedRect(x + 8, y, 303 * perc, 34)

	if BR2_ShouldDrawWeaponInfo() then
		draw.Text({
			text = "Hold Shift to preview the next position, W teleports you there, A and D switch shoulder",
			pos = {ScrW() / 2, ScrH() - 30},
			font = "BR2_ItemFont",
			color = Color(255,255,255,80),
			xalign = TEXT_ALIGN_CENTER,
			yalign = TEXT_ALIGN_BOTTOM,
		})

		draw.Text({
			text = "R toggles free roam mode, Q teleports you to where you are standing in free roam",
			pos = {ScrW() / 2, ScrH() - 6},
			font = "BR2_ItemFont",
			color = Color(255,255,255,80),
			xalign = TEXT_ALIGN_CENTER,
			yalign = TEXT_ALIGN_BOTTOM,
		})
	end

	if self:GetNWInt("NextMovementAllowed", 0) > CurTime() then
		draw.Text({
			text = "Movement delay for " .. math.Round(self:GetNWInt("NextMovementAllowed", 0) - CurTime()) .. "s",
			pos = {ScrW() / 2, ScrH() / 2 + 80},
			font = "BR2_ItemFont",
			color = Color(255,255,255,80),
			xalign = TEXT_ALIGN_CENTER,
			yalign = TEXT_ALIGN_CENTER,
		})
	end

	if self.FreeRoamMode then
		return
	end

	local ent173 = self.Owner:GetNWEntity("entity173")
	if IsValid(ent173) then
		cam.Start3D()
			render.SetColorMaterial()
			
			self.CColor = Color(0,255,25,120)
			local nextpostab = self:TraceNextPos(ent173)

			for k,v in pairs(nextpostab.hits) do
				if v.Hit == true then
					self.CColor = Color(200,0,0,120)
				end
			end

			if self:GetNWInt("NextMovementAllowed", 0) > CurTime() then
				self.CColor = Color(200,0,0,120)
			end
			
			local ourpos = ent173:GetPos()
			local eyeangles = self.Owner:EyeAngles()
			local tr = util.TraceLine({
				start = Vector(ourpos.x, ourpos.y, ourpos.z + 95),
				endpos = Vector(ourpos.x, ourpos.y, ourpos.z + 95) + eyeangles:Forward() * 450,
				filter = {self.Owner, ent173},
				mask = MASK_ALL
			})

			if LocalPlayer():KeyDown(IN_SPEED) or LocalPlayer():KeyDown(IN_FORWARD) then
				render.SetMaterial(material_173_1)
				local dir = vector_up
				local npos = nextpostab.start.HitPos

				if (npos.z - ourpos.z) > 100 then
					dir = Vector(0,0,-1)
				end

				render.DrawQuadEasy(npos, dir, 150, 150, self.CColor, 0)
				render.DrawBeam(npos, npos + Vector(0, 0, 200), 80, 0.5, 1, self.CColor)

				if tr.HitNormal.z == -1 then
					local tr2 = util.TraceLine({
						start = npos,
						endpos = npos + Angle(-90,0,0):Forward() * 2000,
						filter = {self.Owner, self.Owner:GetNWEntity("entity173")}
					})

					render.DrawQuadEasy(tr2.HitPos, Vector(0,0,-1), 150, 150, self.CColor, 0)
					render.DrawBeam(tr2.HitPos, tr2.HitPos + Vector(0, 0, -200), 80, 0.5, 1, self.CColor)
				end
			end
			--render.SetColorMaterial()
			--render.DrawSphere(LocalPlayer():GetPos(), 20, 30, 30, Color(255,255,0,255))
			--render.DrawSphere(self:GetNWVector("NextPos"), 20, 30, 30, Color(0,255,0,255))
		cam.End3D()
	end
	
	--surface.SetDrawColor(self.CColor.r, self.CColor.g, self.CColor.b, self.CColor.a)
	surface.SetDrawColor(255, 255, 255, 100)
	draw.NoTexture()
	draw.Circle(ScrW() / 2, ScrH() / 2, 2, 30, 360)
end

-- triggered from the server by net
function SWEP:ToggleFreeRoam(toggle)
	self.FreeRoamMode = toggle

	if toggle then
		self.Owner:SetCollisionGroup(COLLISION_GROUP_IN_VEHICLE)
	end
end

function SWEP:TryToTeleportFromFreeRoam()
	if self.FreeRoamMode then
		net.Start("br_scp173_teleport")
		net.SendToServer()
	end
end
