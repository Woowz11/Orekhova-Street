AddCSLuaFile("ragmod.lua")

if CLIENT then
    surface.CreateFont("RMFont", {"Coolvetica", 24, 500, true, false})

    surface.CreateFont("HealthFont", {
        font = "Roboto",
        size = ScreenScale(15),
        weight = 1000,
        antialias = true,
        shadow = false
    })
end

if SERVER then
    util.AddNetworkString("RM_SendToRagdollClient")
    util.AddNetworkString("RM_PlayerKilledByPlayer")
    util.AddNetworkString("RM_PlayerKilledSelf")
    util.AddNetworkString("RM_PlayerKilled")
    util.AddNetworkString("RM_DrawRagMenu")
    util.AddNetworkString("RM_DrawConfirmMenu")
    util.AddNetworkString("RM_SetupBodyGroups")
end

net.Receive("RM_SendToRagdollClient", function()
    local tbl = net.ReadTable()
    local color = tbl[2]
    local finalcolor = Vector(color.r / 255 * LocalPlayer():GetInfo("rm_ragdollcolor_multi"), color.g / 255 * LocalPlayer():GetInfo("rm_ragdollcolor_multi"), color.b / 255 * LocalPlayer():GetInfo("rm_ragdollcolor_multi"))
    tbl[1].GetPlayerColor = function() return finalcolor end
end)

--///////////////////////////////////////////////////////////
--              CVARS AND GLOBAL VARIABLES                 // 
--///////////////////////////////////////////////////////////
local RM_Version = "4.0 Dev"
local cvar_flags_nsa = FCVAR_NOTIFY + FCVAR_SERVER_CAN_EXECUTE + FCVAR_ARCHIVE
local cvar_flags_sa = FCVAR_SERVER_CAN_EXECUTE + FCVAR_ARCHIVE
--Some ultimately important things
local RM_NextThinkTime = 0
local RM_cvVersion = CreateConVar("rm_version", RM_Version, FCVAR_NOTIFY)
--Mighty enabled cvar
local RM_cvEnabled = CreateConVar("rm_enabled", 1, cvar_flags_nsa)
--Look & feel cvars                 	
local RM_cvAllowTips = CreateConVar("rm_allow_tips", 0, cvar_flags_nsa)
local RM_cvAllowSounds = CreateConVar("rm_enable_sounds", 1, cvar_flags_nsa)
local RM_cvAllowBlood = CreateConVar("rm_enable_blood", 0, cvar_flags_nsa)
local RM_cvAllowItemGrab = CreateConVar("rm_enable_grabbing", 1, cvar_flags_nsa)
local RM_cvGetUpDelay = CreateConVar("rm_getup_delay", 1, cvar_flags_nsa, "Задержка перед тем, как игроки смогут встать из рэгдолла (в секундах)")
local RM_cvBaseDamage = CreateConVar("rm_base_damage", 1, cvar_flags_nsa, "Масштабирует урон, который получает игрок в режиме рэгдолл.")
local RM_cvUseDeathFix = CreateConVar("rm_deathfix", 1, cvar_flags_nsa)
local RM_cvDoorResistance = CreateConVar("rm_doorresistance", 300, cvar_flags_nsa, "Насколько устойчивы двери")
local RM_cvDoorBreachPower = CreateConVar("rm_doorlaunchpower", 1, cvar_flags_nsa)
local RM_cvBreathSpeed = CreateConVar("rm_ragdoll_breathspeed", 0.01, cvar_flags_sa)
local RM_cvBreathScale = CreateConVar("rm_ragdoll_breathscale", 0.05, cvar_flags_sa)
local RM_cvPainFace = CreateConVar("rm_ragdoll_painface", 0, cvar_flags_sa)
local RM_cvCheckForSpace = CreateConVar("rm_ragdoll_spacecheck", 1, cvar_flags_nsa, "Проверяйте пространство, когда встаете, и старайтесь приспособиться, чтобы не застрять. ПРИМЕЧАНИЕ: игроки могут проходить сквозь стены и полы.")
local RM_cvRagCam = CreateConVar("rm_ragcamenabled", 0, cvar_flags_nsa)
--Player interaction cvars          	
local RM_cvRagOnCommand = CreateConVar("rm_rag_oncommand", 1, cvar_flags_nsa)
local RM_cvDoorBreach = CreateConVar("rm_doorbreachenabled", 0, cvar_flags_nsa, "Разрушайте двери, ударяя по ним, играя за рэгдолл")
local RM_cvRagFromExplosions = CreateConVar("rm_explosionrag", 1, cvar_flags_nsa)
local RM_cvPVP = CreateConVar("rm_pvp", 1, cvar_flags_nsa)
--Various "Ragdoll On ..." commands and their values
local RM_cvRagOnFal = CreateConVar("rm_rag_onfall", 1, cvar_flags_nsa)
local RM_cvRagOnDamage = CreateConVar("rm_rag_ondamage", 1, cvar_flags_nsa)
local RM_cvRagOnDamageValue = CreateConVar("rm_rag_ondamage_value", 100, cvar_flags_sa, "Получение большего урона приведет к тому, что игрок превратится в рэгдолл.")
local RM_cvRagOnSpeed = CreateConVar("rm_rag_onspeed", 1, cvar_flags_nsa)
local RM_cvRagOnSpeedNoclip = CreateConVar("rm_rag_onspeednoclip", 0, cvar_flags_nsa)
local RM_cvSpeedThreshold = CreateConVar("rm_rag_onspeed_value", 1000, cvar_flags_sa)
local RM_cvGetOutRagdoll = CreateConVar("rm_rag_getout", 1, cvar_flags_nsa)
local RM_cvGetOutThreshold = CreateConVar("rm_rag_getout_value", 500, cvar_flags_sa)
--Actual ragdoll settings           	
local RM_cvRagDamage = CreateConVar("rm_ragdoll_damage", 1, cvar_flags_nsa)
local RM_cvRagLimit = CreateConVar("rm_ragdoll_limit", 1, cvar_flags_nsa, "Слишком много активных рэгдоллов может привести к снижению FPS.")
local RM_cvRagScale = CreateConVar("rm_ragdoll_damage_scale", 1, cvar_flags_nsa)
local RM_cvMaxCarryWeight = CreateConVar("rm_ragdoll_itemweight_max", 50, cvar_flags_nsa)
local RM_cvRagdollGrip = CreateConVar("rm_ragdoll_gripstrength", 4000, cvar_flags_nsa)
local RM_cvAlwaysSSR = CreateConVar("rm_ragdoll_always_server", 1, cvar_flags_nsa)
local RM_cvRagdollForceMultiplier = CreateConVar("rm_ragdoll_force", 1, cvar_flags_nsa, "Масштабирует физическую силу, применяемую к рэгдоллу при получении урона.")
local RM_cvRagdollFlyingSpeed = CreateConVar("rm_ragdoll_flyingspeed", 3000, cvar_flags_nsa, "Сила, приложенная во время полета")
local RM_cvRollMultiplier = CreateConVar("rm_ragdoll_rollmultiplier", 80, cvar_flags_nsa)
local RM_cvHitGroupDamage = CreateConVar("rm_hitgroupdamage", 1, cvar_flags_nsa)
local RM_cvAllowFlight = CreateConVar("rm_allowflight", 0, cvar_flags_nsa)
local RM_cvAllowFlightAdmin = CreateConVar("rm_allowflightadmin", 1, cvar_flags_sa)
local RM_cvBreakDoors = CreateConVar("rm_breakdoors", 1, cvar_flags_nsa)
local RM_cvAllowRolling = CreateConVar("rm_allowrolling", 1, cvar_flags_nsa)
local RM_cvBreathingRagdolls = CreateConVar("rm_ragdoll_breathe", 1, cvar_flags_nsa)
--Data saving cvars
local RM_cvPreserveAmmo = CreateConVar("rm_preserve_ammo", 1, cvar_flags_nsa)
--Fun commands
local RM_cvNinjamode = CreateConVar("rm_ninja_mode", 0, cvar_flags_nsa)

local ResetTableNames = {RM_cvEnabled, RM_cvAllowTips, RM_cvAllowSounds, RM_cvAllowBlood, RM_cvGetUpDelay, RM_cvBaseDamage, RM_cvUseDeathFix, RM_cvDoorResistance, RM_cvDoorBreachPower, RM_cvBreathSpeed, RM_cvBreathScale, RM_cvPainFace, RM_cvCheckForSpace, RM_cvRagCam, RM_cvRagOnCommand, RM_cvDoorBreach, RM_cvRagFromExplosions, RM_cvPVP, RM_cvRagOnFal, RM_cvRagOnDamage, RM_cvRagOnDamageValue, RM_cvRagOnSpeed, RM_cvRagOnSpeedNoclip, RM_cvSpeedThreshold, RM_cvGetOutRagdoll, RM_cvGetOutThreshold, RM_cvRagDamage, RM_cvRagLimit, RM_cvRagScale, RM_cvAlwaysSSR, RM_cvRagdollForceMultiplier, RM_cvRagdollFlyingSpeed, RM_cvRollMultiplier, RM_cvAllowFlight, RM_cvAllowFlightAdmin, RM_cvBreakDoors, RM_cvAllowRolling, RM_cvBreathingRagdolls, RM_cvPreserveAmmo, RM_cvNinjamode}

--///////////////////////////////////////////////////////////
--           CLIENT CVARS AND GLOBAL VARIABLES             // 
--///////////////////////////////////////////////////////////
CreateClientConVar("rm_ragdollcolor_multi", "1", false, false)
local RM_VoiceType = CreateClientConVar("rm_voice", "1", true, false)
local RM_EnablePostProcessing = CreateClientConVar("rm_postprocessing", "1", true, false)
local RM_PP_Brightness = CreateClientConVar("rm_pp_brightness", "-0.1", true, false)
local RM_PP_Contrast = CreateClientConVar("rm_pp_contrast", "2", true, false)
local RM_PP_Colour = CreateClientConVar("rm_pp_colours", "0.1", true, false)
local RM_PP_BlurAlpha = CreateClientConVar("rm_pp_bluralpha", "0.2", true, false)
local RM_EnableCountDown = CreateClientConVar("rm_getupcountdown", "0", true, false)
local RM_FPRagDoll = CreateClientConVar("rm_fpragdoll", "1", true, false)
local RM_FPRagDollFreeLook = CreateClientConVar("rm_freelook", "1", true, false)
local RM_EnableHealth = CreateClientConVar("rm_showhealth", "1", true, false)
local RM_TPx = CreateClientConVar("rm_cam_x", "0", true, false)
local RM_TPy = CreateClientConVar("rm_cam_y", "100", true, false)
local RM_TPz = CreateClientConVar("rm_cam_z", "0", true, false)

local ClientResetTableNames = {RM_VoiceType, RM_EnablePostProcessing, RM_PP_Brightness, RM_PP_Contrast, RM_PP_Colour, RM_PP_BlurAlpha, RM_EnableCountDown, RM_FPRagDoll, RM_FPRagDollFreeLook, RM_EnableHealth, RM_TPx, RM_TPy, RM_TPz}

--///////////////////////////////////////////////////////////
--               PAIN\FREEFALL SOUND SYSTEM                // 
--///////////////////////////////////////////////////////////
local MalePainSounds = {Sound("vo/npc/male01/pain01.wav"), Sound("vo/npc/male01/pain02.wav"), Sound("vo/npc/male01/pain03.wav"), Sound("vo/npc/male01/pain04.wav"), Sound("vo/npc/male01/pain05.wav"), Sound("vo/npc/male01/pain06.wav"), Sound("vo/npc/male01/pain07.wav"), Sound("vo/npc/male01/pain08.wav"), Sound("vo/npc/male01/pain09.wav"),}

local MaleFreeFallSounds = {Sound("vo/npc/male01/help01.wav"), Sound("vo/npc/male01/watchout.wav"), Sound("vo/npc/male01/uhoh.wav"),}

