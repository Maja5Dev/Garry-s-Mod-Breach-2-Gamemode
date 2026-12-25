
if IsValid(WepSwitchFrame) then
	WepSwitchFrame:Remove()
end

--WepSwitchFrame = nil
wep_selected = nil
local usedslot = nil
local nextstop = 0

hook.Add("Think", "BR2_WepSwitchThink", function()
	if IsValid(WepSwitchFrame) and CurTime() > nextstop then
		usedslot = nil
		nextstop = 0
		CloseWEP()
	end
end)

function CloseWEP()
	if !IsValid(WepSwitchFrame) then
		WepSwitchFrame = nil
		return
	end
	WepSwitchFrame:SetVisible(false)
	WepSwitchFrame:Close()
	WepSwitchFrame = nil
end

function Switch_SelectPrev()
	local client = LocalPlayer()
	if client:IsSpectator() or !client:Alive() or client:IsFrozen() then return end

	local weps = {}
	table.Add(weps, client:GetWeapons())
	if #weps < 1 then return end

	table.sort(weps, function(a, b) return a:GetSlot() > b:GetSlot() end)
	weps = table.Reverse(weps)

	if usedslot == nil then
		for k,v in pairs(weps) do
			if v == client:GetActiveWeapon() then
				usedslot = k + 1
			end
		end
	else
		usedslot = usedslot + 1
	end

	usedslot = usedslot or 1

	local num_weps = #weps

	if usedslot > num_weps then
		usedslot = 1
	elseif usedslot < 1 then
		usedslot = num_weps
	end

	if IsValid(weps[usedslot]) then
		OpenSlot(weps[usedslot]:GetSlot() + 1)
	end
end

function Switch_SelectNext()
	local client = LocalPlayer()
	if client:IsSpectator() or !client:Alive() or client:IsFrozen() then return end
	
	local weps = {}
	table.Add(weps, client:GetWeapons())
	if #weps < 1 then return end

	table.sort(weps, function(a, b) return a:GetSlot() > b:GetSlot() end)
	weps = table.Reverse(weps)

	if usedslot == nil then
		for k,v in pairs(weps) do
			if v == client:GetActiveWeapon() then
				usedslot = k - 1
			end
		end
	else
		usedslot = usedslot - 1
	end

	usedslot = usedslot or 1

	local num_weps = #weps

	if usedslot > num_weps then
		usedslot = 1
	elseif usedslot < 1 then
		usedslot = num_weps
	end

	if IsValid(weps[usedslot]) then
		OpenSlot(weps[usedslot]:GetSlot() + 1)
	end
end



next_wepswitch = 0
wep_selected = nil
wep_selected_slot = nil
wep_current_slot_num = 1

local function SelectNextWeapon(slot, weps)
	-- we have selected a different slot, change selection
	if wep_selected_slot != slot then
		wep_selected = nil
		wep_selected_slot = nil
		wep_current_slot_num = 1
	end
   
	-- we have already selected this slot, so change to a different weapon of the same slot
	if wep_selected_slot == slot and wep_selected != nil then
		local possbile_weps = {}

		for k,v in pairs(weps) do
			if slot == (v:GetSlot() + 1) then
				table.ForceInsert(possbile_weps, v)
			end
		end

		-- reached the end
		if wep_current_slot_num >= #possbile_weps then
			wep_current_slot_num = 0
		end

		local num = 1
		for k,v in pairs(possbile_weps) do
			if num == (wep_current_slot_num + 1) then
				wep_selected = v:GetClass()
				wep_selected_slot = slot
				wep_current_slot_num = wep_current_slot_num + 1
				break
			end
			num = num + 1
		end
	end

	-- we have no weapon selected, select a new one
	if wep_selected == nil then
		for k,v in pairs(weps) do
			if slot == (v:GetSlot() + 1) then
				wep_selected = v:GetClass()
				wep_selected_slot = slot
				break
			end
		end
	end
end

function OpenSlot(slot)
	local ply = LocalPlayer()
	if LocalPlayer():IsSpectator() or !LocalPlayer():Alive() then return end

	nextstop = CurTime() + 1

	if IsValid(WepSwitchFrame) then
		CloseWEP()
	end
	
	WepSwitchFrame = vgui.Create("DFrame")
	WepSwitchFrame:SetTitle("")
	WepSwitchFrame:SetSize(300, ScrH())
	WepSwitchFrame:SetPos(ScrW() - 300,0)
	WepSwitchFrame:SetDeleteOnClose(true)
	WepSwitchFrame:SetVisible(true)
	WepSwitchFrame:SetDraggable(false)
	WepSwitchFrame:ShowCloseButton(false)
	WepSwitchFrame:MakePopup()
	WepSwitchFrame:SetMouseInputEnabled(false)
	WepSwitchFrame:SetKeyboardInputEnabled(false)
	WepSwitchFrame.Paint = function(self, w, h) end
	WepSwitchFrame.OnClose = function() end
	
	local weps = {}
	table.Add(weps, ply:GetWeapons())
	table.sort(weps, function(a, b) return a:GetSlot() > b:GetSlot() end)

	SelectNextWeapon(slot, weps)
	
	local num = 0
	for k,v in ipairs(weps) do
		if not v then return end

		local panel_w = 500
		local panel_h = 40
		local panel = vgui.Create("DPanel", WepSwitchFrame)
		panel:SetPos(0, (ScrH() - 44) - (num * (panel_h)))
		panel:SetSize(panel_w, panel_h)
		panel.Paint = function(self, w, h)
			if !IsValid(v) then
				if IsValid(WepSwitchFrame) then
					WepSwitchFrame:Remove()
				end
				return
			end

			local color = Color(25, 25, 25, 175)
			if v:GetClass() == wep_selected then
				color = Color(55, 64, 70, 245)
			end

			if !IsValid(v) or not v then
				if WepSwitchFrame == nil then return end
				WepSwitchFrame:SetVisible(false)
				WepSwitchFrame:Close()
				WepSwitchFrame = nil
				return
			end

			draw.RoundedBox(0, 0, 0, w, h, color)
			draw.Text({
				text = v:GetPrintName(),
				font = "BR2_WepSelectName",
				pos = {33,h/2},
				xalign = TEXT_ALIGN_LEFT,
				yalign = TEXT_ALIGN_CENTER,
			})
		end
		
		local islot = vgui.Create("DPanel", panel)
		islot:SetSize(25, panel_h)
		islot.Paint = function(self, w, h)
			if v == nil or !IsValid(v) then
				CloseWEP()
				return
			end
			draw.RoundedBox(0, 0, 0, w, h, Color(50,50,58,255))
			draw.Text({
				text = v:GetSlot() + 1,
				font = "BR2_WepSelectSlot",
				pos = {w/2, h/2},
				color = Color(255,255,255,255),
				xalign = TEXT_ALIGN_CENTER,
				yalign = TEXT_ALIGN_CENTER,
			})
		end
		
		num = num + 1
	end
end

local metapl = FindMetaTable("Player")
function metapl:SafeSelectWeapon(class)
	if class == nil or !self:HasWeapon(class) then return end
	self.DoWeaponSwitch = self:GetWeapon(class)
end

hook.Add("CreateMove", "WeaponSwitch", function(cmd)
	if !IsValid(LocalPlayer().DoWeaponSwitch) then return end

	cmd:SelectWeapon(LocalPlayer().DoWeaponSwitch)

	if LocalPlayer():GetActiveWeapon() == LocalPlayer().DoWeaponSwitch then
		LocalPlayer().DoWeaponSwitch = nil
	end
end)

print("[Breach2] client/hud/hud_wepswitch.lua loaded!")