
local alarm_station = nil
local gas_station = nil

local function StopDecontaminationSounds()
    if IsValid(alarm_station) then
        alarm_station:Stop()
    end
    alarm_station = nil

    if IsValid(gas_station) then
        gas_station:Stop()
    end
    gas_station = nil
end

local function ShouldHearDecontamination()
    local client = LocalPlayer()
    return IsValid(client) and client.IsInLCZ and client:Alive() and !client:IsSpectator() and client:IsInLCZ()
end

-- plays a looping sound, unless the decontamination status changed while the file was loading
local function PlayDecontaminationSound(path, status, volume, on_loaded)
    sound.PlayFile(path, "noblock", function(station, errCode, errStr)
        if !IsValid(station) then
            print("Error playing " .. path, errCode, errStr)
            return
        end

        if decontamination_status != status then
            station:Stop()
            return
        end

        station:Play()
        station:SetVolume(volume)
        station:EnableLooping(true)
        on_loaded(station)
    end)
end

hook.Add("BR2_PreparingStart", "BR2_ResetDecontaminationStatus", function()
    decontamination_status = 0
    StopDecontaminationSounds()
end)

function BR_EnableDecontaminationWarning()
    decontamination_status = 1
    StopDecontaminationSounds()

    if ShouldHearDecontamination() then
        PlayDecontaminationSound("sound/breach2/UI/alarm9.wav", 1, 0.7, function(station) alarm_station = station end)
    end
end

function BR_EnableDecontamination()
    decontamination_status = 2
    StopDecontaminationSounds()

    if ShouldHearDecontamination() then
        PlayDecontaminationSound("sound/breach2/UI/alarm6.wav", 2, 1, function(station) alarm_station = station end)
        PlayDecontaminationSound("sound/ambient/gas/steam2.wav", 2, 1, function(station) gas_station = station end)
    end
end

timer.Create("BR_DecontaminationStopSounds", 0.2, 0, function()
    if (alarm_station or gas_station) and !ShouldHearDecontamination() then
        StopDecontaminationSounds()
    end
end)