local FemalePainSounds = {Sound("vo/npc/female01/pain01.wav"), Sound("vo/npc/female01/pain02.wav"), Sound("vo/npc/female01/pain03.wav"), Sound("vo/npc/female01/pain04.wav"), Sound("vo/npc/female01/pain05.wav"), Sound("vo/npc/female01/pain06.wav"), Sound("vo/npc/female01/pain07.wav"), Sound("vo/npc/female01/pain08.wav"), Sound("vo/npc/female01/pain09.wav"),}

local FemaleFreeFallSounds = {Sound("vo/npc/female01/help01.wav"), Sound("vo/npc/female01/watchout.wav"), Sound("vo/npc/female01/uhoh.wav"),}

local CombineFreeFallSounds = {Sound("npc/combine_soldier/vo/inbound.wav"), Sound("npc/combine_soldier/vo/coverhurt.wav"),}

local CombinePainSounds = {Sound("npc/combine_soldier/pain1.wav"), Sound("npc/combine_soldier/pain2.wav"), Sound("npc/combine_soldier/pain3.wav"),}

local function RM_RagSound(ply)
    local VoiceType = "man"

    if string.find(ply:GetModel(), "alyx.mdl") or string.find(ply:GetModel(), "mossman.mdl") or string.find(ply:GetModel(), "mossman_arctic.mdl") or string.find(ply:GetModel(), "p2_chell.mdl") or string.find(ply:GetModel(), "female_") then
        VoiceType = "woman"
    end

    if string.find(ply:GetModel(), "combine") or string.find(ply:GetModel(), "police.mdl") then
        VoiceType = "combine"
    end

    ply.RM_PrefVoice = RM_VoiceType:GetInt()

    if RM_cvAllowSounds:GetBool() then
        if ply.RM_PrefVoice > 0 then
            local CustomVoiceType = {"man", "woman", "combine"}

            VoiceType = CustomVoiceType[ply.RM_PrefVoice]
        end

        if VoiceType == "man" then
            local rndmsnd = math.random(1, #MalePainSounds)
            local randomSound = MalePainSounds[rndmsnd]
            ply:EmitSound(randomSound)
        end

        if VoiceType == "woman" then
            local rndmsnd = math.random(1, #FemalePainSounds)
            local randomSound = FemalePainSounds[rndmsnd]
            ply:EmitSound(randomSound)
        end

        if VoiceType == "combine" then
            local rndmsnd = math.random(1, #CombinePainSounds)
            local randomSound = CombinePainSounds[rndmsnd]
            ply:EmitSound(randomSound)
        end
    end
end

local function RM_FreeFallSound(ply)
    local VoiceType = "man"

    if string.find(ply:GetModel(), "alyx.mdl") or string.find(ply:GetModel(), "mossman.mdl") or string.find(ply:GetModel(), "female_") then
        VoiceType = "woman"
    end

    if string.find(ply:GetModel(), "combine") or string.find(ply:GetModel(), "police.mdl") then
        VoiceType = "combine"
    end

    ply.RM_PrefVoice = RM_VoiceType:GetInt()

    if RM_cvAllowSounds:GetBool() and ply.RM_PrefVoice > 0 then
        local CustomVoiceType = {"man", "woman", "combine"}

        VoiceType = CustomVoiceType[ply.RM_PrefVoice]

        if VoiceType == "man" then
            local rndmsnd = math.random(1, #MaleFreeFallSounds)
            local randomSound = MaleFreeFallSounds[rndmsnd]
            ply:EmitSound(randomSound)
        end

        if VoiceType == "woman" then
            local rndmsnd = math.random(1, #FemaleFreeFallSounds)
            local randomSound = FemaleFreeFallSounds[rndmsnd]
            ply:EmitSound(randomSound)
        end

        if VoiceType == "combine" then
            local rndmsnd = math.random(1, #CombineFreeFallSounds)
            local randomSound = CombineFreeFallSounds[rndmsnd]
            ply:EmitSound(randomSound)
        end
    end
end

--///////////////////////////////////////////////////////////
--                BASIC FUNCTIONS (SERVER)                 // 
--///////////////////////////////////////////////////////////
local function RM_SendMessage(user, text, delay)
    if CLIENT then return end

    if RM_cvAllowTips:GetBool() then
        user:SendLua("GAMEMODE:AddNotify(\"" .. text .. "\", NOTIFY_GENERIC, " .. delay .. ")")
    end
end

local function RM_CheckDeleteRagdoll(ent)
    if CLIENT then return end

    if ent and ent:IsPlayer() and ent.RM_Ragdoll and IsValid(ent.RM_Ragdoll) then
        ent.RM_Ragdoll:Remove()
        ent.RM_Ragdoll = nil
        ent.RM_IsRagdoll = false
    end
end

--///////////////////////////////////////////////////////////
--               GENERAL PURPOSE FUNCTIONS                 // 
--///////////////////////////////////////////////////////////
local function RM_HasSpace(ent, pos, curPos)
    if CLIENT then return end

    local trace = {
        start = pos,
        endpos = pos,
        mins = Vector(ent:OBBMins().x - 3, ent:OBBMins().y - 3, 0),
        maxs = Vector(ent:OBBMaxs().x + 3, ent:OBBMaxs().y + 3, ent:OBBMaxs().z + 1),
        filter = ent.RM_Ragdoll
    }

    if not util.TraceHull(trace).Hit then return true end
end

local function RM_FindSpawnLocation(ent, curPos)
    if CLIENT then return end
    local pos = curPos

    if RM_HasSpace(ent, pos) then
        return pos
    else
        local tries = 0

        while tries < 100 do
            tries = tries + 1
            pos = curPos + Vector(tries * 2, 0, 0)
            if RM_HasSpace(ent, pos, curPos) then return pos end
            pos = curPos + Vector(tries * 2, 0, 0)
            if RM_HasSpace(ent, pos, curPos) then return pos end
            pos = curPos + Vector(0, tries * 2, 0)
            if RM_HasSpace(ent, pos, curPos) then return pos end
            pos = curPos + Vector(0, tries * 2, 0)
            if RM_HasSpace(ent, pos, curPos) then return pos end
        end

        return curPos
    end
end

local function RM_BlastThatDoor(ent, rag)
    local Model, Position, Angle, Material, Skin = ent:GetModel(), ent:GetPos(), ent:GetAngles(), ent:GetMaterial(), ent:GetSkin()
    sound.Play("Wood_Crate.Break", Position, 60, 100)
    sound.Play("Wood_Furniture.Break", Position, 60, 100)
    ent:Fire("open", "", 0)
    ent:Fire("kill", "", 0.1)

    if Model and Position and Angle then
        local Replacement = ents.Create("prop_physics")
        Replacement:SetModel(Model)
        Replacement:SetPos(Position)
        Replacement:SetAngles(Angle)

        if Material then
            Replacement:SetMaterial(Material)
        end

        if Skin then
            Replacement:SetSkin(Skin)
        end

        Replacement:Spawn()
        Replacement:Activate()
        Replacement:GetPhysicsObject():ApplyForceCenter(Vector(rag:GetVelocity() * RM_cvDoorBreachPower:GetFloat()))
        --[[timer.Simple(3, function()
            if IsValid(Replacement) then
                Replacement:SetCollisionGroup(COLLISION_GROUP_WEAPON)
            end
        end)]]
    end
end

local BrokenDoors = {}

hook.Add("ShouldCollide", "RM_DoorCollisionCheck", function(ent1, ent2)
    if CLIENT then return true end
    if not RM_cvDoorBreach:GetBool() then return true end

    if ent1:GetClass() == "prop_ragdoll" and ent1:GetVelocity():Length() > RM_cvDoorResistance:GetFloat() then
        local class = ent2:GetClass()
        if table.HasValue(BrokenDoors, ent2) then return true end

        if (class == "func_door") or (class == "func_door_rotating") or (class == "prop_door_rotating") or (class == "prop_door") then
            local traceEnd = ent2:GetPos() - ent1:GetPos()

            if traceEnd:Length() <= 60 then
                local trace = util.QuickTrace(ent1:GetPos(), traceEnd, ent1)

                if trace.Entity == ent2 then
                    table.insert(BrokenDoors, ent2)
                    RM_BlastThatDoor(ent2, ent1)
                end
            end
        end

        return true
    end
end)

local function SetColor(Entity, color, ply)
    if SERVER then
        net.Start("RM_SendToRagdollClient")

        net.WriteTable({Entity, color})

        net.Send(ply)
    end

    Entity.GetPlayerColor = function() return Vector(color.r / 255, color.g / 255, color.b / 255) end

    if SERVER then
        duplicator.StoreEntityModifier(Entity, "rm_ragdolcolor", color)
    end
end

duplicator.RegisterEntityModifier("rm_ragdolcolor", SetColour)

net.Receive("RM_SetupBodyGroups", function()
    if SERVER then return end

    if LocalPlayer():GetNWBool("RM_IsRagdoll") then
        local color = net.ReadVector()
        SetColor(LocalPlayer():GetNWEntity("RM_ragdoll"), Color(color.x * 255, color.y * 255, color.z * 255), LocalPlayer())

        for k, v in pairs(LocalPlayer():GetBodyGroups()) do
            LocalPlayer():GetNWEntity("RM_ragdoll"):SetBodygroup(v.id, LocalPlayer():GetBodygroup(v.id))
        end

        LocalPlayer():GetNWEntity("RM_ragdoll"):SetSkin(LocalPlayer():GetSkin())
    end
end)

local function RM_RagDolizePlayer(ent)
    if CLIENT then return end

    if ent ~= nil and RM_cvEnabled:GetBool() and ent.RM_Died ~= true then
        --RM_CheckDeleteRagdoll ( ent )
        --Bugproof stuff
        if ent.RM_RagdollStartSpeed == nil then
            ent.RM_RagdollStartSpeed = Vector(0, 0, 0)
        end

        ent:DropObject() --Drop carried props

        if ent:InVehicle() then
            ent:ExitVehicle()
        else
            ent.RM_RagdollStartSpeed = ent:GetVelocity()
        end

        if ent.RM_IsRagdoll ~= true and ent:Alive() then
            ent:SetNoDraw(true)
            --ent:Flashlight ( false )
            ent.RM_Attacker = ent
            ent.LastHealth = ent:Health()
            ent.LastArmor = ent:Armor()
            ent.RM_IsRagdoll = true
            ent.RM_SoundTimer = 1
            ent.RM_RagTime = 0
            ent.RM_Color = ent:GetPlayerColor()
            RM_CheckDeleteRagdoll(ent)
            local ragdoll = ents.Create("prop_ragdoll")
            ent.RM_Ragdoll = ragdoll
            ent.RM_Ragdoll:SetCustomCollisionCheck(true)
            ent.RM_Ragdoll:SetPos(ent:GetPos())
            ent.RM_Ragdoll:SetModel(ent:GetModel())
            ent.RM_Ragdoll:SetAngles(Angle(ent:GetAngles().p, ent:GetAngles().y, ent:GetAngles().r))
            ent.RM_Ragdoll:Spawn()
            --
            --SetColor(ent.RM_Ragdoll,  Color(ent.RM_Color.x*255, ent.RM_Color.y*255, ent.RM_Color.z*255), ent )
            --for k,v in pairs(ent:GetBodyGroups()) do
            --	ent.RM_Ragdoll:SetBodygroup(v.id,ent:GetBodygroup(v.id))
            --end
            --
            --ent.RM_Ragdoll:SetSkin(ent:GetSkin())
            --
            ent:SetNWBool("RM_IsRagdoll", true)
            ent:SetNWEntity("RM_ragdoll", ent.RM_Ragdoll)
            ent:SetNWBool("RM_isRagdoll", true)
            ent.RM_Ragdoll:SetPhysicsAttacker(ent)
            --if RM_cvDoorBreach:GetBool() then						--Find all doors and set SetCustomCollisionCheck(true) for them. Not necessary 
            --local func_doors=ents.FindByClass( "func_door" )
            --	local func_door_rotatings=ents.FindByClass( "func_door_rotating" )
            --	local prop_door_rotatings=ents.FindByClass( "prop_door_rotating" )
            --	local prop_doors=ents.FindByClass( "prop_door" )
            --	local doortable = {}
            --
            --	table.Merge(doortable, func_doors )
            --	table.Merge(doortable, func_door_rotatings )
            --	table.Merge(doortable, prop_door_rotatings )
            --	table.Merge(doortable, prop_doors )
            --	
            --	ent.RM_Ragdoll:SetCustomCollisionCheck(true)
            --	ent.RM_Ragdoll:CollisionRulesChanged()
            --	for k, door in pairs(doortable) do
            --			door:SetCustomCollisionCheck(true)
            --			door:CollisionRulesChanged()
            --	end
            --	
            --end
            -- Setup the bones  
            local bones = ent.RM_Ragdoll:GetPhysicsObjectCount()

            -- There should be less than 128 bones for any ragdoll  
            for i = 1, bones - 1 do
                -- This is the physics object of one of the ragdoll's bones  
                local bone = ent.RM_Ragdoll:GetPhysicsObjectNum(i)

                if bone:IsValid() then
                    -- This gets the position and angles of the entity bone corresponding to the above physics bone  
                    local bonepos = ent:GetBonePosition(ent.RM_Ragdoll:TranslatePhysBoneToBone(i))
                    local bonematrix = ent:GetBoneMatrix(ent.RM_Ragdoll:TranslatePhysBoneToBone(i))
                    local boneang = bonematrix:GetAngles()
                    -- All we need to do is set the bones position and angle  
                    bone:SetPos(bonepos)
                    bone:SetAngles(boneang)
                    bone:SetVelocity(ent.RM_RagdollStartSpeed)
                end
            end

            --[[local bones = ent.RM_Ragdoll:GetPhysicsObjectCount()
            for i=0,bones-1 do
                ent.RM_Ragdoll:GetPhysicsObjectNum(i):SetVelocity(ent.RM_RagdollStartSpeed) --ent:GetVelocity() )
                ent.RM_Ragdoll:GetPhysicsObjectNum(i):AddAngleVelocity( Vector( math.random(-1000,1000), math.random(-1000,1000), math.random(-1000,1000)) )
            end]]
            ent:AllowFlashlight(false)
            --save weapons
            wepclips1 = {}
            wepclips2 = {}
            weps = {}

            for k, v in pairs(ent:GetWeapons()) do
                table.insert(weps, v:GetClass())
                table.insert(wepclips1, v:Clip1())
                table.insert(wepclips2, v:Clip2())
            end

            ent.RM_WeaponData = weps
            --save ammo
            cammo = {}
            cammon = {}

            for k, v in pairs(ent:GetWeapons()) do
                table.insert(cammon, v:GetPrimaryAmmoType())
                table.insert(cammo, ent:GetAmmoCount(v:GetPrimaryAmmoType()))
            end

            for k, v in pairs(ent:GetWeapons()) do
                table.insert(cammon, v:GetSecondaryAmmoType())
                table.insert(cammo, ent:GetAmmoCount(v:GetSecondaryAmmoType()))
            end

            ent.RM_AmmoCount = cammo
            ent.RM_AmmoNames = cammon
            ent.RM_Clips1 = wepclips1
            ent.RM_Clips2 = wepclips2

            --save last selected weapon
            if ent:GetActiveWeapon():IsValid() then
                ent.RM_LastWeapon = ent:GetActiveWeapon():GetClass()
            end

            --done with saving
            ent:StripWeapons()
            ent:Spectate(OBS_MODE_CHASE)
            ent:SpectateEntity(ragdoll)
            ent:SetNoTarget(true)

            --ent:SetNoDraw ( false )
            timer.Simple(0.1, function()
                net.Start("RM_SetupBodyGroups")
                net.WriteVector(ent.RM_Color)
                net.Send(ent)
            end)

            ent:SetPos(ent.RM_Ragdoll:GetPos())
        end
    end
end

local function RM_UnRagDolizePlayer(ent, doreset)
    if CLIENT then return end
    if not IsValid(ent) or not RM_cvEnabled:GetBool() or not ent:IsPlayer() or not ent.RM_IsRagdoll or ent:Health() <= 0 then return end

    if IsValid(ent.RM_RConstraint) then
        ent.RM_RConstraint:Remove()
    end

    if IsValid(ent.RM_LConstraint) then
        ent.RM_LConstraint:Remove()
    end

    if IsValid(ent.RM_GrabbedItemR) then
        ent.RM_GrabbedItemR = nil
    end

    if IsValid(ent.RM_GrabbedItemL) then
        ent.RM_GrabbedItemL = nil
    end

    local ragdoll = ent.RM_Ragdoll
    local RM_RagPos = Vector(0, 0, 0)
    local PlayerVelocity = Vector(0, 0, 0)
    local PlayerEyeAngle = Vector(0, 0, 0)

    if ent.RM_RagTime >= RM_cvGetUpDelay:GetFloat() + 1 then
        ent.RM_IsRagdoll = false
        PlayerEyeAngle = ent:GetAngles()

        -- now to things what can only be done with valid existing ragdoll
        if IsValid(ragdoll) then
            RM_RagPos = ent.RM_Ragdoll:GetPos()
            RM_RagPos.z = RM_RagPos.z + 10
            PlayerVelocity = ent.RM_Ragdoll:GetVelocity()

            if doreset == 1 and RM_cvNinjamode:GetBool() then
                local RM_EfData = EffectData()
                local tmelon = ents.Create("prop_physics")
                tmelon:SetPos(ragdoll:GetPos())
                tmelon:SetModel("models/props_junk/watermelon01.mdl")
                tmelon:Spawn()
                tmelon:Activate()
                ent:AddCleanup("Props", tmelon)
                RM_EfData:SetEntity(tmelon)
                util.Effect("entity_remove", RM_EfData, true, true)
            end
        end

        ent:Spawn()
        ent:SetNWBool("RM_IsRagdoll", false)
        ent:SetSuppressPickupNotices(true)
        ent:StripWeapons()
        cweps = {}

        for k, v in pairs(ent:GetWeapons()) do
            table.insert(cweps, v:GetClass())
        end

        weps = ent.RM_WeaponData

        for k, v in pairs(weps) do
            ent:Give(v)
        end

        ent:SelectWeapon(ent.RM_LastWeapon)

        --Preserver ammo
        if RM_cvPreserveAmmo:GetBool() then
            wepclips1 = ent.RM_Clips1
            wepclips2 = ent.RM_Clips2

            for k, v in pairs(ent:GetWeapons()) do
                v:SetClip1(wepclips1[k])
                v:SetClip2(wepclips2[k])
            end

            cammo = ent.RM_AmmoCount
            cammon = ent.RM_AmmoNames

            for k, v in pairs(ent:GetWeapons()) do
                table.insert(cweps, v:GetClass())
            end

            for k, v in pairs(cammon) do
                ent:SetAmmo(cammo[k], cammon[k])
            end
        end

        ent:SetSuppressPickupNotices(false)

        if IsValid(ragdoll) then
            if doreset ~= 1 then
                if RM_cvCheckForSpace:GetBool() then
                    ent:SetPos(RM_FindSpawnLocation(ent, RM_RagPos))
                else
                    ent:SetPos(RM_RagPos)
                end
            end

            if doreset == 1 then
                RM_SendMessage(ent, "Вы были удалены!", 3)
            end
        else
            RM_SendMessage(ent, "Ты потерял своё тело! Так держать!", 3) --have NO idea how this could happen... well, actually I HAVE.
        end

        ent:SetHealth(ent.LastHealth)
        ent:SetArmor(ent.LastArmor)
        ent:SetEyeAngles(PlayerEyeAngle)
        ent:SetVelocity(PlayerVelocity)
        ent:SetNoTarget(false)
        ent.RM_Ragdoll = nil
        RM_CheckDeleteRagdoll(ent)
    end
end

--///////////////////////////////////////////////////////////
--              PLAYER INTERACTION FUNCTIONS               // 
--///////////////////////////////////////////////////////////
if SERVER then
    local function RM_FindClosestEnt(ply, handpos, OwnItem)
        local closest = 10000
        local closestEnt = nil
        local CloseEnts = ents.FindInSphere(handpos, 10)

        for i, e in pairs(CloseEnts) do
            if IsValid(e:GetPhysicsObject()) then
                if e == ply.RM_Ragdoll or e:GetClass() == "predicted_viewmodel" or not IsValid(e) or e:IsPlayer() or e == OwnItem or not IsValid(e:GetPhysicsObject()) or e:GetClass() ~= "prop_physics" or e:GetPhysicsObject():GetMass() > RM_cvMaxCarryWeight:GetFloat() then continue end

                if (e:GetPos() - handpos):LengthSqr() < closest then
                    closest = (e:GetPos() - handpos):LengthSqr()
                    closestEnt = e
                end
            end
        end

        return closestEnt
    end

    --KeyPress//
    local function RM_KeyPressed(ply, key)
        if key == IN_JUMP then
            RM_UnRagDolizePlayer(ply, 0)
        end

        if not ply.RM_IsRagdoll or not IsValid(ply.RM_Ragdoll) then return end

        if RM_cvAllowItemGrab:GetBool() then
            if key == IN_SPEED and ply.ReachRight then
                local handpos = ply.RM_Ragdoll:GetBonePosition(ply.RM_Ragdoll:LookupBone("ValveBiped.Bip01_R_Hand"))

                if IsValid(ply.RM_RConstraint) then
                    ply.RM_RConstraint:Remove()

                    if IsValid(ply.RM_GrabbedItemR) then
                        ply.RM_GrabbedItemR = nil
                    end
                else
                    local ClosestEnt = RM_FindClosestEnt(ply, handpos, ply.RM_GrabbedItemL)

                    if IsValid(ClosestEnt) then
                        ClosestEnt:SetPos(ply.RM_Ragdoll:GetPhysicsObjectNum(ply.RM_Ragdoll:TranslateBoneToPhysBone(ply.RM_Ragdoll:LookupBone("ValveBiped.Bip01_R_Hand"))):GetPos())
                        ply.RM_RConstraint = constraint.Weld(ClosestEnt, ply.RM_Ragdoll, 0, ply.RM_Ragdoll:TranslateBoneToPhysBone(ply.RM_Ragdoll:LookupBone("ValveBiped.Bip01_R_Hand")), RM_cvRagdollGrip:GetFloat(), false, false)
                        --ply.RM_RConstraint=constraint.Rope( ClosestEnt, ply.RM_Ragdoll, 0, ply.RM_Ragdoll:TranslateBoneToPhysBone(ply.RM_Ragdoll:LookupBone("ValveBiped.Bip01_R_Hand" )),
                        --ClosestEnt:WorldToLocal(util.TraceLine({handpos,ClosestEnt:GetPos(),ply.RM_Ragdoll,MASK_SOLID,COLLISION_GROUP_NONE,true}).HitPos),
                        --ply.RM_Ragdoll:WorldToLocal(util.TraceLine({ClosestEnt:GetPos(),handpos,ClosestEnt,MASK_SOLID,COLLISION_GROUP_NONE,true}).HitPos),
                        --(ClosestEnt:GetPos()-handpos):Length(),0,10
                        --,0,"brick/brickwall003d", true)
                        ply.RM_GrabbedItemR = ClosestEnt
                    end
                end
            end

            if key == IN_SPEED and ply.ReachLeft then
                local handpos = ply.RM_Ragdoll:GetBonePosition(ply.RM_Ragdoll:LookupBone("ValveBiped.Bip01_L_Hand"))

                if IsValid(ply.RM_LConstraint) then
                    ply.RM_LConstraint:Remove()

                    if IsValid(ply.RM_GrabbedItemL) then
                        ply.RM_GrabbedItemL = nil
                    end
                else
                    local ClosestEnt = RM_FindClosestEnt(ply, handpos, ply.RM_GrabbedItemR)

                    if IsValid(ClosestEnt) then
                        ClosestEnt:SetPos(ply.RM_Ragdoll:GetPhysicsObjectNum(ply.RM_Ragdoll:TranslateBoneToPhysBone(ply.RM_Ragdoll:LookupBone("ValveBiped.Bip01_L_Hand"))):GetPos())
                        ply.RM_LConstraint = constraint.Weld(ClosestEnt, ply.RM_Ragdoll, 0, ply.RM_Ragdoll:TranslateBoneToPhysBone(ply.RM_Ragdoll:LookupBone("ValveBiped.Bip01_L_Hand")), 0, false, false)
                        ply.RM_GrabbedItemL = ClosestEnt
                    end
                end
            end
        end

        --if key==IN_SPEED and ply.ReachLeft then
        --	local CloseEnts = ents.FindInSphere( ply.RM_Ragdoll:GetPhysicsObjectNum(ply.RM_Ragdoll:TranslateBoneToPhysBone ( 17 )):GetPos(), 9)
        --	
        --	constraint.Weld( ply.RM_Ragdoll, , 17, 0, 4000, true, false )
        --end
        if key == IN_ATTACK then
            ply.ReachLeft = true
        end

        if key == IN_ATTACK2 then
            ply.ReachRight = true
        end

        if RM_cvAllowRolling:GetBool() then
            if key == IN_MOVELEFT then
                ply.RM_RollLeft = true
                ply.RM_Roll = true
            end

            if key == IN_MOVERIGHT then
                ply.RM_RollRight = true
                ply.RM_Roll = true
            end

            if key == IN_FORWARD then
                ply.RM_RollForward = true
                ply.RM_Roll = true
            end

            if key == IN_BACK then
                ply.RM_RollBack = true
                ply.RM_Roll = true
            end
        end

        if (key == IN_DUCK) and (RM_cvAllowFlight:GetBool() or (RM_cvAllowFlightAdmin:GetBool() and ply:IsAdmin())) then
            ply.ragdollFlying = true
        end
    end

    --KeyRelease//
    local function RM_KeyReleased(ply, key)
        if key == IN_DUCK then
            ply.ragdollFlying = false
        end

        if key == IN_ATTACK then
            ply.ReachLeft = false
        end

        if key == IN_ATTACK2 then
            ply.ReachRight = false
        end

        if key == IN_MOVELEFT then
            ply.RM_RollLeft = false
        end

        if key == IN_MOVERIGHT then
            ply.RM_RollRight = false
        end

        if key == IN_FORWARD then
            ply.RM_RollForward = false
        end

        if key == IN_BACK then
            ply.RM_RollBack = false
        end
    end

    hook.Add("KeyPress", "RM_KeyPressedHook", RM_KeyPressed)
    hook.Add("KeyRelease", "RM_KeyReleasedHook", RM_KeyReleased)
end

--///////////////////////////////////////////////////////////
--               PLAYERS RAGDOLL EFFECTS                  // 
--///////////////////////////////////////////////////////////
local hitgroups = {"HITGROUP_STOMACH", "HITGROUP_CHEST", "HITGROUP_RIGHTSHOULDER", "HITGROUP_LEFTSHOULDER", "HITGROUP_LEFTARM", "HITGROUP_LEFTHAND", "HITGROUP_RIGHTARM", "HITGROUP_RIGHTHAND", "HITGROUP_RIGHTTHIGH", "HITGROUP_RIGHTLEG", "HITGROUP_HEAD", "HITGROUP_LEFTTHIGH", "HITGROUP_LEFTLEG", "HITGROUP_LEFTFOOT", "HITGROUP_RIGHTFOOT"}

hook.Add("EntityTakeDamage", "RM_RagEffects", function(ent, dmginfo)
    if CLIENT then return end
    if not RM_cvEnabled:GetBool() then return end
    local inf = dmginfo:GetInflictor()
    local att = dmginfo:GetAttacker()
    local dmgamount = dmginfo:GetDamage()

    for k, v in pairs(player.GetAll()) do
        if not v.RM_Ragdoll == ent or not v.RM_IsRagdoll or not IsValid(v.RM_Ragdoll) then continue end
        --////////////////////////////////////
        --	Find physobj that took damage	//
        --////////////////////////////////////
        local dmgpos = dmginfo:GetDamagePosition()
        local PhysObjNum = -1 --hitbox that took damage, access the physobj with GetPhysicsObjectNum(PhysObjNum)
        local closestDist = 100000

        for i = 0, 14 do
            local phys = v.RM_Ragdoll:GetPhysicsObjectNum(i)
            if not IsValid(phys) then continue end

            if (dmgpos - phys:GetPos()):LengthSqr() < closestDist then
                closestDist = (dmgpos - phys:GetPos()):LengthSqr()
                PhysObj = phys
                PhysObjNum = i
            end
        end

        local hitgroup = hitgroups[PhysObjNum + 1]

        --////////////////////////////////////////
        --	Scale Damage depending on physobj	//
        --////////////////////////////////////////
        if RM_cvHitGroupDamage:GetBool() then
            local hitGroupMul = 1

            if hitgroup == "HITGROUP_STOMACH" or hitgroup == "HITGROUP_CHEST" then
                hitGroupMul = 1
            elseif hitgroup == "HITGROUP_RIGHTSHOULDER" or hitgroup == "HITGROUP_LEFTSHOULDER" then
                hitGroupMul = 0.75
            elseif hitgroup == "HITGROUP_RIGHTARM" or hitgroup == "HITGROUP_LEFTARM" or hitgroup == "HITGROUP_RIGHTTHIGH" or hitgroup == "HITGROUP_LEFTTHIGH" then
                hitGroupMul = 0.66
            elseif hitgroup == "HITGROUP_RIGHTLEG" or hitgroup == "HITGROUP_LEFTLEG" then
                hitGroupMul = 0.5
            elseif hitgroup == "HITGROUP_LEFTHAND" or hitgroup == "HITGROUP_RIGHTHAND" or hitgroup == "HITGROUP_LEFTFOOT" or hitgroup == "HITGROUP_RIGHTFOOT" then
                hitGroupMul = 0.33
            elseif hitgroup == "HITGROUP_HEAD" then
                hitGroupMul = 2
            end

            dmgamount = dmgamount * hitGroupMul
        end

        --////////////////////////////////////
        --		Rest of the stuff	    	//
        --////////////////////////////////////
        --noignite
        if ent:IsOnFire() then
            ent:Extinguish()
        end

        --Bloody script!!!		
        if RM_cvPainFace:GetBool() and v:Alive() then
            RandomFlex(v.RM_Ragdoll)
        end

        if RM_cvAllowBlood:GetBool() then
            local norm = v.RM_Ragdoll:GetVelocity():GetNormalized()
            norm:Normalize()
            util.Decal("Blood", dmgpos + norm, dmgpos - norm)
        end

        --AAAH!!!		
        if dmgamount > 1 and v.RM_SoundTimer > 0 and v.RM_Died ~= true then
            RM_RagSound(ent)
            v.RM_SoundTimer = 0
        end

        if not RM_cvRagDamage:GetBool() then continue end
        -- RAGDOLL DAMAGE D:
        local rmtScale = 1

        if att:IsPlayer() then
            if RM_cvPVP:GetBool() and v ~= att then
                rmtScale = RM_cvRagScale:GetFloat() -- Attacked by player - deal normal damage
                v.RM_Attacker = att
                v.RM_Inflictor = inf
            else
                rmtScale = 0 -- Attacked by player with NOPVP - deal no damage
            end

            if v == att then
                rmtScale = RM_cvRagScale:GetFloat() -- Attacked by itself - deal normal damage
                v.RM_Attacker = att
                v.RM_Inflictor = inf
            end
        else
            rmtScale = RM_cvRagScale:GetFloat() / 10 -- Attacked by something like world. Deal 1/10 of damage.
        end

        local rmtDamage = dmgamount * rmtScale
        local rmtHealth = v.LastHealth - rmtDamage

        -- time to really DIE
        if rmtHealth < 1 then
            rmtHealth = 0
            local RM_RagPos = v.RM_Ragdoll:GetPos()
            v:SetPos(RM_RagPos)

            if v.RM_Died ~= true then
                v:Kill()
            end
        end

        v:SetHealth(rmtHealth)
        v.LastHealth = rmtHealth
    end
end)

--///////////////////////////////////////////////////////////
--                 NON PLAYER INTERACTION                  // 
--///////////////////////////////////////////////////////////
local function RagOnDamage(ent, dmginfo)
    if CLIENT then return end
    local inflictor = dmginfo:GetInflictor()
    local attacker = dmginfo:GetAttacker()
    local amount = dmginfo:GetDamage()
    if not RM_cvEnabled:GetBool() then return end

    --Are both the ragdoll and the player alive?
    if ent:IsPlayer() and not ent.RM_Died and not ent:InVehicle() then
        svector = ent:GetVelocity()
        ent.RM_RagdollStartSpeed = ent:GetVelocity()

        -- Must not be ragdoll
        if not ent.RM_IsRagdoll then
            --Fall Damage
            if (dmginfo:IsFallDamage() and RM_cvRagOnFal:GetBool()) or (amount > RM_cvRagOnDamageValue:GetFloat() and RM_cvRagOnDamage:GetBool()) or (RM_cvRagFromExplosions:GetBool() and dmginfo:IsExplosionDamage()) then
                if attacker:IsPlayer() then
                    if RM_cvPVP:GetBool() and ent ~= attacker then
                        RM_RagDolizePlayer(ent)
                        ent.RM_Attacker = attacker
                        ent.RM_Inflictor = inflictor
                    end

                    if ent == attacker and RM_cvRagDamage:GetBool() then
                        ent:SetHealth(ent:Health() - amount)
                        RM_RagDolizePlayer(ent)
                        ent.RM_Attacker = attacker
                        ent.RM_Inflictor = inflictor
                    elseif RM_cvRagFromExplosions:GetBool() then
                        RM_RagDolizePlayer(ent)
                        ent.RM_Attacker = attacker
                        ent.RM_Inflictor = inflictor
                    end
                else
                    if attacker:IsNPC() then
                        RM_RagDolizePlayer(ent)
                        ent.RM_Attacker = attacker --inflictor
                        ent.RM_Inflictor = inflictor
                    else
                        RM_RagDolizePlayer(ent)
                        ent.RM_Attacker = ent
                        ent.RM_Inflictor = inflictor
                    end
                end
            end
            --Must be a ragdoll
        else
            if not IsValid(ent.RM_Ragdoll) then return end

            if attacker:IsPlayer() or attacker:IsNPC() then
                --fly away code--
                local bones = ent.RM_Ragdoll:GetPhysicsObjectCount()

                if dmginfo:IsExplosionDamage() then
                    for i = 0, bones - 1 do
                        ent.RM_Ragdoll:GetPhysicsObjectNum(i):ApplyForceCenter((ent:GetPos() - dmginfo:GetDamagePosition()):GetNormalized() * dmginfo:GetDamage() * 25 * RM_cvRagdollForceMultiplier:GetFloat()) --ent:GetVelocity() )
                    end
                else
                    local mydamage = dmginfo:GetDamage()

                    --clamp damage
                    if mydamage > 200 then
                        mydamage = 200
                    end

                    local force = (ent:GetPos() - attacker:GetPos()):GetNormalized() * mydamage * 5 * RM_cvRagdollForceMultiplier:GetFloat()

                    for i = 0, bones - 1 do
                        ent.RM_Ragdoll:GetPhysicsObjectNum(i):ApplyForceCenter(force) --ent:GetVelocity() )
                    end
                end
            end

            if not RM_cvRagDamage:GetBool() then return end
            dmginfo:ScaleDamage(RM_cvBaseDamage:GetFloat())
            local rmtScale = RM_cvRagScale:GetFloat()
            local rmtDamage = dmginfo:GetDamage() * rmtScale
            local rmtHealth = ent.LastHealth - rmtDamage
            ent:SetHealth(rmtHealth)
            ent.LastHealth = rmtHealth

            -- time to really DIE
            if rmtHealth < 1 then
                rmtHealth = 0
                local RM_RagPos = ent.RM_Ragdoll:GetPos()
                ent:SetPos(RM_RagPos)

                if not ent.RM_Died then
                    ent:Kill()
                end
            end
        end
    end
end

hook.Add("EntityTakeDamage", "RM_RagOnFall", RagOnDamage)

hook.Add("PlayerSpawn", "RM_OnSpawn", function(ply)
    if CLIENT then return end
    --ply.RM_Ragdoll = nil
    ply:SetNWBool("JustSpawned", true)

    timer.Simple(1, function()
        ply:SetNWBool("JustSpawned", false)
    end)

    ply:SetNWBool("RM_IsRagdoll", false)
    ply:SetNWBool("RM_PPON", false)
    ply:SetNWEntity("RM_ragdoll", nil)
    ply:SetNWBool("RM_isRagdoll", false)
    ply:SetNWInt("RM_waitTime", 0)
    RM_CheckDeleteRagdoll(ply)
    ply.RM_IsRagdoll = false
    ply.RM_Died = false

    if ply.RM_Tip_Start ~= true then
        RM_SendMessage(ply, "Этот сервер использует RagMod " .. RM_Version .. "!", 5) --- Use rm_help in console for more information", 10 )
        --RM_SendMessage ( ply , "If you got no idea how to work with RagMod - type rm_help in console", 10 )
        ply.RM_Tip_Start = true
    end
end)

local function RM_PlayerDies(ply, weapon, killer)
    if CLIENT then return end
    ply:SetNWBool("RM_IsRagdoll", false)
    ply:SetNWBool("RM_PPON", true)

    if ply.RM_IsRagdoll then
        if RM_cvUseDeathFix:GetBool() then
            --- RAGDOLL KILLED BY PLAYER
            if ply.RM_Attacker:IsPlayer() then
                if ply.RM_Attacker ~= ply then
                    if ply.RM_Inflictor == nil then
                        ply.RM_Inflictor = ply.RM_Attacker
                    end

                    net.Start("RM_PlayerKilledByPlayer") --net.FTW! We are done with this umsg crap.  64KB baby!
                    net.WriteEntity(ply)
                    net.WriteString(ply.RM_Inflictor:GetClass())
                    net.WriteEntity(ply.RM_Attacker)
                    net.Broadcast()
                    --umsg.Start( "RM_PlayerKilledByPlayer" ) 				
                    --	umsg.Entity( ply )
                    --	umsg.String( ply.RM_Inflictor:GetClass() )
                    --	umsg.Entity( ply.RM_Attacker )
                    --umsg.End()
                    ply.RM_Attacker:AddFrags(1)
                    ply:AddFrags(1) -- add frags because this is not actually suicide
                end

                --- RAGDOLL "SUICIDE"
                if ply.RM_Attacker == ply then
                    net.Start("RM_PlayerKilledSelf")
                    net.WriteEntity(ply)
                    net.Broadcast()
                    Msg(ply.RM_Attacker:Nick() .. " is a killer \n")
                    --umsg.Start( "RM_PlayerKilledSelf" ) 
                    --	umsg.Entity( ply )
                    --umsg.End()
                    MsgAll(ply:Nick() .. " suicide!\n")
                end
            end

            --- RAGDOLL KILLED BY NPC
            if ply.RM_Attacker:IsNPC() then
                Msg(ply.RM_Attacker:GetClass() .. " is a killer \n")
                net.Start("RM_PlayerKilled")
                net.WriteEntity(ply)
                net.WriteString(ply.RM_Inflictor:GetClass())
                net.WriteString(ply.RM_Attacker:GetClass())
                net.Broadcast()
                --	umsg.Start( "RM_PlayerKilled" )
                --		umsg.Entity( ply )
                --		umsg.String( ply.RM_Inflictor:GetClass() ) --Inflictor:GetClass() )
                --		umsg.String( ply.RM_Attacker:GetClass() )
                --	umsg.End()
                ply:AddFrags(1) -- add frags because this is not actually suicide
            end
        end

        --Now delete REAL crappy ragdoll and let OURS live
        if not RM_cvUseDeathFix:GetBool() then
            ply:SetPos(ply.RM_Ragdoll:GetPos())
            RM_CheckDeleteRagdoll(ply)
        else
            if ply:GetRagdollEntity() ~= nil then
                ply:GetRagdollEntity():Remove()
            end
        end
    else --and even if player is died nonragdolled...
        ply:SetNWEntity("RM_ragdoll", ply:GetRagdollEntity())

        --and ply.RM_Died != true then  --ofc if variable is set
        if RM_cvAlwaysSSR:GetBool() then
            RM_CheckDeleteRagdoll(ply) --delete radgoll if any...

            if ply:GetRagdollEntity() ~= nil then
                local ragdoll = ents.Create("prop_ragdoll")
                ply.RM_Ragdoll = ragdoll
                ply.RM_Ragdoll:SetPos(ply:GetRagdollEntity():GetPos())
                ply.RM_Ragdoll:SetModel(ply:GetModel())
                ply.RM_Ragdoll:SetAngles(Angle(ply:GetRagdollEntity():GetAngles().p, ply:GetRagdollEntity():GetAngles().y, ply:GetRagdollEntity():GetAngles().r))
                ply.RM_Ragdoll:Spawn()
                ply:SetNWEntity("RM_ragdoll", ply.RM_Ragdoll)
                ply:SetNWBool("RM_isRagdoll", true)
                --ply.RM_Ragdoll:SetVelocity (ply:GetRagdollEntity():GetVelocity())
                --[[local bones = ply.RM_Ragdoll:GetPhysicsObjectCount()
                for i=0,bones-1 do
                    ply.RM_Ragdoll:GetPhysicsObjectNum(i):SetVelocity( ply:GetVelocity() )
                    ply.RM_Ragdoll:GetPhysicsObjectNum(i):AddAngleVelocity( Vector( math.random(-1000,1000), math.random(-1000,1000), math.random(-1000,1000)) )
                end]]
                local bones = ply.RM_Ragdoll:GetPhysicsObjectCount()

                -- There should be less than 128 bones for any ragdoll  
                for i = 1, bones - 1 do
                    -- This is the physics object of one of the ragdoll's bones  
                    local bone = ply.RM_Ragdoll:GetPhysicsObjectNum(i)

                    if bone:IsValid() then
                        -- This gets the position and angles of the entity bone corresponding to the above physics bone  
                        local bonepos, boneang = ply:GetBonePosition(ply.RM_Ragdoll:TranslatePhysBoneToBone(i))
                        -- All we need to do is set the bones position and angle  
                        bone:SetPos(bonepos)
                        bone:SetAngles(boneang)
                        bone:SetVelocity(ply:GetRagdollEntity():GetVelocity())
                    end
                end

                ply:SpectateEntity(ply.RM_Ragdoll)
                ply:Spectate(OBS_MODE_CHASE) --OHGOD this is what i forgot!
                ply:GetRagdollEntity():Remove() -- we've done with crappy one
            end
        end
    end

    if RM_cvRagLimit:GetInt() > 0 then
        if not ply.RMRagdolls then
            ply.RMRagdolls = {}
        end

        local len = ply.RMRagdolls

        if #len >= RM_cvRagLimit:GetInt() and IsValid(ply.RMRagdolls[1]) then
            ply.RMRagdolls[1]:Remove()
            table.remove(ply.RMRagdolls, 1)
        end

        for k, v in pairs(ply.RMRagdolls) do
            if not IsValid(ply.RMRagdolls[k]) then
                table.remove(ply.RMRagdolls, k)
            end
        end

        table.insert(ply.RMRagdolls, ply.RM_Ragdoll)
        ply.RM_Ragdoll = nil
    end
end

local function RemoveRealRagdoll(ply)
    if CLIENT then
        ply:GetRagdollEntity():Remove()

        if IsValid(ply:GetRagdollEntity()) then
            SafeRemoveEntityDelayed(ply:GetRagdollEntity(), 0.01)
        end
    else
        ply:GetRagdollEntity():Remove()
    end
end

hook.Add("PlayerDeath", "RM_PlayerDies", RM_PlayerDies)
hook.Add("PostPlayerDeath", "RM_RemoveRagdoll", RemoveRealRagdoll)

hook.Add("PlayerLeaveVehicle", "RM_VehicleDrop", function(ply, ent)
    if CLIENT then return end
    if ply.RM_IsRagdoll or not RM_cvGetOutRagdoll:GetBool() then return end

    if ply.RM_VehicleSpeed:Length() > RM_cvGetOutThreshold:GetInt() then
        ply.RM_RagdollStartSpeed = ply.RM_VehicleSpeed
        ply.RM_VehicleSpeed = Vector(0, 0, 0)
        RM_RagDolizePlayer(ply)
    end
end)

--///////////////////////////////////////////////////////////
--                      Boney Stuff  (most from Inflator)  // 
--///////////////////////////////////////////////////////////
local ScaleYZ = {"ValveBiped.Bip01_L_UpperArm", "ValveBiped.Bip01_L_Forearm", "ValveBiped.Bip01_L_Thigh", "ValveBiped.Bip01_L_Calf", "ValveBiped.Bip01_R_UpperArm", "ValveBiped.Bip01_R_Forearm", "ValveBiped.Bip01_R_Thigh", "ValveBiped.Bip01_R_Calf", "ValveBiped.Bip01_Spine2", "ValveBiped.Bip01_Spine1", "ValveBiped.Bip01_Spine", "ValveBiped.Bip01_Spinebut", "ValveBiped.spine4", "ValveBiped.spine3", "ValveBiped.spine2", "ValveBiped.spine1", "ValveBiped.hlp_ulna_R", "ValveBiped.hlp_ulna_L", "ValveBiped.arm1_L", "ValveBiped.arm1_R", "ValveBiped.arm2_L", "ValveBiped.arm2_R", "ValveBiped.leg_bone1_L", "ValveBiped.leg_bone1_R", "ValveBiped.leg_bone2_L", "ValveBiped.leg_bone2_R", "ValveBiped.leg_bone3_L", "ValveBiped.leg_bone3_R", "bip_knee_L", "bip_knee_R", "bip_hip_R", "bip_hip_L",}

-- Vortigaunt
-- Team Fortress 2
local ScaleXZ = {"ValveBiped.Bip01_pelvis", "bip_upperArm_L", "bip_upperArm_R", "bip_lowerArm_L", "bip_lowerArm_R", "bip_forearm_L", "bip_forearm_R",}

-- Team Fortress 2
local function GetNiceBoneScale(name, scale)
    if table.HasValue(ScaleYZ, name) or string.find(name:lower(), "leg") or string.find(name:lower(), "arm") then return Vector(0, scale, 0) end
    if table.HasValue(ScaleXZ, name) then return Vector(scale, 0, 0) end

    return Vector(scale, scale, scale)
end

local function ScaleBone(ent, bone, scale, type)
    if not bone then return false end
    local physBone = ent:TranslateBoneToPhysBone(bone)

    for i = 0, ent:GetBoneCount() do
        if ent:TranslateBoneToPhysBone(i) ~= physBone then continue end
        local v = GetNiceBoneScale(ent:GetBoneName(i), scale) * 0.1
        local TargetScale = ent:GetManipulateBoneScale(i) + v * 0.1

        if TargetScale.x < 0 then
            TargetScale.x = 0
        end

        if TargetScale.y < 0 then
            TargetScale.y = 0
        end

        if TargetScale.z < 0 then
            TargetScale.z = 0
        end

        ent:ManipulateBoneScale(i, TargetScale)
    end
end

local nextFlex = true

function RandomFlex(ent)
    if not IsValid(ent) or not nextFlex then return end

    -- Loop through all flexes
    for i = 0, ent:GetFlexNum() - 1 do
        -- Set each flex to number ranging from 0.0 to 2.0
        ent:SetFlexWeight(i, math.random() * 2)
    end

    nextFlex = false
    flexDone = false

    timer.Simple(0.5, function()
        nextFlex = true
    end)
end

--///////////////////////////////////////////////////////////
--                      TIMER ROUTINES                     // 
--///////////////////////////////////////////////////////////
local GravWarn = false

cvars.AddChangeCallback("sv_gravity", function(convar, old, new)
    if not GravWarn then
        GravWarn = true
        print("RagMod требует перезагрузки уровня, чтобы новая гравитация повлияла на рэгдоллов. Используйте 'changelevel <map>' для перезагрузки")
    end
end)

local function RM_RegisterNoclip(ply, bool)
    ply.RM_Noclip = bool
end

hook.Add("PlayerNoClip", "RM_SetNoclipState", RM_RegisterNoclip)

if CLIENT then
    deltaScale = 0.05
    growing = true
end

local function RM_SecondThink()
    if CLIENT then
        local ragdoll = LocalPlayer():GetNWEntity("RM_ragdoll")
        if not IsValid(ragdoll) then return end
        if not LocalPlayer():Alive() then return end

        if RM_cvBreathingRagdolls:GetBool() then
            if (ragdoll:GetManipulateBoneScale(3).x > (RM_cvBreathScale:GetFloat() + 1)) or (ragdoll:GetManipulateBoneScale(3).y > (RM_cvBreathScale:GetFloat() + 1)) or (ragdoll:GetManipulateBoneScale(3).z > (RM_cvBreathScale:GetFloat() + 1)) then
                growing = false
            end

            if (ragdoll:GetManipulateBoneScale(3).x < 1) or (ragdoll:GetManipulateBoneScale(3).y < 1) or (ragdoll:GetManipulateBoneScale(3).z < 1) then
                growing = true
            end

            if growing then
                deltaScale = RM_cvBreathSpeed:GetFloat()
            else
                deltaScale = RM_cvBreathSpeed:GetFloat() * -1
            end

            ScaleBone(ragdoll, ragdoll:LookupBone("ValveBiped.Bip01_Spine"), deltaScale * 0.2)
            ScaleBone(ragdoll, ragdoll:LookupBone("ValveBiped.Bip01_Spine2"), deltaScale)
        end
        -- End client think

        return
    end

    -- SERVER
    if CurTime() >= RM_NextThinkTime then
        RM_NextThinkTime = CurTime() + 1

        for k, v in pairs(player.GetAll()) do
            v.RM_SoundTimer = 1

            if v.RM_RagTime ~= nil and v.RM_RagTime < 100 then
                -- do not overflow
                v:SetNWInt("RM_waitTime", RM_cvGetUpDelay:GetFloat() - v.RM_RagTime)
                v.RM_RagTime = v.RM_RagTime + 1
            end

            if v:InVehicle() then
                v.RM_VehicleSpeed = v:GetVehicle():GetVelocity()
            end
        end
    end

    for k, v in pairs(player.GetAll()) do
        if v.RM_IsRagdoll and IsValid(v.RM_Ragdoll) then
            v:SetPos(v.RM_Ragdoll:GetPos())

            if v:Alive() and v.ragdollFlying then
                if RM_cvAllowFlight:GetBool() or (RM_cvAllowFlightAdmin:GetBool() and v:IsAdmin()) then
                    local aim = v:GetAimVector()
                    --
                    --for i=0, v.RM_Ragdoll:GetBoneCount() - 1 do
                    --	print(v.RM_Ragdoll:GetBoneName(i))
                    --end			
                    local head = v.RM_Ragdoll:GetPhysicsObjectNum(v.RM_Ragdoll:TranslateBoneToPhysBone(v.RM_Ragdoll:LookupBone("ValveBiped.Bip01_Head1")))
                    --local rhand = v.RM_Ragdoll:GetPhysicsObjectNum(v.RM_Ragdoll:TranslateBoneToPhysBone(v.RM_Ragdoll:LookupBone("ValveBiped.Bip01_R_Hand")))
                    --local lhand = v.RM_Ragdoll:GetPhysicsObjectNum(v.RM_Ragdoll:TranslateBoneToPhysBone(v.RM_Ragdoll:LookupBone("ValveBiped.Bip01_L_Hand")))
                    local force = Vector(aim * RM_cvRagdollFlyingSpeed:GetFloat())
                    head:ApplyForceCenter(force)
                    --rhand:ApplyForceCenter( force )
                    --lhand:ApplyForceCenter( force )
                else
                    v.ragdollFlying = false
                end
            end
        end

        --they see me rolling
        if v.RM_Roll then
            if v.RM_IsRagdoll and IsValid(v.RM_Ragdoll) and v:Alive() then
                if RM_cvAllowRolling:GetBool() then
                    local aim = Angle(0, v:EyeAngles().y, v:EyeAngles().r)
                    --local rhand = v.RM_Ragdoll:GetPhysicsObjectNum(v.RM_Ragdoll:TranslateBoneToPhysBone(v.RM_Ragdoll:LookupBone("ValveBiped.Bip01_R_Hand")))
                    --local lhand = v.RM_Ragdoll:GetPhysicsObjectNum(v.RM_Ragdoll:TranslateBoneToPhysBone(v.RM_Ragdoll:LookupBone("ValveBiped.Bip01_L_Hand")))
                    local body1 = v.RM_Ragdoll:GetPhysicsObjectNum(v.RM_Ragdoll:TranslateBoneToPhysBone(v.RM_Ragdoll:LookupBone("ValveBiped.Bip01_Spine2")))
                    local body2 = v.RM_Ragdoll:GetPhysicsObjectNum(v.RM_Ragdoll:TranslateBoneToPhysBone(v.RM_Ragdoll:LookupBone("ValveBiped.Bip01_Spine")))
                    --local rfoot = v.RM_Ragdoll:GetPhysicsObjectNum(v.RM_Ragdoll:TranslateBoneToPhysBone(v.RM_Ragdoll:LookupBone("ValveBiped.Bip01_R_Foot")))
                    --local lfoot = v.RM_Ragdoll:GetPhysicsObjectNum(v.RM_Ragdoll:TranslateBoneToPhysBone(v.RM_Ragdoll:LookupBone("ValveBiped.Bip01_L_Foot")))
                    --local rhandMul = (body2:GetPos() - rhand:GetPos()):Length() / 2
                    --local lhandMul = (body2:GetPos() - lhand:GetPos()):Length() / 2
                    --local middle = (rfoot:GetPos() - lfoot:GetPos()) / 2
                    --local rfootMul = (middle - rfoot:GetPos()):Length() / 1000
                    --local lfootMul = (middle - lfoot:GetPos()):Length() / 1000
                    --Keep hands close to body
                    --rhand:ApplyForceCenter((body2:GetPos()-rhand:GetPos())*rhandMul)
                    --lhand:ApplyForceCenter((body2:GetPos()-lhand:GetPos())*lhandMul)
                    --Keep feet together
                    --(not necessary)
                    --rfoot:ApplyForceCenter( ((middle-rfoot:GetPos())+((body2:GetPos()-rfoot:GetPos())*0.8)+(aim*4))*rfootMul)
                    --lfoot:ApplyForceCenter( ((middle-lfoot:GetPos())+((body2:GetPos()-lfoot:GetPos())*0.8)+(aim*4))*lfootMul)
                    --rfoot:ApplyForceCenter(( rfoot:GetPos()-( ( body2:GetPos()-body1:GetPos() )*1.5) )*(rfoot:GetPos()-( ( body2:GetPos()-body1:GetPos()))):Length()/500 )
                    --lfoot:ApplyForceCenter(( lfoot:GetPos()-( ( body2:GetPos()-body1:GetPos() )*1.5) )*(lfoot:GetPos()-( ( body2:GetPos()-body1:GetPos()))):Length()/500 )
                    local dir = Vector(0, 0, 0)

                    if v.RM_RollRight then
                        dir = aim:Right()
                    end

                    if v.RM_RollLeft then
                        dir = dir + (aim:Right() * -1)
                    end

                    if v.RM_RollForward then
                        dir = dir + aim:Forward()
                    end

                    if v.RM_RollBack then
                        dir = dir + (aim:Forward() * -1)
                    end

                    dir:Normalize()
                    body1:ApplyForceOffset(dir * (RM_cvRollMultiplier:GetFloat() / 2), body1:GetPos() + Vector(0, 0, 50))
                    body2:ApplyForceOffset(dir * RM_cvRollMultiplier:GetFloat(), body2:GetPos() + Vector(0, 0, 50))
                else
                    v.RM_Roll = false
                end
            else
                v.RM_Roll = false
            end
        end

        if (v.ReachRight or v.ReachLeft) and v.RM_IsRagdoll and IsValid(v.RM_Ragdoll) and v:Alive() then
            local aim = v:GetAimVector()
            local rhand = v.RM_Ragdoll:GetPhysicsObjectNum(v.RM_Ragdoll:TranslateBoneToPhysBone(v.RM_Ragdoll:LookupBone("ValveBiped.Bip01_R_Hand")))
            local lhand = v.RM_Ragdoll:GetPhysicsObjectNum(v.RM_Ragdoll:TranslateBoneToPhysBone(v.RM_Ragdoll:LookupBone("ValveBiped.Bip01_L_Hand")))
            local trace = util.QuickTrace(v.RM_Ragdoll:GetPos() + Vector(0, 0, 17), aim * 400, v.RM_Ragdoll)
            local forceMul = 120

            if trace.Hit then
                local LookPos = trace.HitPos

                if v.ReachRight then
                    if IsValid(v.RM_GrabbedItemR) then
                        forceMul = 120 + (v.RM_GrabbedItemR:GetPhysicsObject():GetMass() * 4)
                    end

                    rhand:ApplyForceCenter((LookPos - rhand:GetPos()):GetNormalized() * forceMul)
                end

                if v.ReachLeft then
                    if IsValid(v.RM_GrabbedItemL) then
                        forceMul = 120 + (v.RM_GrabbedItemL:GetPhysicsObject():GetMass() * 4)
                    end

                    lhand:ApplyForceCenter((LookPos - lhand:GetPos()):GetNormalized() * forceMul)
                end
            else
                if v.ReachRight then
                    if IsValid(v.RM_GrabbedItemR) then
                        forceMul = 120 + (v.RM_GrabbedItemR:GetPhysicsObject():GetMass() * 4)
                    end

                    rhand:ApplyForceCenter(aim * forceMul)
                end

                if v.ReachLeft then
                    if IsValid(v.RM_GrabbedItemL) then
                        forceMul = 120 + (v.RM_GrabbedItemL:GetPhysicsObject():GetMass() * 4)
                    end

                    lhand:ApplyForceCenter(aim * forceMul)
                end
            end
        end

        if RM_cvRagOnSpeed:GetBool() then
            if v.RM_IsRagdoll then return end
            if not RM_cvRagOnSpeedNoclip:GetBool() and v.RM_Noclip then return end

            if v:GetVelocity():Length() > RM_cvSpeedThreshold:GetFloat() then
                RM_FreeFallSound(v)
                RM_RagDolizePlayer(v)
                v.RM_IsRagdoll = true
            end
        end
    end
end

hook.Add("Think", "RM_SecondThink", RM_SecondThink)

--///////////////////////////////////////////////////////////
--                  GLOBAL SAFETY HOOKS                    // 
--///////////////////////////////////////////////////////////
if SERVER then
    hook.Add("PlayerDisconnected", "RM_Disconnect", function(ply)
        ply.RM_IsRagdoll = false
        RM_CheckDeleteRagdoll(ply)
    end)

    hook.Add("CanPlayerEnterVehicle", "RM_DontEnterVehicleWhileRagdoll", function(ply, ent) return not ply.RM_IsRagdoll end)

    hook.Add("CanTool", "RM_UseTool", function(pl, tr, toolmode)
        local ent = tr.Entity

        if IsValid(ent) then
            if toolmode == "remover" then
                for k, v in pairs(player.GetAll()) do
                    if v.RM_Ragdoll == ent then return false end
                end
            end

            for k, v in pairs(player.GetAll()) do
                if v.RM_Ragdoll == ent then
                    ent.RM_Attacker = pl
                end
            end
        end
    end)
end

--///////////////////////////////////////////////////////////
--                   DEATH MESSAGE FIX                     // 
--///////////////////////////////////////////////////////////
if SERVER then
    local function RM_PlayerDeath(Victim, Inflictor, Attacker)
        -- Dont spawn for at least 2 seconds
        Victim.NextSpawnTime = CurTime() + 2
        Victim.DeathTime = CurTime()

        -- Convert the inflictor to the weapon that theyre holding if we can.
        -- This can be right or wrong with NPCs since combine can be holding a 
        -- pistol but kill you by hitting you with their arm.
        if Inflictor and Inflictor == Attacker and (Inflictor:IsPlayer() or Inflictor:IsNPC()) then
            Inflictor = Inflictor:GetActiveWeapon()

            if not Inflictor or Inflictor == NULL then
                Inflictor = Attacker
            end
        end

        if (Attacker == Victim) and Victim.RM_IsRagdoll == true and Victim.RM_Died ~= true then
            ---Wrong "suicide" - dont draw default killicons, we'll handle them in THIS script.
            --Msg ("Wrong kill icon is gone!\n")
            Victim.RM_Died = true

            return false
        end
    end

    hook.Add("PlayerDeath", "RM_PlayerDeath", RM_PlayerDeath)
end

--///////////////////////////////////////////////////////////
--                  INTERACTION COMMANDS                   // 
--///////////////////////////////////////////////////////////
--                    MUST BE ON SERVER                    //
--///////////////////////////////////////////////////////////
--if CLIENT then
--	local function RM_OpenMenu()
--		local AppList = vgui.Create( "DListView" )
--		AppList:SetPos(ScrW()/2,ScrH()/2)
--		AppList:SetSize( 200, 200 )
--		AppList:SetMultiSelect( false )
--		AppList:AddColumn( "Application" )
--		AppList:AddColumn( "Size" )
--	
--		AppList:AddLine( "PesterChum", "2mb" )
--		AppList:AddLine( "Lumitorch", "512kb" )
--		AppList:AddLine( "Troj-on", "661kb" )
--	end
--	concommand.Add("rm_menu",RM_OpenMenu)
--	
--end
if SERVER then
    local function RM_ResetMe(ply, command, args)
        if ply:IsPlayer() then
            RM_UnRagDolizePlayer(ply, 1)
        end
    end

    local function RM_RagdolizeMe(ply, command, args)
        if ply:IsPlayer() and RM_cvRagOnCommand:GetBool() then
            if not ply.RM_IsRagdoll then
                RM_RagDolizePlayer(ply)
            else
                RM_UnRagDolizePlayer(ply, 0)
            end
        end
    end

    local function RMA_Ragdolize(ply, command, args)
        -- Checks if the player is an admin
        if not ply:IsAdmin() then
            ply:PrintMessage(HUD_PRINTCONSOLE, "You need admin rights to do it.\n")

            return
        end

        for x, d in pairs(args) do
            if not args[x] then continue end

            for k, v in pairs(player.GetAll()) do
                if not v:IsPlayer() then continue end
                if not string.find(string.lower(v:Nick()), string.lower(args[x])) then continue end
                ply:PrintMessage(HUD_PRINTCONSOLE, "Ragdolizing player : " .. v:Nick() .. "\n")

                if v.RM_IsRagdoll then
                    RM_UnRagDolizePlayer(v, 0)
                else
                    RM_RagDolizePlayer(v)
                end
            end
        end
    end

    -- CONTROL COMMANDS
    concommand.Add("rm_reset", RM_ResetMe)
    concommand.Add("rm_ragdolize", RM_RagdolizeMe)
    concommand.Add("rma_rag", RMA_Ragdolize)

    concommand.Add("rm_openmenu", function(ply, cmd, args, argStr)
        if RM_cvRagCam:GetBool() then
            net.Start("RM_DrawRagMenu")
            net.Send(ply)
        end
    end)

    concommand.Add("rm_confirmserverreset", function(ply, cmd, args, argStr)
        if ply:IsAdmin() then
            net.Start("RM_DrawConfirmMenu")
            net.Send(ply)
        end
    end)

    --Disable Spawnmenu spawning
    hook.Add("PlayerSpawnEffect", "RM_PlayerSpawnEffect", function(ply, model)
        if ply.RM_IsRagdoll then return false end
    end)

    hook.Add("PlayerSpawnNPC", "RM_PlayerSpawnNPC", function(ply, npc_type, weapon)
        if ply.RM_IsRagdoll then return false end
    end)

    hook.Add("PlayerSpawnObject", "RM_PlayerSpawnObject", function(ply, model, skin)
        if ply.RM_IsRagdoll then return false end
    end)

    hook.Add("PlayerSpawnProp", "RM_PlayerSpawnProp", function(ply, model)
        if ply.RM_IsRagdoll then return false end
    end)

    hook.Add("PlayerSpawnRagdoll", "RM_PlayerSpawnRagdoll", function(ply, model)
        if ply.RM_IsRagdoll then return false end
    end)

    hook.Add("PlayerSpawnSENT", "RM_PlayerSpawnSENT", function(ply, class)
        if ply.RM_IsRagdoll then return false end
    end)

    hook.Add("PlayerSpawnSWEP", "RM_PlayerSpawnSWEP", function(ply, weapon, swep)
        if ply.RM_IsRagdoll then return false end
    end)

    hook.Add("PlayerSpawnVehicle", "RM_PlayerSpawnVehicle", function(ply, model, name, tbl)
        if ply.RM_IsRagdoll then return false end
    end)

    hook.Add("PlayerCanPickupWeapon", "RM_PlayerCanPickupWeapon", function(ply, weapon)
        if ply.RM_IsRagdoll then return false end
    end)
end

--///////////////////////////////////////////////////////////
--                        CLIENTSIDE                       // 
--///////////////////////////////////////////////////////////
if CLIENT then
    local function RM_TrackEntity(ent, CamPos)
        if not IsValid(ent) then return end
        local WPos = ent:GetPos()
        local Ang = WPos - CamPos
        Ang = Ang:Angle()

        return Ang
    end

    net.Receive("RM_DrawRagMenu", function()
        --RAGMENU
        if IsValid(rmframe) and rmframe:IsValid() then
            rmframe:Close()
        end

        rmframe = vgui.Create("DFrame")
        rmframe:SetSize(500, 500)

        function rmframe:Paint(w, h)
            if LocalPlayer():GetNWBool("JustSpawned") or not IsValid(LocalPlayer():GetNWEntity("RM_ragdoll")) then
                rmframe:Close()

                return
            end

            local CamX, CamY, CamZ = RM_TPx:GetFloat(), RM_TPy:GetFloat(), RM_TPz:GetFloat()
            local rag = LocalPlayer():GetNWEntity("RM_ragdoll")
            local x, y = 0, 0
            local pos = rag:GetPos() + (rag:GetRight() * CamY) + (rag:GetForward() * CamX) + (rag:GetUp() * CamZ)

            render.RenderView({
                origin = pos, -- change to your liking
                angles = RM_TrackEntity(rag, pos), -- change to your liking
                x = x,
                y = y,
                w = w,
                h = h,
                fov = 80
            })
        end
    end)

    local function ResetClientSettings()
        for i, var in pairs(ClientResetTableNames) do
            RunConsoleCommand(var:GetName(), tostring(var:GetDefault()))
        end
    end

    concommand.Add("rm_confirmclientreset", function(ply, cmd, args, argStr)
        --RAGMENU
        local Frame = vgui.Create("DFrame")
        Frame:Center()
        Frame:SetSize(500, 150)
        Frame:SetTitle("Вы точно хотите сбросить настройки клиента?")
        Frame:SetVisible(true)
        Frame:SetDraggable(false)
        Frame:ShowCloseButton(true)
        Frame:MakePopup()
        Frame:SetDraggable(true)
        local Reset = vgui.Create("DButton", Frame)
        Reset:SetText("Reset")
        Reset:SetSize(90, 30)
        Reset:SetPos(((Frame:GetWide() / 2) + Reset:GetWide() / 2 + 5) - Reset:GetWide() / 2, Frame:GetTall() - Frame:GetTall() / 3)

        Reset.DoClick = function()
            ResetClientSettings()
            Frame:Close()
        end

        local Cancel = vgui.Create("DButton", Frame)
        Cancel:SetText("Cancel")
        Cancel:SetSize(90, 30)
        Cancel:SetPos(((Frame:GetWide() / 2) - Reset:GetWide() / 2 - 5) - Cancel:GetWide() / 2, Frame:GetTall() - Frame:GetTall() / 3)

        Cancel.DoClick = function()
            Frame:Close()
        end
    end)

    local function ResetSettings()
        for i, var in pairs(ResetTableNames) do
            RunConsoleCommand(var:GetName(), tostring(var:GetDefault()))
        end
    end

    net.Receive("RM_DrawConfirmMenu", function()
        --RAGMENU
        local Frame = vgui.Create("DFrame")
        Frame:Center()
        Frame:SetSize(500, 150)
        Frame:SetTitle("Вы точно хотите сбросить настройки сервера?")
        Frame:SetVisible(true)
        Frame:SetDraggable(false)
        Frame:ShowCloseButton(true)
        Frame:MakePopup()
        Frame:SetDraggable(true)
        local Reset = vgui.Create("DButton", Frame)
        Reset:SetText("Reset")
        Reset:SetSize(90, 30)
        Reset:SetPos(((Frame:GetWide() / 2) + Reset:GetWide() / 2 + 5) - Reset:GetWide() / 2, Frame:GetTall() - Frame:GetTall() / 3)

        Reset.DoClick = function()
            ResetSettings()
            Frame:Close()
        end

        local Cancel = vgui.Create("DButton", Frame)
        Cancel:SetText("Cancel")
        Cancel:SetSize(90, 30)
        Cancel:SetPos(((Frame:GetWide() / 2) - Reset:GetWide() / 2 - 5) - Cancel:GetWide() / 2, Frame:GetTall() - Frame:GetTall() / 3)

        Cancel.DoClick = function()
            Frame:Close()
        end
    end)

    local ServerControlTable = {
        {
            convar = RM_cvAllowTips,
            label = "Включить уведомления",
            type = "CheckBox"
        },
        {
            convar = RM_cvAllowBlood,
            label = "Показывать кровь",
            type = "CheckBox"
        },
        {
            convar = RM_cvRagOnCommand,
            label = "Разрешить игрокам включить ragmod по команде",
            type = "CheckBox"
        },
        {
            convar = RM_cvRagLimit,
            label = "Максимальное количество рэгдоллов на игрока",
            type = "Slider",
            min = 0,
            max = 5,
            dec = 0
        },
        {
            convar = RM_cvGetUpDelay,
            label = "Время чтобы встать",
            type = "Slider",
            min = 0,
            max = 10,
            dec = 0
        },
        {
            convar = RM_cvRagDamage,
            label = "Включить урон рэгдоллам",
            type = "CheckBox"
        },
        {
            convar = RM_cvPVP,
            label = "Включить PVP рэгдоллам",
            type = "CheckBox"
        },
        {
            convar = RM_cvBaseDamage,
            label = "Множитель урона",
            type = "Slider",
            min = 0,
            max = 4,
            dec = 1
        },
        {
            convar = RM_cvRagdollForceMultiplier,
            label = "Множитель силы урона",
            type = "Slider",
            min = 0,
            max = 600,
            dec = 1
        },
        {
            convar = RM_cvHitGroupDamage,
            label = "Урон в зависимости от части тела",
            type = "CheckBox"
        },
        {
            convar = RM_cvRagOnDamage,
            label = "Рэгдолл при получении урона",
            type = "CheckBox"
        },
        {
            convar = RM_cvRagOnDamageValue,
            label = "Порог повреждения рэгдолла",
            type = "Slider",
            min = 0,
            max = 200,
            dec = 0
        },
        {
            convar = RM_cvRagFromExplosions,
            label = "Рэгдолл от взрывной волны",
            type = "CheckBox"
        },
        {
            convar = RM_cvRagOnFal,
            label = "Рэгдолл при падении",
            type = "CheckBox"
        },
        {
            convar = RM_cvRagOnSpeed,
            label = "Рэгдолл при прохождении скоростного порога",
            type = "CheckBox"
        },
        {
            convar = RM_cvSpeedThreshold,
            label = "Порог скорости",
            type = "Slider",
            min = 0,
            max = 2000,
            dec = 0
        },
        {
            convar = RM_cvRagOnSpeedNoclip,
            label = "Рэгдолл во время ноклипа",
            type = "CheckBox"
        },
        {
            convar = RM_cvGetOutRagdoll,
            label = "Рэгдолл при выпрыгивании из транспорта",
            type = "CheckBox"
        },
        {
            convar = RM_cvGetOutThreshold,
            label = "Порог скорости автомобиля",
            type = "Slider",
            min = 0,
            max = 1500,
            dec = 0
        },
        {
            convar = RM_cvAllowItemGrab,
            label = "Рэгдоллы могут брать предметы",
            type = "CheckBox"
        },
        {
            convar = RM_cvRagdollGrip,
            label = "Сила сцепления",
            type = "Slider",
            min = 0,
            max = 10000,
            dec = 0
        },
        {
            convar = RM_cvMaxCarryWeight,
            label = "Максимальный вес предмета",
            type = "Slider",
            min = 0,
            max = 1000,
            dec = 0
        },
        {
            convar = RM_cvAllowFlight,
            label = "Все рэгдоллы могут летать",
            type = "CheckBox"
        },
        {
            convar = RM_cvAllowFlightAdmin,
            label = "Только админские рэгдоллы могут летать",
            type = "CheckBox"
        },
        {
            convar = RM_cvRagdollFlyingSpeed,
            label = "Скорость полёта на рэгдолле",
            type = "Slider",
            min = 0,
            max = 5000,
            dec = 0
        },
        {
            convar = RM_cvAllowRolling,
            label = "Разрешить движение",
            type = "CheckBox"
        },
        {
            convar = RM_cvRollMultiplier,
            label = "Скорость движения",
            type = "Slider",
            min = 0,
            max = 300,
            dec = 0
        },
        {
            convar = RM_cvBreathingRagdolls,
            label = "Живые рэгдоллы могут дышать",
            type = "CheckBox"
        },
        {
            convar = RM_cvBreathSpeed,
            label = "Скорость дыхания",
            type = "Slider",
            min = 0,
            max = 0.5,
            dec = 2
        },
        {
            convar = RM_cvBreathScale,
            label = "Шкала дыхания",
            type = "Slider",
            min = 0.05,
            max = 0.2,
            dec = 2
        },
        {
            convar = RM_cvPreserveAmmo,
            label = "Сохраняйте боеприпасы к оружию во время рэгдолла",
            type = "CheckBox"
        },
        {
            convar = RM_cvCheckForSpace,
            label = "Проверить простанство перед вставанием",
            type = "CheckBox"
        },
        {
            convar = RM_cvPainFace,
            label = "Включить случайные лица при получении урона",
            type = "CheckBox"
        },
        {
            convar = RM_cvDoorBreach,
            label = "Рэгдоллы ломают дверь при столкновении",
            type = "CheckBox"
        },
        {
            convar = RM_cvDoorResistance,
            label = "Прочность двери",
            type = "Slider",
            min = 0,
            max = 400,
            dec = 0
        },
        {
            convar = RM_cvDoorBreachPower,
            label = "Мощность запуска двери",
            type = "Slider",
            min = 0,
            max = 200,
            dec = 0
        },
        {
            convar = RM_cvRagCam,
            label = "Включить RagCam",
            type = "CheckBox"
        },
        {
            command = "rm_confirmserverreset",
            label = "Сбросить настройки сервера",
            type = "Button"
        },
    }

    local ClientControlTable = {
        {
            convar = RM_EnableHealth,
            label = "Показать HP",
            type = "CheckBox"
        },
        {
            convar = RM_cvAllowSounds,
            label = "Проигрывать звуки боли",
            type = "CheckBox"
        },
        {
            convar = RM_FPRagDoll,
            label = "Рэгдолл от первого лица",
            type = "CheckBox"
        },
        {
            convar = RM_FPRagDollFreeLook,
            label = "Свободный взгляд (разблокировать вращение камеры)",
            type = "CheckBox"
        },
        {
            convar = RM_EnableCountDown,
            label = "Отображение обратного отсчета подъема",
            type = "CheckBox"
        },
        {
            command = "rm_openmenu",
            label = "Включить RagCam(при включении рэгдолла)",
            type = "Button"
        },
        {
            convar = RM_TPx,
            label = "Расстояние камеры от рэгдолла по оси X",
            type = "Slider",
            min = -200,
            max = 200,
            dec = 3
        },
        {
            convar = RM_TPy,
            label = "Расстояние камеры от рэгдолла по оси Y",
            type = "Slider",
            min = -200,
            max = 200,
            dec = 3
        },
        {
            convar = RM_TPz,
            label = "Расстояние камеры от рэгдолла по оси Z",
            type = "Slider",
            min = -200,
            max = 200,
            dec = 3
        },
        {
            command = "rm_confirmclientreset",
            label = "Сбросить настройки клиента",
            type = "Button"
        },
    }

    local function BuildControl(CPanel, control)
        if control.type == "CheckBox" then
            CPanel:CheckBox(control.label, control.convar:GetName())
            local convarHelp = control.convar:GetHelpText()
            local helpText = convarHelp

            if convarHelp ~= "" then
                CPanel:ControlHelp(helpText)
            end
        elseif control.type == "Slider" then
            CPanel:NumSlider(control.label, control.convar:GetName(), control.min, control.max, control.dec)
            local convarHelp = control.convar:GetHelpText()
            local helpText = string.format("По умолчанию : %s", control.convar:GetDefault())

            if convarHelp ~= "" then
                helpText = convarHelp .. "\n" .. helpText
            end

            CPanel:ControlHelp(helpText)
        elseif control.type == "Button" then
            CPanel:Button(control.label, control.command)
        end
    end

    --------------- Control Panel ---------------
    local function BuildServerControlPanel(CPanel)
        CPanel:SetName(string.format("Настройки сервера (RagMod %s)", RM_Version))
        CPanel:CheckBox("Включить RagMod", RM_cvEnabled:GetName())

        local params = {
            Options = {},
            CVars = {},
            Label = "Эффект смерти:",
            MenuButton = "0",
            Folder = ""
        }

        params.Options["0. Выключить"] = {
            rm_postprocessing = "0",
            rm_pp_brightness = "0",
            rm_pp_contrast = "0",
            rm_pp_colours = "0",
            rm_pp_bluralpha = "0"
        }

        params.Options["1. По умолчанию"] = {
            rm_postprocessing = "1",
            rm_pp_brightness = "-0.1",
            rm_pp_contrast = "2",
            rm_pp_colours = "0.1",
            rm_pp_bluralpha = "0.2"
        }

        params.Options["2.  Интенсивный"] = {
            rm_postprocessing = "1",
            rm_pp_brightness = "-0.3",
            rm_pp_contrast = "3.5",
            rm_pp_colours = "0",
            rm_pp_bluralpha = "0.1"
        }

        params.CVars = {"rm_postprocessing", "rm_pp_brightness", "rm_pp_contrast", "rm_pp_colours", "rm_pp_bluralpha"}

        for i, control in ipairs(ServerControlTable) do
            if i == #ServerControlTable - 1 then
                CPanel:AddControl("ComboBox", params)
            end

            BuildControl(CPanel, control)
        end
    end

    local function BuildClientControlPanel(CPanel)
        CPanel:SetName(string.format("Настройки клиента (RagMod %s)", RM_Version))
        CPanel:Button("Стать рэгдоллом", "rm_ragdolize")
        CPanel:Button("Сбросить (вернуться к спавну)", "rm_reset")

        local VoiceParams = {
            Options = {},
            CVars = {},
            Label = "Тип стона при боли",
            MenuButton = "0",
            Folder = ""
        }

        VoiceParams.Options["1. По умолчанию"] = {
            rm_voice = "0"
        }

        VoiceParams.Options["2. Мужчина"] = {
            rm_voice = "1"
        }

        VoiceParams.Options["3. Женщина"] = {
            rm_voice = "2"
        }

        VoiceParams.Options["4. Альянс"] = {
            rm_voice = "3"
        }

        VoiceParams.CVars = {"rm_voice"}

        CPanel:AddControl("ComboBox", VoiceParams)

        for i, control in ipairs(ClientControlTable) do
            BuildControl(CPanel, control)
        end
    end

    ---------------- Tool Menu ----------------
    hook.Add("PopulateToolMenu", "RM_PopulateMenu", function()
        spawnmenu.AddToolMenuOption("Options", "RagMod", "RagModServerSettings", "Настройки сервера", "", "", BuildServerControlPanel)
        spawnmenu.AddToolMenuOption("Options", "RagMod", "RagModClientSettings", "Настройки клиента", "", "", BuildClientControlPanel)
    end)

    --///////////////////////////////////////////////////////////
    --                      POST PROCESSING                    // 
    --///////////////////////////////////////////////////////////
    local function RM_PostEffects()
        if RM_cvEnabled:GetBool() then
            MySelf = LocalPlayer()

            if MySelf:GetNWBool("RM_PPON") == true and RM_EnablePostProcessing:GetBool() then
                local tab = {}
                tab["$pp_colour_addr"] = 0
                tab["$pp_colour_addg"] = 0
                tab["$pp_colour_addb"] = 0
                tab["$pp_colour_brightness"] = RM_PP_Brightness:GetFloat()
                tab["$pp_colour_contrast"] = RM_PP_Contrast:GetFloat()
                tab["$pp_colour_colour"] = RM_PP_Colour:GetFloat()
                tab["$pp_colour_mulr"] = 0
                tab["$pp_colour_mulg"] = 0
                tab["$pp_colour_mulb"] = 
                DrawColorModify(tab)
                DrawMotionBlur(RM_PP_BlurAlpha:GetFloat(), 0.99, 0.0)
            end
        end
    end

    hook.Add("RenderScreenspaceEffects", "RM_PostEffects", RM_PostEffects)

    --hook.Add("PostDrawOpaqueRenderables", "RM_PostOpaque", --Debug
    --function(bDrawingDepth,bDrawingSkybox ) 
    --	render.SetColorMaterial()
    --	render.DrawSphere(LocalPlayer():GetNetworkedVector("handpos"), 10,50,50, Color( 0, 175, 175, 100 ) )
    --end)
    local function RM_CalcView(ply, origin, angles, fov)
        if RM_FPRagDoll:GetBool() then
            local client = LocalPlayer()
            local ragdoll = client:GetNWEntity("RM_ragdoll")
            local isragdoll = client:GetNWBool("RM_isRagdoll")

            --and client:GetNWBool( "RM_PPON" )==true then --ragdoll!=nil then
            if IsValid(ragdoll) and isragdoll then
                local eyes = ragdoll:GetAttachment(ragdoll:LookupAttachment("eyes"))
                local finalAng = eyes.Ang

                if RM_FPRagDollFreeLook:GetBool() then
                    finalAng = angles
                end

                local view = {
                    origin = eyes.Pos, --   -(eyes.Ang:Forward():GetNormalized()*5) ,
                    angles = finalAng, --Angle(angles.p,angles.y,angles.r),
                    fov = fov,
                }

                return view
            end
        end
    end

    hook.Add("CalcView", "RM_CalcView", RM_CalcView)

    local function rm_huddraw()
        local client = LocalPlayer()

        if client:Health() > 0 then
            if RM_EnableHealth:GetBool() and client:GetNWBool("RM_IsRagdoll") then
                local HealthText = tostring(client:Health())
                surface.SetDrawColor(250, 238, 57, 128)
                surface.SetFont("HealthFont")
                local w, h = surface.GetTextSize(HealthText)
                draw.DrawText(HealthText, "HealthFont", w * 3, ScrH() - h * 2, Color(250, 238, 57, 128), 1)
            end

            if client:GetNWInt("RM_waitTime") > 0 and RM_EnableCountDown:GetBool() then
                local mytext = "   Вам нужно подождать " .. tostring(client:GetNWInt("RM_waitTime")) .. " секунд, чтобы встать   "

                if client:GetNWInt("RM_waitTime") == 1 then
                    mytext = "   Вам нужно подождать " .. tostring(client:GetNWInt("RM_waitTime")) .. " секунд, чтобы встать   "
                end

                surface.SetDrawColor(0, 0, 0, 128)
                surface.SetFont("RMFont")
                local wt, ht = surface.GetTextSize(mytext)
                surface.DrawRect(ScrW() / 2 - wt / 2, ScrH() - ScrH() / 5 - ht / 2, wt, ht * 2)
                draw.DrawText(mytext, "RMFont", ScrW() / 2, ScrH() - ScrH() / 5, Color(255, 255, 255, 255), 1)
            end
        end
    end

    hook.Add("HUDPaint", "rm_huddraw", rm_huddraw)
end
-- END CLIENT