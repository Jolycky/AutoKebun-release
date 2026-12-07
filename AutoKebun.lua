local __M = {}
local function __AK_MOD(n) return __M[n] end
__M["profile"] = function(...)
-- AutoKebun Profile v1.0: simpan sesi, config, auto start, auto relaunch
local AK = _G.AK
if not AK or not AK.Win then return end
local Http = game:GetService("HttpService")
local cfg, Win = AK.cfg, AK.Win
local F_SESSION, F_CONFIG, F_META = "AutoKebun/session.json", "AutoKebun/config.json", "AutoKebun/meta.json"
local AUTOEXEC = "superbia/autoexec.lua"
local PLACE_ID = 108077193884432
local BEGIN, END = "-- AK_AUTORELAUNCH_BEGIN", "-- AK_AUTORELAUNCH_END"
local RUN_ORDER = {"masterAuto","autoHarvest","autoSell","autoTile","autoPlant","autoWater","autoHama","autoTernak","autoBuy","helpOthers","fishAuto","fishVip","fishRaid"}
local isRun, SKIP = {}, {fly = true, anchor = true}
for _, k in ipairs(RUN_ORDER) do isRun[k] = true end
AK.toggles = AK.toggles or {}
AK.fishUi = AK.fishUi or {}
local function alive() return _G.AK == AK and not _G.AutoKebunStop and not AK.profileStop end

local function jread(p)
    if not (isfile and isfile(p)) then return nil end
    local ok, d = pcall(function() return Http:JSONDecode(readfile(p)) end)
    return ok and type(d) == "table" and d or nil
end
local function jwrite(p, t) return pcall(function() writefile(p, Http:JSONEncode(t)) end) end

local function snapshot()
    local t = {}
    for k in pairs(AK.toggles) do if not SKIP[k] and type(cfg[k]) == "boolean" then t[k] = cfg[k] end end
    if type(cfg.fishZone) == "string" then t.fishZone = cfg.fishZone end
    if type(cfg.fishDelay) == "number" then t.fishDelay = cfg.fishDelay end
    if type(cfg.fishRandRadius) == "number" then t.fishRandRadius = cfg.fishRandRadius end
    if type(cfg.fishHandoff) == "number" then t.fishHandoff = cfg.fishHandoff end
    return t
end
local function sig(t)
    local ks = {}
    for k in pairs(t) do ks[#ks + 1] = k end
    table.sort(ks)
    local o = {}
    for _, k in ipairs(ks) do o[#o + 1] = k .. "=" .. tostring(t[k]) end
    return table.concat(o, ";")
end
local function setEl(el, v) if el then pcall(function() el:Set(v) end) end end

local function applyData(d, withRun)
    for k, v in pairs(d) do
        if not isRun[k] and not SKIP[k] then
            if k == "fishZone" then
                if type(v) == "string" and AK.fishUi.fishZone then cfg.fishZone = v; setEl(AK.fishUi.fishZone, {v}) end
            elseif k == "fishDelay" then
                if type(v) == "number" and AK.fishUi.fishDelay then cfg.fishDelay = v; setEl(AK.fishUi.fishDelay, v) end
            elseif k == "fishHandoff" then
                if type(v) == "number" and AK.fishUi.fishHandoff then cfg.fishHandoff = v; setEl(AK.fishUi.fishHandoff, v) end
            elseif k == "fishRandRadius" then
                if type(v) == "number" and AK.fishUi.fishRandRadius then cfg.fishRandRadius = v; setEl(AK.fishUi.fishRandRadius, v) end
            elseif type(v) == "boolean" and AK.toggles[k] and cfg[k] ~= v then
                setEl(AK.toggles[k], v)
            end
        end
    end
    if withRun then
        for _, k in ipairs(RUN_ORDER) do
            if d[k] == true and AK.toggles[k] and cfg[k] ~= true then setEl(AK.toggles[k], true); task.wait(0.3) end
        end
    end
end

-- ── autoexec (auto relaunch) ─────────────────────────────────────
local LOADER = BEGIN .. [[

task.spawn(function()
    if not game:IsLoaded() then game.Loaded:Wait() end
    repeat task.wait(0.5) until game:GetService("Players").LocalPlayer
    if game.PlaceId ~= ]] .. PLACE_ID .. [[ then return end
    task.wait(6)
    local ok, e = pcall(function() __AK_MOD("main")() end)
    if not ok then warn("[AutoKebun] relaunch: " .. tostring(e)) end
end)
]] .. END .. "\n"
local function readAutoexec() if isfile and isfile(AUTOEXEC) then local ok, s = pcall(readfile, AUTOEXEC); return ok and s or "" end return "" end
local function stripBlock(s)
    local a = s:find(BEGIN, 1, true)
    local _, b = s:find(END, 1, true)
    if a and b then return (s:sub(1, a - 1) .. s:sub(b + 1)):gsub("^%s+", "") end
    return s
end
local function relaunchOn() return readAutoexec():find(BEGIN, 1, true) ~= nil end
local function setRelaunch(on)
    local base = stripBlock(readAutoexec())
    local ok = pcall(function() writefile(AUTOEXEC, on and (base .. "\n" .. LOADER) or base) end)
    return ok and (relaunchOn() == on)
end

-- ── GUI ──────────────────────────────────────────────────────────
local meta = jread(F_META) or {}
local Tab = Win:CreateTab("Config", 0)
local Info = Tab:CreateParagraph({Title = "Status Config", Content = "..."})
local function refreshInfo()
    local c, s = jread(F_CONFIG), jread(F_SESSION)
    pcall(function() Info:Set({Title = "Status Config", Content = string.format(
        "Config tersimpan: %s\nSesi terakhir: %s\nAuto Start: %s  |  Auto Relaunch: %s",
        c and tostring(c._savedAt or "ada") or "belum ada", s and tostring(s._savedAt or "ada") or "belum ada",
        meta.autoStart and "ON" or "OFF", relaunchOn() and "ON" or "OFF")}) end)
end
Tab:CreateSection("Simpan & Muat")
Tab:CreateButton({Name = "Simpan Config Sekarang", Callback = function()
    local d = snapshot(); d._savedAt = os.date("%d/%m %H:%M:%S")
    local ok = jwrite(F_CONFIG, d); refreshInfo()
    AK.Rayfield:Notify({Title = "Config", Content = ok and "Config disimpan." or "Gagal menyimpan config.", Duration = 3, Force = true})
end})
Tab:CreateButton({Name = "Muat Config (langsung jalankan)", Callback = function()
    local d = jread(F_CONFIG)
    if not d then AK.Rayfield:Notify({Title = "Config", Content = "Belum ada config tersimpan.", Duration = 3, Force = true}); return end
    task.spawn(function() applyData(d, true); refreshInfo() end)
    AK.Rayfield:Notify({Title = "Config", Content = "Config dimuat.", Duration = 3, Force = true})
end})
Tab:CreateButton({Name = "Hapus Config Tersimpan", Callback = function()
    pcall(function() if delfile and isfile(F_CONFIG) then delfile(F_CONFIG) else writefile(F_CONFIG, "{}") end end)
    refreshInfo()
end})
Tab:CreateSection("Otomatis")
Tab:CreateToggle({Name = "Auto Start Config saat script dijalankan", CurrentValue = meta.autoStart == true, Callback = function(v)
    meta.autoStart = v; jwrite(F_META, meta); refreshInfo()
end})
Tab:CreateToggle({Name = "Auto Relaunch setelah rejoin (autoexec)", CurrentValue = relaunchOn(), Callback = function(v)
    local ok = setRelaunch(v); meta.autoRelaunch = relaunchOn(); jwrite(F_META, meta); refreshInfo()
    if not ok then AK.Rayfield:Notify({Title = "Auto Relaunch", Content = "Gagal menulis autoexec.", Duration = 4, Force = true}) end
end})
Tab:CreateParagraph({Title = "Cara Kerja", Content =
    "Pengaturan sesi terakhir selalu tersimpan otomatis dan dipulihkan saat script jalan lagi.\n" ..
    "Auto Start OFF: hanya pengaturan yang dipulihkan, fitur farming dan mancing tetap mati.\n" ..
    "Auto Start ON: fitur yang menyala di Config tersimpan (atau sesi terakhir bila belum ada config) langsung dijalankan.\n" ..
    "Auto Relaunch: menulis loader ke autoexec supaya script jalan sendiri setelah rejoin (hanya di Kebun Warga)."})

-- ── pulihkan saat siap, lalu autosave ────────────────────────────
AK.onReady = AK.onReady or {}
AK.onReady[#AK.onReady + 1] = function()
    pcall(function()
        local order = {Master = 1, Farming = 2, Mancing = 3, ["Bibit & Jual"] = 4, Ternak = 5, Utilitas = 6, Config = 7}
        for _, root in ipairs({gethui and gethui() or game:GetService("CoreGui")}) do
            for _, g in ipairs(root:GetChildren()) do
                local tl = g:FindFirstChild("Main") and g.Main:FindFirstChild("TabList", true)
                if tl and tl:FindFirstChild("Farming") then
                    for n, o in pairs(order) do local b = tl:FindFirstChild(n); if b then b.LayoutOrder = o end end
                end
            end
        end
    end)
    local conf, sess = jread(F_CONFIG), jread(F_SESSION)
    if meta.autoStart then
        if conf and next(conf) then applyData(conf, true) elseif sess then applyData(sess, true) end
    elseif sess then
        applyData(sess, false)
    end
    refreshInfo()
    local last = sig(snapshot())
    while alive() do
        task.wait(4)
        local d = snapshot(); local s = sig(d)
        if s ~= last and alive() then
            d._savedAt = os.date("%d/%m %H:%M:%S")
            if jwrite(F_SESSION, d) then last = s end
        end
    end
end
AK.hooks[#AK.hooks + 1] = function() AK.profileStop = true end
AK.profile = {snapshot = snapshot, apply = applyData, setRelaunch = setRelaunch, relaunchOn = relaunchOn}
print("[AutoKebun] Profile v1.0 loaded")

end
__M["fishing"] = function(...)
-- AutoKebun Fishing v1.0  (dimuat oleh gui.lua, sebelum LoadConfiguration)
local AK = _G.AK
if not AK or not AK.Win then return end
local Rayfield, Win, cfg, st = AK.Rayfield, AK.Win, AK.cfg, AK.st
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer
local Knit = require(RS.Packages.Knit)

local function svc(n) local ok, s = pcall(Knit.GetService, n); return ok and s or nil end
local FS, WIS, RaidSvc, DuelSvc, EngSvc = svc("FishingService"), svc("WinterIceService"), svc("RaidService"), svc("DuelService"), svc("EngagementService")
if not FS then warn("[AutoKebun] FishingService tidak ditemukan"); return end
local WinterFishing = require(RS.Shared.Fishing.WinterFishing)
local FishCatalog = require(RS.Shared.Fishing.FishCatalog)

-- ── konstanta (semua dari decompile game) ────────────────────────
local CUT_TIME, CUT_RANGE = WinterFishing.CutTime or 2.8, WinterFishing.CutRange or 9
local MAX_RAID_FISH = 3
local RARITY_ORDER = {common=1, uncommon=2, rare=3, epic=4, legendary=5, mythic=6, secret=7}
local BEATS = {air="api", api="arwah", arwah="bumi", bumi="air"} -- kunci mengalahkan nilai (x1.5)
local ZONES = {
    {name="Danau Kebun",       part="Zona_DanauKebun",      keys={"danau"}},
    {name="Kolam Istana",      part="Zona_KolamIstana",     keys={"istana"}},
    {name="Telaga Barat",      part="Zona_TelagaBarat",     keys={"telaga","barat"}},
    {name="Air Terjun Curug",  part="Zona_AirTerjunCurug",  keys={"curug","terjun"}},
}
cfg.fishAuto = false; cfg.fishVip = false; cfg.fishRaid = false; cfg.fishCircle = true
cfg.fishFarmFirst = true; cfg.fishHole = true; cfg.fishHideUi = true; cfg.fishReturn = true
cfg.fishHandoff = 3; cfg.fishRandom = true; cfg.fishRandRadius = 10; cfg.fishDelay = 1.2; cfg.fishPower = 0.75; cfg.fishZone = cfg.fishZone or "Danau Kebun"

local function alive() return _G.AK == AK and not _G.AutoKebunStop end
local fs = {status = "Siap.", casts = 0, caught = 0, last = "-", toast = "-", errs = 0, hooks = {}, stand = nil, target = nil, zoneName = nil}
local conns, restore = {}, {}
local deferred = {}
local function defer(f) deferred[#deferred + 1] = f end

-- ── util ──────────────────────────────────────────────────────────
local function await(p, timeout)
    if not p or not p.andThen then return p end
    local th, done, res = coroutine.running(), false, nil
    local function fin(r)
        if done then return end
        done = true; res = r
        if coroutine.status(th) == "suspended" then task.defer(th) end
    end
    p:andThen(function(...) fin(table.pack(...)) end)
     :catch(function(e) fin(table.pack(false, "ERR:" .. tostring(e))) end)
    if not done then
        task.delay(timeout or 6, function() fin(false) end)
        coroutine.yield()
    end
    if not res then return nil, "timeout" end
    return table.unpack(res, 1, res.n)
end
local function nap(t)
    local th, woke = coroutine.running(), false
    local function wake() if not woke then woke = true; task.defer(th) end end
    fs.waiter = wake
    task.delay(t, wake)
    coroutine.yield()
    fs.waiter = nil
end
local function hrp() local c = lp.Character; return c and c:FindFirstChild("HumanoidRootPart") end
local function setStatus(s) fs.status = s end
local function tp(pos, look)
    local r = hrp(); if not r then return false end
    local target = pos
    local cf = look and CFrame.lookAt(target, Vector3.new(look.X, target.Y, look.Z)) or CFrame.new(target)
    r.AssemblyLinearVelocity = Vector3.zero
    lp.Character:PivotTo(cf)
    r.AssemblyLinearVelocity = Vector3.zero
    task.wait(0.15)
    return true
end
local function findTool(attr)
    for _, p in ipairs({lp.Character, lp.Backpack}) do
        if p then for _, t in ipairs(p:GetChildren()) do
            if t:IsA("Tool") and t:GetAttribute(attr) then return t end
        end end
    end
end
local function equip(attr)
    local t = findTool(attr); if not t then return false end
    local char = lp.Character; if not char then return false end
    for _, o in ipairs(char:GetChildren()) do
        if o:IsA("Tool") and o ~= t then fs.dbg = fs.dbg or {}; table.insert(fs.dbg, "equipStrip:" .. o.Name .. " t=" .. t.Name .. " " .. string.format("%.1f", os.clock())); o.Parent = lp.Backpack end
    end
    if t.Parent ~= lp.Character then
        local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum:EquipTool(t) end
        local t0 = os.clock()
        while t.Parent ~= lp.Character and os.clock() - t0 < 1.5 do task.wait(0.05) end
    end
    return t.Parent == lp.Character
end
local function dropFishTools()
    local c = lp.Character; if not c then return end
    for _, o in ipairs(c:GetChildren()) do
        if o:IsA("Tool") and (o:GetAttribute("GardenFishingRod") or o:GetAttribute("WinterIceSaw")) then fs.dbg = fs.dbg or {}; table.insert(fs.dbg, "drop:" .. o.Name .. " busy=" .. tostring(st.busy) .. " pest=" .. tostring(st.pestNow) .. " " .. string.format("%.1f", os.clock())); o.Parent = lp.Backpack end
    end
end
local function zonePart(name)
    for _, z in ipairs(ZONES) do
        if z.name == name then return workspace.FishingZones:FindFirstChild(z.part), z end
    end
end
local function inZone(part, pos, margin)
    margin = margin or 0
    return math.abs(pos.X - part.Position.X) <= part.Size.X / 2 - margin
       and math.abs(pos.Z - part.Position.Z) <= part.Size.Z / 2 - margin
end

-- ── baca notifikasi game (Toast) → state ─────────────────────────
local function onToast(text)
    text = tostring(text)
    fs.toast = text
    local l = text:lower()
    if l:find("tas ikan penuh", 1, true) or l:find("bag", 1, true) and l:find("full", 1, true) then fs.bagFull = os.clock()
    elseif l:find("lubang", 1, true) and (l:find("gergaji", 1, true) or l:find("buat", 1, true)) then fs.needHole = true
    elseif l:find("hole", 1, true) and l:find("ice saw", 1, true) then fs.needHole = true end
    if _G.AKSpyLogFn then pcall(_G.AKSpyLogFn, "TOAST", "text", {text, n = 1}) end
end
pcall(function()
    local ctrl = Knit.GetController("EconomyHudController")
    if ctrl and ctrl.Toast then
        local orig = ctrl.Toast
        ctrl.Toast = function(self, text, ...) pcall(onToast, text); return orig(self, text, ...) end
        restore[#restore + 1] = function() ctrl.Toast = orig end
    end
end)

-- ── event fishing ────────────────────────────────────────────────
defer(function() conns[#conns + 1] = FS.Hooked:Connect(function(d) if type(d) == "table" then fs.hooks[d.castId] = d; if fs.waiter then fs.waiter() end end end) end)
defer(function() conns[#conns + 1] = FS.Caught:Connect(function(d)
    fs.caught += 1
    if type(d) == "table" then fs.last = tostring(d.id) .. " (" .. tostring(d.value) .. ")" end
end) end)
defer(function() conns[#conns + 1] = FS.Escaped:Connect(function(reason, id) fs.escaped = {reason = reason, id = id, t = os.clock()}; fs.escLog = fs.escLog or {}; table.insert(fs.escLog, {reason = tostring(reason), streak = lp:GetAttribute("FishStreak"), at = os.clock(), status = tostring(fs.status)}); if fs.waiter then fs.waiter() end end) end)

-- ── lubang es (Gergaji) ──────────────────────────────────────────
local function winterMap() return WinterFishing.GetMap() end
local function allHoles()
    local m = winterMap(); local h = m and m:FindFirstChild("Holes"); local o = {}
    if h then for _, c in ipairs(h:GetChildren()) do if c:IsA("BasePart") then o[#o + 1] = c end end end
    return o
end
local function nearestHole(zp)
    local me = hrp(); if not me then return nil end
    local best, bd
    for _, h in ipairs(allHoles()) do
        if not zp or inZone(zp, h.Position) then
            local d = (h.Position - me.Position).Magnitude * (h:GetAttribute("OwnerUserId") == lp.UserId and 1 or 1.15)
            if not bd or d < bd then best, bd = h, d end
        end
    end
    return best
end
local function holeExists(pos)
    for _, h in ipairs(allHoles()) do if (h.Position - pos).Magnitude < 1.5 then return true end end
    return false
end
local function iceHit(surf, x, z, y0)
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Include
    rp.FilterDescendantsInstances = {surf}
    return workspace:Raycast(Vector3.new(x, y0 + 30, z), Vector3.new(0, -70, 0), rp)
end
local CUT_FAIL = {
    near_ice = "Terlalu jauh dari es", outside_zone = "Di luar area mancing", zone_locked = "Spot terkunci",
    used_spot = "Petak sudah dibuka", cut_cancelled = "Potongan terhenti", blocked = "Ada penghalang",
    cut_here = "Bukan permukaan es", winter_closed = "Es belum tersedia",
}
local function cutHoleAt(zp, center, radius)
    local m = winterMap(); local surf = m and m:FindFirstChild("Surfaces")
    if not surf then return nil, "no_surface" end
    local sawOk = false
    for _ = 1, 4 do if equip("WinterIceSaw") then sawOk = true break end task.wait(0.5) end
    if not sawOk then return nil, "no_saw" end
    center = center or zp.Position
    local lim = radius or math.min(zp.Size.X, zp.Size.Z) / 2 - 6
    local tries = 0
    for ring = 0, lim, 8 do
        for a = 0, 330, 45 do
            local ang = math.rad(a)
            local x, z = center.X + math.cos(ang) * ring, center.Z + math.sin(ang) * ring
            if inZone(zp, Vector3.new(x, 0, z), 6) then
                local A = iceHit(surf, x, z, zp.Position.Y)
                local Bx, Bz = x + 5, z
                local B = A and iceHit(surf, Bx, Bz, zp.Position.Y)
                if A and B and inZone(zp, B.Position, 2) and not holeExists(B.Position) then
                    tries += 1
                    if tries > 6 then return nil, "no_spot" end
                    tp(A.Position + Vector3.new(0, 3.2, 0), B.Position)
                    task.wait(0.7)
                    equip("WinterIceSaw")
                    setStatus("Memotong lubang es...")
                    local ok, reason = await(WIS:Cut(B.Position), CUT_TIME + 6)
                    if ok == true then
                        task.wait(0.25)
                        local h = nearestHole(zp)
                        if h then return h end
                    end
                    if reason == "busy" then task.wait(1) end
                    fs.toast = "Gergaji: " .. tostring(CUT_FAIL[reason] or reason)
                    if reason == "zone_locked" or reason == "winter_closed" or reason == "no_saw" then return nil, reason end
                end
            end
        end
    end
    return nil, "no_spot"
end

-- ── persiapan titik mancing per region ───────────────────────────
local function waterSpot(zp)
    if zp:GetAttribute("_spotCache") then return fs.spotCache and fs.spotCache[zp.Name] end
    fs.spotCache = fs.spotCache or {}
    local rpT = RaycastParams.new()
    rpT.FilterType = Enum.RaycastFilterType.Include
    rpT.FilterDescendantsInstances = {workspace.Terrain}
    rpT.IgnoreWater = false
    local best, bd
    local scanned = 0
    for x = zp.Position.X - zp.Size.X / 2 + 4, zp.Position.X + zp.Size.X / 2 - 4, 8 do
        for z = zp.Position.Z - zp.Size.Z / 2 + 4, zp.Position.Z + zp.Size.Z / 2 - 4, 8 do
            scanned += 1; if scanned % 40 == 0 then task.wait() end
            local r = workspace:Raycast(Vector3.new(x, zp.Position.Y + 25, z), Vector3.new(0, -80, 0), rpT)
            if r and r.Material == Enum.Material.Water then
                local d = (Vector3.new(x, 0, z) - Vector3.new(zp.Position.X, 0, zp.Position.Z)).Magnitude
                if not bd or d < bd then best, bd = r.Position, d end
            end
        end
    end
    if not best then return nil end
    local rpAll = RaycastParams.new()
    rpAll.FilterType = Enum.RaycastFilterType.Exclude
    rpAll.FilterDescendantsInstances = {lp.Character}
    for _, dist in ipairs({10, 13, 16, 19}) do
        for a = 0, 330, 30 do
            local ang = math.rad(a)
            local P = best + Vector3.new(math.cos(ang) * dist, 0, math.sin(ang) * dist)
            local r = workspace:Raycast(Vector3.new(P.X, best.Y + 30, P.Z), Vector3.new(0, -60, 0), rpAll)
            if r and not (r.Instance == workspace.Terrain and r.Material == Enum.Material.Water) and math.abs(r.Position.Y - best.Y) < 5 then
                local spot = {stand = r.Position + Vector3.new(0, 3.2, 0), target = best}
                fs.spotCache[zp.Name] = spot; zp:SetAttribute("_spotCache", true)
                return spot
            end
        end
    end
    return nil
end

-- ── titik mancing acak di sekitar spawn lingkaran hoki ───────────
local Http = game:GetService("HttpService")
local SPOT_FILE = "AutoKebun/circle_spots.json"
fs.spots = {}
pcall(function() if isfile and isfile(SPOT_FILE) then fs.spots = Http:JSONDecode(readfile(SPOT_FILE)) end end)
local function zoneAt(pos)
    for _, z in ipairs(ZONES) do
        local p = workspace.FishingZones:FindFirstChild(z.part)
        if p and inZone(p, pos) then return z.name end
    end
end
local function learnSpot(pos)
    local zn = zoneAt(pos); if not zn then return end
    local list = fs.spots[zn] or {}
    for _, p in ipairs(list) do
        if (Vector3.new(p[1], 0, p[3]) - Vector3.new(pos.X, 0, pos.Z)).Magnitude < 15 then return end
    end
    list[#list + 1] = {math.floor(pos.X * 10) / 10, math.floor(pos.Y * 10) / 10, math.floor(pos.Z * 10) / 10}
    if #list > 12 then table.remove(list, 1) end
    fs.spots[zn] = list
    pcall(function() writefile(SPOT_FILE, Http:JSONEncode(fs.spots)) end)
end
local function randPoint(center, radius)
    local a0, r = math.random() * math.pi * 2, math.sqrt(math.random()) * radius
    return Vector3.new(center.X + math.cos(a0) * r, center.Y, center.Z + math.sin(a0) * r)
end
local function chooseArea(zp, zoneName)
    local rr = cfg.fishRandRadius or 10
    if fs.circleOn and cfg.fishCircle and fs.circleCenter and (zoneAt(fs.circleCenter) == zoneName) then
        return fs.circleCenter, math.max(3, (fs.circleRadius or 12) * 0.7), "lingkaran"
    end
    if not cfg.fishRandom then return zp.Position, 0, "tetap" end
    local list = fs.spots[zoneName]
    if list and #list > 0 then
        local p = list[math.random(#list)]
        return Vector3.new(p[1], p[2], p[3]), rr, "spawn"
    end
    return zp.Position, math.max(6, math.min(zp.Size.X, zp.Size.Z) / 2 - 8), "zona"
end
local function swimmingTooLong()
    local ch = lp.Character; local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if hum and hum:GetState() == Enum.HumanoidStateType.Swimming then
        fs.swimSince = fs.swimSince or os.clock()
        return os.clock() - fs.swimSince > 1.5
    end
    fs.swimSince = nil
    return false
end
local function standFor(water, inside)
    local rp = RaycastParams.new()
    rp.RespectCanCollide = true
    rp.FilterType = Enum.RaycastFilterType.Exclude
    rp.FilterDescendantsInstances = {lp.Character}
    for _, dist in ipairs({10, 13, 16, 19}) do
        local a0 = math.random() * 6.2832
        for k = 0, 11 do
            local ang = a0 + k * 0.5236
            local P = water + Vector3.new(math.cos(ang) * dist, 0, math.sin(ang) * dist)
            local r = workspace:Raycast(Vector3.new(P.X, water.Y + 30, P.Z), Vector3.new(0, -60, 0), rp)
            if r and not (r.Instance == workspace.Terrain and r.Material == Enum.Material.Water) and math.abs(r.Position.Y - water.Y) < 5
                and (not inside or (Vector3.new(r.Position.X, 0, r.Position.Z) - Vector3.new(inside.c.X, 0, inside.c.Z)).Magnitude <= inside.r) then
                return r.Position + Vector3.new(0, 3.2, 0)
            end
        end
    end
end
local function waterSpotNear(zp, center, radius, inside)
    local rpT = RaycastParams.new()
    rpT.FilterType = Enum.RaycastFilterType.Include
    rpT.FilterDescendantsInstances = {workspace.Terrain}
    rpT.IgnoreWater = false
    for i = 1, 45 do
        local P = randPoint(center, radius)
        if inZone(zp, P, 3) then
            local r = workspace:Raycast(Vector3.new(P.X, zp.Position.Y + 25, P.Z), Vector3.new(0, -80, 0), rpT)
            if r and r.Material == Enum.Material.Water then
                local stand = standFor(r.Position, inside)
                if stand then return {stand = stand, target = r.Position} end
            end
        end
        if i % 10 == 0 then task.wait() end
    end
end
local function iceCenter(zp)
    fs.iceCache = fs.iceCache or {}
    local list = fs.iceCache[zp.Name]
    if not list then
        list = {}
        local m = winterMap(); local sf = m and m:FindFirstChild("Surfaces")
        if sf then
            for i, p in ipairs(sf:GetDescendants()) do
                if p:IsA("BasePart") and inZone(zp, p.Position, 6) then list[#list + 1] = p.Position end
                if i % 400 == 0 then task.wait() end
            end
        end
        fs.iceCache[zp.Name] = list
    end
    if #list > 0 then return list[math.random(#list)] end
end
local function holeNear(zp, center, radius)
    local c = {}
    for _, h in ipairs(allHoles()) do
        if inZone(zp, h.Position) and (Vector3.new(h.Position.X, 0, h.Position.Z) - Vector3.new(center.X, 0, center.Z)).Magnitude <= radius + 2 then c[#c + 1] = h end
    end
    if #c > 0 then return c[math.random(#c)] end
end

local function prepare(zoneName, force)
    local zp = zonePart(zoneName)
    if not zp then return nil, "zona_tidak_ada" end
    local center, radius, mode = chooseArea(zp, zoneName)
    fs.areaMode = mode
    if winterMap() then
        local ctr, rad = center, radius
        if radius > 0 and (mode == "zona") then
            local ic = iceCenter(zp)
            if ic then ctr, rad = ic, 10 end
        end
        local h = rad > 0 and holeNear(zp, ctr, rad) or nil
        if not h and cfg.fishHole then
            local why
            h, why = cutHoleAt(zp, rad > 0 and randPoint(ctr, math.min(rad, 14)) or ctr, 12)
            if not h then h, why = cutHoleAt(zp, nil, nil) end
            if not h then h = nearestHole(zp); if not h then return nil, why or "no_hole" end end
        end
        if not h then h = nearestHole(zp) end
        if not h then return nil, "need_ice_hole" end
        local away = (h.Position - zp.Position) * Vector3.new(1, 0, 1)
        away = away.Magnitude > 0.1 and away.Unit or Vector3.new(1, 0, 0)
        if mode == "lingkaran" then
            local toC = (center - h.Position) * Vector3.new(1, 0, 1)
            if toC.Magnitude > 1 then away = toC.Unit end
            fs.circleHandled = fs.circleEnds
        end
        local stand = h.Position + away * 4 + Vector3.new(0, 3.2, 0)
        tp(stand, h.Position)
        fs.stand, fs.target, fs.zoneName = stand, h.Position, zoneName
        fs.needHole = false
        return h.Position
    end
    local inside = mode == "lingkaran" and {c = center, r = (fs.circleRadius or 22) - 2} or nil
    local spot = radius > 0 and waterSpotNear(zp, center, radius, inside) or nil
    if mode == "lingkaran" then fs.circleHandled = fs.circleEnds end
    if not spot then spot = waterSpot(zp) end
    if not spot then return nil, "no_water" end
    tp(spot.stand, spot.target)
    fs.stand, fs.target, fs.zoneName = spot.stand, spot.target, zoneName
    return spot.target
end

-- ── lingkaran hoki (EngagementService) ───────────────────────────
local circle = {active = false}
local function zoneForPlace(place)
    place = tostring(place or ""):lower()
    for _, z in ipairs(ZONES) do for _, k in ipairs(z.keys) do if place:find(k, 1, true) then return z.name end end end
end
local function applyEngState(s)
    if type(s) ~= "table" then return end
    local ends = s.luckCircleEnds
    local was = circle.active
    circle.active = ends ~= nil and ends > os.time()
    fs.circleOn = circle.active
    if circle.active and not was then fs.logCount = 0; fs.circleLocked = false end
    if was and not circle.active then fs.circleCenter, fs.circleLocked = nil, false end
    circle.ends, circle.place = ends, s.luckCirclePlace
    circle.zone = circle.active and zoneForPlace(s.luckCirclePlace) or nil
    if circle.active and not was and _G.AKSpyLogFn then pcall(_G.AKSpyLogFn, "CIRCLE", tostring(s.luckCirclePlace), {tostring(ends), n = 1}) end
end
local RSv = game:GetService("ReplicatedStorage")
local function readCircleAttrs()
    local ends, pos = RSv:GetAttribute("LuckCircleEnds"), RSv:GetAttribute("LuckCirclePos")
    if type(ends) == "number" and ends > os.time() and typeof(pos) == "Vector3" then
        local place = RSv:GetAttribute("LuckCirclePlace")
        if not fs.circleFromAttr or (fs.circleCenter and (fs.circleCenter - pos).Magnitude > 1) then
            learnSpot(pos)
            if _G.AKSpyLogFn then pcall(_G.AKSpyLogFn, "CIRCLE", tostring(place), {tostring(pos), tostring(ends), n = 2}) end
        end
        fs.circleOn, fs.circleCenter, fs.circleLocked, fs.circleFromAttr = true, pos, true, true
        fs.circleRadius = tonumber(RSv:GetAttribute("LuckCircleRadius")) or 22
        fs.circleMult = tonumber(RSv:GetAttribute("LuckCircleMult")) or 10
        fs.circleEnds = ends
        circle.active, circle.ends, circle.place = true, ends, place
        circle.zone = zoneForPlace(place) or zoneAt(pos)
    elseif fs.circleFromAttr then
        fs.circleOn, fs.circleCenter, fs.circleFromAttr, fs.circleLocked = false, nil, false, false
        circle.active, circle.zone = false, nil
    end
end
defer(function()
    readCircleAttrs()
    for _, k in ipairs({"LuckCircleEnds", "LuckCirclePos", "LuckCircleRadius", "LuckCirclePlace"}) do
        conns[#conns + 1] = RSv:GetAttributeChangedSignal(k):Connect(readCircleAttrs)
    end
    task.spawn(function() while alive() do task.wait(5); readCircleAttrs() end end)
end)
if EngSvc then defer(function()
    conns[#conns + 1] = EngSvc.Changed:Connect(applyEngState)
    task.spawn(function()
        while alive() do
            local s = await(EngSvc:GetState(), 5); applyEngState(s)
            task.wait(30)
        end
    end)
end) end
-- cari objek lingkaran di dunia: berdasarkan nama, atau cakram datar baru saat event aktif
conns[#conns + 1] = workspace.DescendantAdded:Connect(function(d)
    if not d:IsA("BasePart") then return end
    local n = d.Name
    local byName = n:find("[Ll][Uu][Cc][Kk]") or n:find("[Ll]ingkaran") or n:find("[Hh]oki")
    local disc = false
    if fs.circleOn then
        local wi = workspace:FindFirstChild("WinterIce")
        if wi and d:IsDescendantOf(wi) then return end
        local m = d:FindFirstAncestorOfClass("Model")
        if m and m:FindFirstChildOfClass("Humanoid") then return end
        local s = d.Size
        local lo, hi = math.min(s.X, s.Y, s.Z), math.max(s.X, s.Y, s.Z)
        local mid = s.X + s.Y + s.Z - lo - hi
        disc = lo <= 2 and mid >= 10 and (hi - mid) / hi < 0.2 and not fs.circleLocked and zoneAt(d.Position) ~= nil
        if (fs.logCount or 0) < 80 and (disc or hi >= 8) and appendfile then
            fs.logCount = (fs.logCount or 0) + 1
            pcall(appendfile, "AutoKebun/research/circle_spawn.log", string.format("%s | %s | %s | %s | %s\n", os.date("%H:%M:%S"), d:GetFullName(), d.ClassName, tostring(d.Position), tostring(d.Size)))
        end
    end
    if byName or disc then
        if disc then fs.circleLocked = true end
        local s = d.Size
        fs.circleCenter = d.Position; fs.circleRadius = math.max(s.X, s.Y, s.Z) / 2
        learnSpot(d.Position)
        if _G.AKSpyLogFn then pcall(_G.AKSpyLogFn, "CIRCLEPART", d:GetFullName(), {tostring(d.Position), tostring(d.Size), n = 2}) end
    end
end)

-- ── mancing ──────────────────────────────────────────────────────
local REASON = {
    need_ice_hole = "Perlu lubang es", no_zone = "Bukan area mancing", not_water = "Bukan air", too_far = "Terlalu jauh",
    zone_locked = "Spot terkunci", bag_full = "Tas ikan penuh", no_rod = "Joran belum dipegang", loading = "Data dimuat",
    not_at_shop = "Hanya di Pos Mancing",
}
local function currentZone()
    if cfg.fishCircle and circle.active and circle.zone then return circle.zone end
    return cfg.fishZone
end
local function hideUi()
    local pg = lp:FindFirstChild("PlayerGui"); if not pg then return end
    for _, n in ipairs({"GardenFishingReel", "GardenFishingCatch"}) do
        local g = pg:FindFirstChild(n); if g and g:IsA("ScreenGui") and g.Enabled then g.Enabled = false end
    end
end

local function pestDue() return cfg.autoHama and (st.pestNow == true or st.pestBusy == true) end
local function farmBusyNow() return cfg.fishFarmFirst and (st.busy == true or pestDue() == true) end
local function farmFirstBlock()
    if not cfg.fishFarmFirst then return false end
    if st.busy or pestDue() then fs.lastFarm = os.clock(); return true end
    if os.clock() - (fs.lastFarm or 0) < (cfg.fishHandoff or 3) then return true end
    -- farming minta giliran: serahkan hanya kalau mancing sudah jalan minimal selama jeda (anti pasang-lepas)
    return st.farmWantAt ~= nil and os.clock() - st.farmWantAt < 2.5 and os.clock() - (fs.runSince or 0) >= (cfg.fishHandoff or 3)
end

local function cycleInner()
    if farmBusyNow() then dropFishTools(); setStatus("Farming jalan - mancing ditahan"); task.wait(0.5); return end
    if fs.raidBusy then setStatus("Raid boss berlangsung..."); task.wait(1); return end
    if fs.bagFull and os.clock() - fs.bagFull < 20 then setStatus("Tas ikan penuh - jual dulu di Pos Mancing"); task.wait(2); return end
    if not hrp() then task.wait(1); return end
    local zone = currentZone()
    local me = hrp()
    local invalid = not fs.target or fs.zoneName ~= zone or not fs.stand or fs.needHole or swimmingTooLong()
        or (winterMap() and not holeExists(fs.target))
        or (fs.circleOn and cfg.fishCircle and fs.circleEnds ~= fs.circleHandled and zone == circle.zone)
    if invalid then
        fs.home = fs.home or me.CFrame
        setStatus("Menuju " .. zone .. "...")
        fs.swimSince = nil
        local t, why = prepare(zone)
        if not t then
            fs.fail = (fs.fail or 0) + 1
            setStatus("Gagal siap: " .. tostring(CUT_FAIL[why] or REASON[why] or why) .. " (coba lagi)")
            fs.target = nil; task.wait(math.min(3 * fs.fail, 20)); return
        end
        fs.fail = 0
    elseif (me.Position - fs.stand).Magnitude > 8 then
        setStatus("Kembali ke titik mancing...")
        tp(fs.stand, fs.target)
    end
    if farmBusyNow() then return end
    if not equip("GardenFishingRod") then setStatus("Joran tidak ada di tas"); task.wait(2); return end
    local ok, data = await(FS:Cast(fs.target, cfg.fishPower), 6)
    if ok ~= true or type(data) ~= "table" then
        local why = tostring(data)
        fs.errs += 1
        setStatus("Cast gagal: " .. tostring(REASON[why] or why))
        if why == "need_ice_hole" then fs.needHole = true elseif why == "too_far" or why == "not_water" or why == "no_zone" then fs.target = nil end
        task.wait(1.2); return
    end
    fs.errs = 0; fs.casts += 1
    local id = data.castId
    setStatus(string.format("Menunggu ikan (%.1fs)...", data.waitHint or 0))
    local t0 = os.clock()
    while alive() and cfg.fishAuto and not fs.hooks[id] and os.clock() - t0 < (data.waitHint or 4) + 5 do
        if fs.escaped and fs.escaped.id == id then break end
        if farmBusyNow() then fs.yielded = true; break end
        local ch = lp.Character
        if ch and not ch:FindFirstChildWhichIsA("Tool") then fs.unequips = (fs.unequips or 0) + 1; fs.lastUnequip = os.clock() - t0; equip("GardenFishingRod") end
        nap(0.25)
    end
    local h = fs.hooks[id]; fs.hooks[id] = nil
    if fs.yielded and h then fs.yielded = false end
    if fs.yielded then fs.yielded = false; fs.cancels = (fs.cancels or 0) + 1; pcall(function() FS:CancelCast(id) end); dropFishTools(); setStatus("Farming jalan - mancing ditahan"); return end
    if not h then pcall(function() FS:CancelCast(id) end); setStatus("Tidak ada sambaran, ulang"); task.wait(0.5); return end
    setStatus("Menarik ikan " .. tostring(h.rarity) .. "...")
    task.wait(cfg.fishDelay)
    local taps = math.ceil((1 - (h.start or 0.25)) / math.max(h.gain or 0.15, 0.05)) + 2
    local t1 = os.clock()
    local rok, rres = await(FS:Reel(id, taps, true), 6)
    fs.reelLog = fs.reelLog or {}
    local rec = {ok = rok, res = tostring(rres), taps = taps, delay = cfg.fishDelay, took = os.clock() - t1, rar = h.rarity}
    for k, v in pairs(h) do if type(v) == "number" or type(v) == "string" or type(v) == "boolean" then rec["h_" .. k] = v end end
    table.insert(fs.reelLog, rec); if #fs.reelLog > 40 then table.remove(fs.reelLog, 1) end
    if rok ~= true then setStatus("Ikan lepas, ulang"); task.wait(0.4) end
end

local function cycle()
    if farmFirstBlock() then
        fs.wasBlocked = true
        if st.busy then dropFishTools() end
        setStatus(st.busy and "Farming jalan - mancing ditahan" or "Memberi giliran farming...")
        task.wait(0.15); return
    end
    if fs.wasBlocked or not fs.runSince then fs.wasBlocked = false; fs.runSince = os.clock() end
    st.fishLock = true
    if st.busy and cfg.fishFarmFirst then st.fishLock = false; return end
    local ok, err = pcall(cycleInner)
    st.fishLock = false
    if not ok then error(err, 0) end
end

local fishThread
local function startFish()
    if fishThread then return end
    fishThread = task.spawn(function()
        if lp:GetAttribute("AutoFishing") == true then pcall(function() FS:SetAutoFishing(false) end) end
        while alive() and cfg.fishAuto do
            local ok, err = pcall(cycle)
            if not ok then fs.errs += 1; setStatus("Error: " .. tostring(err):sub(1, 60)); task.wait(1.5) end
            task.wait(0.05)
        end
        fishThread = nil
        st.fishLock = false
        dropFishTools()
        setStatus("Berhenti.")
        if cfg.fishReturn and fs.home and not fs.raidBusy and alive() then tp(fs.home.Position, fs.home.Position + fs.home.LookVector) end
        fs.home, fs.target, fs.stand = nil, nil, nil
    end)
end
local watched = {}
local function watchUi(g)
    if watched[g] or not g:IsA("ScreenGui") then return end
    if g.Name ~= "GardenFishingReel" and g.Name ~= "GardenFishingCatch" then return end
    watched[g] = true
    conns[#conns + 1] = g:GetPropertyChangedSignal("Enabled"):Connect(function()
        if cfg.fishAuto and cfg.fishHideUi and g.Enabled then g.Enabled = false end
    end)
end
defer(function()
    local pg = lp:WaitForChild("PlayerGui", 10); if not pg then return end
    for _, g in ipairs(pg:GetChildren()) do watchUi(g) end
    conns[#conns + 1] = pg.ChildAdded:Connect(watchUi)
end)

-- ── raid boss ────────────────────────────────────────────────────
local raid = {id = nil, used = {}, ko = {}, sent = 0, went = false}
local styles
local function bestFish(bossEl)
    if not DuelSvc then return nil end
    if not styles then styles = await(DuelSvc:GetStyles(), 6) or {} end
    local list = await(DuelSvc:ListDuelFish(), 8)
    if type(list) ~= "table" then return nil end
    local best, bs
    for _, f in ipairs(list) do
        local info = FishCatalog.ById[f.id]
        if info and not raid.ko[f.u] and not raid.used[f.u] then
            local el = (styles[f.id] or {}).element or "air"
            local adv = BEATS[el] == bossEl and 1.5 or (BEATS[bossEl] == el and 0.7 or 1)
            local base = f.pw or ((RARITY_ORDER[info.rarity] or 1) * 100 + (f.lv or 1))
            local score = base * adv
            if not bs or score > bs then best, bs = {u = f.u, id = f.id, adv = adv, el = el, lv = f.lv, pw = base}, score end
        end
    end
    return best
end
local function raidEnd()
    if not fs.raidBusy then return end
    fs.raidBusy = false
    if raid.home and alive() then tp(raid.home.Position, raid.home.Position + raid.home.LookVector); raid.home = nil end
    raid.id, raid.went = nil, false
    setStatus("Raid selesai.")
end
local function raidTick(svc)
    svc = svc or RaidSvc
    local s = await(svc:GetActive(), 5)
    if type(s) ~= "table" or (s.state ~= "lobby" and s.state ~= "battle") then raidEnd(); return end
    if s.id ~= raid.id then
        raid = {id = s.id, used = {}, ko = {}, sent = 0, went = false, home = hrp() and hrp().CFrame or nil}
    end
    fs.raidBusy = true
    local mine, aliveMine = 0, false
    for _, f in ipairs(s.fighters or {}) do
        if f.userId == lp.UserId then
            mine += 1; raid.used[f.uid] = true
            if f.ko then raid.ko[f.uid] = true else aliveMine = true end
        end
    end
    raid.sent = math.max(raid.sent, mine)
    if not aliveMine and raid.sent < MAX_RAID_FISH then
        local el = s.boss and s.boss.element or "air"
        local pick = bestFish(el)
        if pick then
            local ok, why = await(svc:Join(pick.u), 6)
            setStatus(string.format("Raid: kirim %s (%s pw%.0f x%.1f) -> %s", tostring(pick.id), pick.el, pick.pw or 0, pick.adv, tostring(ok == true and "ok" or why)))
            if ok == true then raid.used[pick.u] = true; raid.sent += 1 end
        else
            setStatus("Raid: tidak ada ikan layak dikirim")
        end
    end
    if not raid.went then
        raid.went = true
        await(svc:GoToArena(), 6)
    end
end
task.spawn(function()
    while alive() do
        if cfg.fishRaid and RaidSvc then
            local ok, err = pcall(raidTick)
            if not ok then warn("[AutoKebun] raid: " .. tostring(err)) end
            task.wait(3)
        else
            if fs.raidBusy then pcall(raidEnd) end
            task.wait(2)
        end
    end
end)

-- ── GUI ──────────────────────────────────────────────────────────
AK.toggles = AK.toggles or {}; AK.fishUi = AK.fishUi or {}
local Tab = Win:CreateTab("Mancing", 0)
local isVip = lp:GetAttribute("VipFishing") == true
local syncing = false
local StatusPara = Tab:CreateParagraph({Title = "Status Mancing", Content = "Siap."})
Tab:CreateSection("Auto Mancing")
local turboT, vipT
turboT = Tab:CreateToggle({Name = "Auto Mancing Turbo (lewati animasi)", CurrentValue = false, Callback = function(v)
    if syncing then return end
    cfg.fishAuto = v
    if v then
        if cfg.fishVip then cfg.fishVip = false; pcall(function() FS:SetAutoFishing(false) end); if vipT then syncing = true; pcall(function() vipT:Set(false) end); syncing = false end end
        startFish()
    end
end})
AK.toggles.fishAuto = turboT
if isVip then
    vipT = Tab:CreateToggle({Name = "Auto Mancing VIP (bawaan server)", CurrentValue = false, Callback = function(v)
        if syncing then return end
        cfg.fishVip = v
        if v then cfg.fishAuto = false; syncing = true; pcall(function() turboT:Set(false) end); syncing = false end
        pcall(function() FS:SetAutoFishing(v) end)
    end})
    AK.toggles.fishVip = vipT
end
AK.fishUi.fishDelay = Tab:CreateSlider({Name = "Jeda Tarik Ikan (anti nyangkut)", Range = {0.2, 1.5}, Increment = 0.05, Suffix = " dtk", CurrentValue = cfg.fishDelay, Callback = function(v) cfg.fishDelay = v end})
AK.toggles.fishFarmFirst = Tab:CreateToggle({Name = "Prioritas Farming (mancing berhenti saat farming jalan)", CurrentValue = true, Callback = function(v) cfg.fishFarmFirst = v end})
AK.fishUi.fishHandoff = Tab:CreateSlider({Name = "Jeda ganti giliran farming/mancing", Range = {1, 10}, Increment = 1, Suffix = " dtk", CurrentValue = cfg.fishHandoff, Callback = function(v) cfg.fishHandoff = v end})
AK.toggles.fishHideUi = Tab:CreateToggle({Name = "Sembunyikan UI Reel/Tangkapan", CurrentValue = true, Callback = function(v) cfg.fishHideUi = v end})
AK.toggles.fishReturn = Tab:CreateToggle({Name = "Kembali ke posisi awal saat berhenti", CurrentValue = true, Callback = function(v) cfg.fishReturn = v end})

Tab:CreateSection("Region & Lubang Es")
local zoneNames = {}
for _, z in ipairs(ZONES) do zoneNames[#zoneNames + 1] = z.name end
AK.fishUi.fishZone = Tab:CreateDropdown({Name = "Region Mancing", Options = zoneNames, CurrentOption = {cfg.fishZone}, MultipleOptions = false, Callback = function(o)
    local n = type(o) == "table" and o[1] or o
    if type(n) == "string" and n ~= cfg.fishZone then cfg.fishZone = n; fs.target = nil end
end})
Tab:CreateButton({Name = "Teleport ke Region", Callback = function()
    task.spawn(function()
        setStatus("Teleport ke " .. cfg.fishZone .. "...")
        local t, why = prepare(cfg.fishZone)
        setStatus(t and ("Di " .. cfg.fishZone) or ("Gagal: " .. tostring(CUT_FAIL[why] or REASON[why] or why)))
    end)
end})
AK.toggles.fishRandom = Tab:CreateToggle({Name = "Titik mancing acak (sekitar spawn Lingkaran Hoki)", CurrentValue = true, Callback = function(v) cfg.fishRandom = v; fs.target = nil end})
AK.fishUi.fishRandRadius = Tab:CreateSlider({Name = "Radius acak (stud)", Range = {3, 25}, Increment = 1, Suffix = " stud", CurrentValue = cfg.fishRandRadius, Callback = function(v) cfg.fishRandRadius = v end})
AK.toggles.fishHole = Tab:CreateToggle({Name = "Buat lubang otomatis (Gergaji Es) / pakai lubang pemain lain", CurrentValue = true, Callback = function(v) cfg.fishHole = v end})

Tab:CreateSection("Event")
AK.toggles.fishCircle = Tab:CreateToggle({Name = "Ikuti Lingkaran Hoki (Luck 10x)", CurrentValue = true, Callback = function(v) cfg.fishCircle = v; fs.target = nil end})
if RaidSvc then
    AK.toggles.fishRaid = Tab:CreateToggle({Name = "Ikut Boss Raid (pilih ikan terkuat)", CurrentValue = false, Callback = function(v) cfg.fishRaid = v end})
end
Tab:CreateParagraph({Title = "Tentang Mancing", Content =
    "Alur: lempar kail → server kirim sambaran → tarik ikan. Mode Turbo memanggil langsung tanpa animasi, siklus ±5 detik (VIP bawaan ±9 detik).\n" ..
    "Event es: mancing butuh lubang. Lubang dibuat Gergaji Es di area mancing, dan boleh pakai lubang pemain lain yang sudah ada. Satu pemain hanya punya satu lubang aktif.\n" ..
    "Lingkaran Hoki: area di kolam dengan Luck 10x, muncul berkala. Script membaca statusnya dan pindah ke kolam itu. Titik mancing diacak: di sekitar lingkaran bila terdeteksi, lalu di sekitar spawn yang pernah dipelajari, selain itu acak di dalam region.\n" ..
    "Boss Raid: ikan dipilih berdasarkan elemen (air>api>arwah>bumi>air, damage x1.5), lalu rarity dan level. Maks 3 ikan per raid.\n" ..
    "Prioritas Farming: saat modul farming sedang bekerja, mancing otomatis berhenti, lemparan yang menggantung dibatalkan, lalu lanjut sendiri 1.5 detik setelah farming selesai.\nAuto Mancing VIP hanya muncul untuk akun VIP Memancing."})

task.spawn(function()
    while alive() do
        local c = ""
        if circle.active then c = "\nLingkaran Hoki aktif di " .. tostring(circle.place) end
        local txt = string.format("%s\nLempar: %d  |  Dapat: %d  |  Terakhir: %s\nNotif game: %s%s", fs.status, fs.casts, fs.caught, fs.last, tostring(fs.toast):sub(1, 80), c)
        if txt ~= fs.lastTxt then fs.lastTxt = txt; pcall(function() StatusPara:Set({Title = "Status Mancing", Content = txt}) end) end
        task.wait(1)
    end
end)

pcall(function()
    local order = {Master = 1, Farming = 2, Mancing = 3, ["Bibit & Jual"] = 4, Ternak = 5, Utilitas = 6}
    local roots = {}
    if gethui then roots[#roots + 1] = gethui() end
    roots[#roots + 1] = game:GetService("CoreGui")
    for _, root in ipairs(roots) do
        for _, g in ipairs(root:GetChildren()) do
            local main = g:FindFirstChild("Main")
            local tl = main and main:FindFirstChild("TabList", true)
            if tl and tl:FindFirstChild("Farming") then
                for n, o in pairs(order) do local b = tl:FindFirstChild(n); if b then b.LayoutOrder = o end end
            end
        end
    end
end)

AK.hooks[#AK.hooks + 1] = function()
    cfg.fishAuto, cfg.fishRaid, cfg.fishCircle = false, false, false
    st.fishLock = false
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    for _, fn in ipairs(restore) do pcall(fn) end
    if _G.AKSpyUninstall then pcall(_G.AKSpyUninstall) end
end
for _, f in ipairs(deferred) do local ok, e = pcall(f); if not ok then warn("[AutoKebun] fishing init: " .. tostring(e)) end end
AK.fishing = {fs = fs, circle = circle, prepare = prepare, raidTick = raidTick, cutHoleAt = cutHoleAt, start = startFish}
print("[AutoKebun] Fishing v1.0 loaded. VIP=" .. tostring(isVip))

end
__M["core"] = function(...)
-- AutoKebun v3.1 Core
if _G.AutoKebunRunning then _G.AutoKebunStop = true; task.wait(0.5) end
_G.AutoKebunRunning = true; _G.AutoKebunStop = false

local Players = game:GetService("Players")
local RS      = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS     = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local lp   = Players.LocalPlayer
local Knit = require(RS.Packages.Knit)
local FC   = require(RS.Shared.FarmCatalog)
local FG   = require(RS.Shared.FarmGrid)
local FA   = require(RS.Shared.FarmAnim)

local FarmService, TernakService, EconomyService
pcall(function() FarmService    = Knit.GetService("FarmService") end)
pcall(function() TernakService  = Knit.GetService("TernakService") end)
pcall(function() EconomyService = Knit.GetService("EconomyService") end)

-- ── Grid constants ──────────────────────────────────────
local TILE = FC.TILE; local GX = FC.FIELD.GX; local GZ = FC.FIELD.GZ; local GY = FC.FIELD.y
local SUMUR_POS  = Vector3.new(120, 9, 120)
local PAKAN_POS  = Vector3.new(254.59, 6.35, 82.92)  -- TempatPakan kandang ternak

-- Animation wait times (from FarmAnim.Clips)
local ANIM_LEN = {cangkul=1.0, siram=1.7, bibit=0.4, pestisida=1.6}

-- Build valid tile set
local ALL_TILES, TILE_SET = {}, {}
do
    for rowIdx, row in ipairs(FG.ROWS) do
        local wz = GZ + rowIdx*TILE + TILE/2
        for pi = 1, #row, 2 do
            local cMin, cMax = row[pi], row[pi+1]
            if cMin and cMax then
                for col = cMin, cMax do
                    local p = Vector3.new(GX+col*TILE+TILE/2, GY, wz)
                    table.insert(ALL_TILES, p)
                    TILE_SET[math.round(p.X*10).."_"..math.round(p.Z*10)] = true
                end
            end
        end
    end
end

local SEEDS_BY_SELL = {}
do
    local t = {}
    for _, v in ipairs(FC.List) do table.insert(t, v) end
    table.sort(t, function(a,b) return a.sell > b.sell end)
    SEEDS_BY_SELL = t
end

-- ── Config ──────────────────────────────────────────────
local cfg = {
    masterAuto  = false,
    autoTile    = false,
    autoPlant   = false,
    autoWater   = false,
    autoHarvest = false,
    autoBuy     = false,
    autoSell    = false,
    autoHama    = false,
    helpOthers  = false,
    autoTernak  = false,
    tilePattern = "grid6x6",
    selectedSeed= "sawit",
    buyBudget   = 10000,
    buyQty      = 10,
    sellMinQty  = 5,
    fly         = false,
    flySpeed    = 60,
    antiIdle    = true,   -- ON by default
    buyPakanQty = 50,    -- qty beli pakan sekaligus
    anchor      = false,
    antiFling   = false,
    antiItem    = false,
}

-- ── State ───────────────────────────────────────────────
local st = {
    farmData    = nil, coins = 0,
    hama_watched= false,
    lastHarvest = 0, lastBuy = 0, lastSell = 0,
    lastPet     = 0, lastHelp = 0, lastRefill = 0,
    lastTile    = 0, lastPlant = 0,
    petCooldown = 0,
    busy        = false,  -- prevents overlapping tool use
    flying      = false, flyConn = nil,
    idleTask    = nil, anchorConn = nil, anchorCF = nil,
    flingConn   = nil, itemConn   = nil,
}

-- ── Helpers ─────────────────────────────────────────────
local function notify(msg, dur)
    pcall(function()
        StarterGui:SetCore("SendNotification",{Title="AutoKebun",Text=msg,Duration=dur or 3})
    end)
end
local function getChar() return lp.Character end
local function getHRP()  local c=getChar(); return c and c:FindFirstChild("HumanoidRootPart") end

-- Home position (saved before first blink per batch)
-- Blink to position: ground-corrected + face target + save/restore velocity
-- Inspired by production script technique (CFrame.lookAt + ground raycast)
local function tpTo(pos, lookTarget)
    local h = getHRP(); if not h then return end
    local char = getChar()
    -- Ground raycast so Y is correct
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    if char then params.FilterDescendantsInstances = {char} end
    local hum  = char and char:FindFirstChild("Humanoid")
    local hipH = hum and hum.HipHeight or 2.0
    local halfY = h.Size.Y / 2
    local ray = workspace:Raycast(pos + Vector3.new(0,6,0), Vector3.new(0,-20,0), params)
    local landY = ray and (ray.Position.Y + hipH + halfY) or (pos.Y + 2.5)
    local land  = Vector3.new(pos.X, landY, pos.Z)
    -- Face toward lookTarget (unnoticeable natural rotation)
    local look  = lookTarget or Vector3.new(pos.X, landY, pos.Z + 0.001)
    h.CFrame = CFrame.lookAt(land, look)
    h.AssemblyLinearVelocity  = Vector3.zero
    h.AssemblyAngularVelocity = Vector3.zero
    task.wait(0.12)
end


-- ── Checkpoint system ───────────────────────────────────
-- Save player position before a batch, restore after.
-- restore() is a no-op if player moved < 2 studs (meaning
-- server already put them somewhere sensible).
local checkpoint = {cf = nil, char = nil}

local function saveCheckpoint()
    local h = getHRP()
    if not h then return end
    checkpoint.cf   = h.CFrame
    checkpoint.char = getChar()
end

local function restoreCheckpoint()
    local h    = getHRP()
    local saved = checkpoint.cf
    if not h or not saved then return end
    if checkpoint.char ~= getChar() then return end  -- respawned, skip
    -- Only restore if we actually moved (> 2 studs away from save point)
    if (h.Position - saved.Position).Magnitude < 2 then return end
    h.CFrame = saved
    h.AssemblyLinearVelocity  = Vector3.zero
    h.AssemblyAngularVelocity = Vector3.zero
    task.wait(0.08)
end


local function equipSingle(kind)
    local char = getChar(); if not char then return false end
    -- Tool farm tidak ada di tas: jangan lepas joran/gergaji (mencegah cast batal dan streak putus)
    local have = false
    for _, bag in ipairs({char, lp.Backpack}) do
        for _, t in ipairs(bag:GetChildren()) do
            if t:IsA("Tool") and t:GetAttribute("FarmTool") == kind then have = true end
        end
    end
    if not have then return true end  -- server menerima Use tanpa tool; jangan batalkan pekerjaan farm
    -- Satu tool saja: lepas SEMUA tool lain (termasuk joran & gergaji), bukan cuma tool farm
    for _, t in ipairs(char:GetChildren()) do
        if t:IsA("Tool") and t:GetAttribute("FarmTool") ~= kind then
            t.Parent = lp.Backpack
        end
    end
    -- Find and equip the target tool
    for _, bag in ipairs({char, lp.Backpack}) do
        for _, t in ipairs(bag:GetChildren()) do
            if t:IsA("Tool") and t:GetAttribute("FarmTool")==kind then
                if bag ~= char then t.Parent = char; task.wait(0.08) end
                return true
            end
        end
    end
    return false
end

local function unequipAll()
    local char = getChar(); if not char then return end
    for _, t in ipairs(char:GetChildren()) do
        if t:IsA("Tool") and t:GetAttribute("FarmTool") then
            t.Parent = lp.Backpack
        end
    end
end

-- Wait for animation to finish before next action
local function waitAnim(kind)
    local char = getChar(); if not char then return end
    local maxWait = (ANIM_LEN[kind] or 1.0) + 0.3
    local t0 = os.clock()
    task.wait(0.1)
    while FA.IsPlaying(char) and (os.clock()-t0) < maxWait do
        task.wait(0.05)
    end
    task.wait(0.05)
end

-- Use a farm tool on a position: equip → tp → wait no anim → Use → wait anim
local function useFarmTool(kind, pos, id)
    if not FarmService then return false end
    equipSingle(kind)  -- tool tidak wajib: server menerima Use tanpa tool terpegang
    tpTo(pos)
    -- Make sure no animation is playing before sending
    local char = getChar()
    if char then
        local t0 = os.clock()
        while FA.IsPlaying(char) and os.clock()-t0 < 2 do task.wait(0.05) end
    end
    local success = false
    FarmService:Use(kind, pos, id):andThen(function(ok)
        success = ok ~= false
    end)
    waitAnim(kind)
    return success
end

local function getLadang()
    local k = workspace:FindFirstChild("KebunWarga"); return k and k:FindFirstChild("Ladang")
end
local function getTiles() local l=getLadang(); return l and l:GetChildren() or {} end
local function myTiles()
    local out={}
    for _,t in ipairs(getTiles()) do
        if t:GetAttribute("Owner")==lp.UserId then table.insert(out,t) end
    end
    return out
end

local function refreshData(cb)
    if not FarmService then return end
    FarmService:GetState():andThen(function(s)
        if type(s)=="table" then st.farmData=s; if cb then cb(s) end end
    end)
end
local function getSeed(id)  return (st.farmData and st.farmData.seeds and st.farmData.seeds[id]) or 0 end
local function getCanLv()   return st.farmData and st.farmData.can or 0 end

-- ── Tile patterns ───────────────────────────────────────
local PATTERNS = {
    grid6x6=(function() local t={} for r=0,5 do for c=0,5 do table.insert(t,{c,r}) end end return t end)(),
    grid4x4=(function() local t={} for r=0,3 do for c=0,3 do table.insert(t,{c,r}) end end return t end)(),
    grid3x3=(function() local t={} for r=0,2 do for c=0,2 do table.insert(t,{c,r}) end end return t end)(),
    heart={
        {1,0},{2,0},{4,0},{5,0},
        {0,1},{1,1},{2,1},{3,1},{4,1},{5,1},{6,1},
        {0,2},{1,2},{2,2},{3,2},{4,2},{5,2},{6,2},
        {1,3},{2,3},{3,3},{4,3},{5,3},
        {2,4},{3,4},{4,4},{3,5},
    },
    cross={
        {2,0},{3,0},{4,0},{1,1},{2,1},{3,1},{4,1},{5,1},
        {0,2},{1,2},{2,2},{3,2},{4,2},{5,2},{6,2},
        {1,3},{2,3},{3,3},{4,3},{5,3},{2,4},{3,4},{4,4},
    },
    line=(function() local t={} for c=0,32 do table.insert(t,{c,0}) end return t end)(),
}
local function snapGrid(pos)
    local col=math.round((pos.X-GX)/TILE); local row=math.round((pos.Z-GZ)/TILE)
    return Vector3.new(GX+col*TILE+TILE/2, GY, GZ+row*TILE+TILE/2)
end
local function tileValid(pos)
    return TILE_SET[math.round(pos.X*10).."_"..math.round(pos.Z*10)]==true
end
local function patternPositions(anchor, name)
    local snap=snapGrid(anchor); local offs=PATTERNS[name] or PATTERNS.grid6x6
    local c0=math.round((snap.X-GX)/TILE); local r0=math.round((snap.Z-GZ)/TILE)
    local out={}
    for _,off in ipairs(offs) do
        local p=Vector3.new(GX+(c0+off[1])*TILE+TILE/2, GY, GZ+(r0+off[2])*TILE+TILE/2)
        if tileValid(p) then table.insert(out,p) end
    end
    return out
end
local function findBestAnchor(name)
    local offs=PATTERNS[name] or PATTERNS.grid6x6
    local best,bestN=ALL_TILES[1],0
    for i=1,#ALL_TILES,6 do
        local a=ALL_TILES[i]; local c0=math.round((a.X-GX)/TILE); local r0=math.round((a.Z-GZ)/TILE)
        local n=0
        for _,off in ipairs(offs) do
            if tileValid(Vector3.new(GX+(c0+off[1])*TILE+TILE/2,GY,GZ+(r0+off[2])*TILE+TILE/2)) then n=n+1 end
        end
        if n>bestN then bestN=n; best=a end
    end
    return best,bestN,#offs
end

-- ── Refill penyiram ─────────────────────────────────────
local function refillPenyiram()
    if os.clock()-st.lastRefill < 2 then return end
    saveCheckpoint()
    local kebun=workspace:FindFirstChild("KebunWarga"); if not kebun then return end
    local prompt
    for _,v in ipairs(kebun:GetDescendants()) do
        if v:IsA("ProximityPrompt") and v.Name=="IsiPrompt" then prompt=v; break end
    end
    if not prompt then notify("Sumur tidak ditemukan!"); return end
    tpTo(SUMUR_POS); task.wait(0.2)
    fireproximityprompt(prompt); task.wait(0.6)
    refreshData(); st.lastRefill=os.clock()
    restoreCheckpoint()
    notify("Penyiram diisi penuh! (30/30)")
end

-- ── Auto Tile ───────────────────────────────────────────
local function doAutoTile()
    if st.busy or st.fishLock or not FarmService then return end
    if os.clock()-st.lastTile < 1 then return end
    saveCheckpoint()
    local maxT=tonumber(lp:GetAttribute("FarmMaxTiles")) or FC.MAX_TILES
    local curT=tonumber(lp:GetAttribute("FarmTiles")) or 0
    if curT>=maxT then return end
    st.busy=true
    local anchor=findBestAnchor(cfg.tilePattern)
    local positions=patternPositions(anchor,cfg.tilePattern)
    local placed,limit=0,math.min(maxT-curT,3)
    for _,pos in ipairs(positions) do
        if placed>=limit then break end
        local taken=false
        for _,t in ipairs(getTiles()) do
            if FC.TileKey(t.Position)==FC.TileKey(pos) then taken=true; break end
        end
        if not taken then
            local conflict=false
            for _,nk in ipairs(FC.Neighbours(FC.TileKey(pos))) do
                for _,t in ipairs(getTiles()) do
                    if FC.TileKey(t.Position)==nk then
                        local ow=t:GetAttribute("Owner")
                        if ow and ow~=lp.UserId then conflict=true; break end
                    end
                end
                if conflict then break end
            end
            if not conflict then
                useFarmTool("cangkul",pos,nil); placed=placed+1
            end
        end
    end
    if placed>0 then st.lastTile=os.clock() end
    restoreCheckpoint()
    st.busy=false
end

-- ── Auto Plant ──────────────────────────────────────────
local function doAutoPlant()
    if st.busy or st.fishLock or not FarmService then return end
    if os.clock()-st.lastPlant < 1 then return end
    saveCheckpoint()
    local seedId=cfg.selectedSeed
    if getSeed(seedId)<=0 then
        for _,s in ipairs(SEEDS_BY_SELL) do if getSeed(s.id)>0 then seedId=s.id; break end end
        if getSeed(seedId)<=0 then return end
    end
    st.busy=true
    for _,tile in ipairs(myTiles()) do
        if not tile:GetAttribute("Seed") and tile:GetAttribute("Tilled") then
            useFarmTool("bibit", tile.Position, seedId)
        end
    end
    restoreCheckpoint()
    st.lastPlant=os.clock(); st.busy=false
end

-- ── Auto Water — equip once, tp per tile, wait anim ─────
local function doAutoWater()
    if st.busy or st.fishLock or not FarmService then return end
    -- Build dry tile list (mine, has seed, not wet, not dead, growing)
    local dryTiles = {}
    for _, tile in ipairs(myTiles()) do
        local seed  = tile:GetAttribute("Seed")
        local wet   = tile:GetAttribute("Wet")
        local dead  = tile:GetAttribute("Dead")
        local grown = tile:GetAttribute("Grown") or 0
        local need  = tile:GetAttribute("Need")  or 1
        if seed and not wet and not dead and grown < need then
            table.insert(dryTiles, tile)
        end
    end
    if #dryTiles == 0 then return end
    st.busy = true
    saveCheckpoint()
    -- Refill if empty
    if getCanLv() <= 0 then
        refillPenyiram(); task.wait(0.9); refreshData(); task.wait(0.3)
    end
    if not equipSingle("siram") then st.busy=false; restoreCheckpoint(); return end

    -- Check if VIP penyiram (waters 3 horizontal tiles per Use call)
    local isVip = false
    for _, bag in ipairs({getChar(), lp.Backpack}) do
        if bag then
            for _, t in ipairs(bag:GetChildren()) do
                if t:IsA("Tool") and t:GetAttribute("FarmTool")=="siram"
                    and t:GetAttribute("VipTool")==true then
                    isVip = true
                end
            end
        end
    end

    local done = 0
    if isVip then
        -- VIP: 1 Use() waters center + col-1 + col+1 on same row
        -- Group dry tiles by row, pick greedy targets (every 3rd)
        local byRow = {}
        local keyToTile = {}
        for _, tile in ipairs(dryTiles) do
            local key = FC.TileKey(tile.Position)
            local col, row = key:match("^(-?%d+)_(-?%d+)$")
            col, row = tonumber(col), tonumber(row)
            if not byRow[row] then byRow[row] = {} end
            table.insert(byRow[row], {col=col, tile=tile, key=key})
            keyToTile[key] = tile
        end
        -- Build target list
        local targets = {}  -- {tile, pos}
        for row, cols in pairs(byRow) do
            table.sort(cols, function(a,b) return a.col < b.col end)
            local covered = {}
            for _, entry in ipairs(cols) do
                if not covered[entry.col] then
                    table.insert(targets, {tile=entry.tile, pos=entry.tile.Position})
                    covered[entry.col-1] = true
                    covered[entry.col]   = true
                    covered[entry.col+1] = true
                end
            end
        end
        -- Execute: blink to each target, fire Use
        for _, target in ipairs(targets) do
            if getCanLv() <= 0 then
                unequipAll()
                refillPenyiram(); task.wait(0.9); refreshData(); task.wait(0.3)
                if getCanLv() <= 0 then break end
                if not equipSingle("siram") then break end
            end
            local h = getHRP(); if not h then break end
            tpTo(target.pos + Vector3.new(3, 2.5, 0), target.pos)
            local char = getChar()
            if char then
                local t0 = os.clock()
                while FA.IsPlaying(char) and os.clock()-t0 < 2 do task.wait(0.05) end
            end
            FarmService:Use("siram", target.pos, nil)
            task.wait(ANIM_LEN.siram + 0.1)
            -- Count how many actually got wet (up to 3)
            local center_key = FC.TileKey(target.pos)
            local col0, row0 = center_key:match("^(-?%d+)_(-?%d+)$")
            col0, row0 = tonumber(col0), tonumber(row0)
            for dc = -1, 1 do
                local nk = (col0+dc).."_"..row0
                local nt = keyToTile[nk]
                if nt and nt:GetAttribute("Wet") then done = done + 1 end
            end
            if _G.AutoKebunStop then break end
        end
    else
        -- Non-VIP: 1-per-1 blink
        for _, tile in ipairs(dryTiles) do
            if getCanLv() <= 0 then
                unequipAll()
                refillPenyiram(); task.wait(0.9); refreshData(); task.wait(0.3)
                if getCanLv() <= 0 then break end
                if not equipSingle("siram") then break end
            end
            local h = getHRP(); if not h then break end
            tpTo(tile.Position + Vector3.new(3, 2.5, 0), tile.Position)
            local char = getChar()
            if char then
                local t0 = os.clock()
                while FA.IsPlaying(char) and os.clock()-t0 < 2 do task.wait(0.05) end
            end
            FarmService:Use("siram", tile.Position, nil)
            task.wait(ANIM_LEN.siram + 0.1)
            -- Retry once if still dry
            if not tile:GetAttribute("Wet") then
                if h then h.CFrame = CFrame.new(tile.Position + Vector3.new(0, 2.5, 3)) end
                task.wait(0.15)
                FarmService:Use("siram", tile.Position, nil)
                task.wait(ANIM_LEN.siram + 0.1)
            end
            if tile:GetAttribute("Wet") then done = done + 1 end
            if _G.AutoKebunStop then break end
        end
    end

    unequipAll(); refreshData()
    if done > 0 then
        local mode = isVip and " (VIP 3x)" or ""
        notify("Siram "..done.."/"..#dryTiles.." tanaman"..mode)
    end
    restoreCheckpoint()
    st.busy = false
end


local function doAutoHarvest()
    if not FarmService then return end
    local ready=0
    for _,tile in ipairs(myTiles()) do
        local g=tile:GetAttribute("Grown") or 0; local n=tile:GetAttribute("Need") or 1
        if tile:GetAttribute("Seed") and n<=g and not tile:GetAttribute("Dead") then ready=ready+1 end
    end
    if ready>0 then
        FarmService:HarvestAll(); task.wait(0.5); refreshData()
        notify("Panen "..ready.." tanaman!")
    end
end

-- ── Auto Buy ────────────────────────────────────────────
local function doAutoBuy()
    if not FarmService then return end
    if os.clock()-st.lastBuy < 4 then return end
    -- Trigger: if buyMinQty > 0, only buy when stock < buyMinQty
    local minQ = cfg.buyMinQty or 0
    if minQ > 0 and getSeed(cfg.selectedSeed) >= minQ then return end
    local today=FC.Day(math.floor(workspace:GetServerTimeNow()))
    local seedId,seedData=cfg.selectedSeed,FC.ById[cfg.selectedSeed]
    if not seedData or not FC.InSeason(seedId,today) then
        for _,s in ipairs(SEEDS_BY_SELL) do
            if FC.InSeason(s.id,today) then seedId=s.id; seedData=s; break end
        end
    end
    if not seedData then return end
    local cost=seedData.price*cfg.buyQty
    if st.coins<cost+cfg.buyBudget then return end
    FarmService:BuySeed(seedId,cfg.buyQty):andThen(function(ok)
        if ok then refreshData(); notify("Beli "..cfg.buyQty.."x "..seedData.name) end
    end)
    st.lastBuy=os.clock()
end

local function doAutoSell()
    if not FarmService then return end
    local crops=st.farmData and st.farmData.crops or {}
    if #crops>=cfg.sellMinQty then
        FarmService:Sell("all"):andThen(function(earned)
            if earned and earned>0 then refreshData(); notify("Jual panen +"..tostring(earned)) end
        end)
    end
end

-- ── Auto Hama ───────────────────────────────────────────
local function ownPest(tile)
    if not tile:GetAttribute("Pest") then return false end
    if tile:GetAttribute("Owner")~=lp.UserId and not cfg.helpOthers then return false end
    local ra=tile:GetAttribute("ReadyAt")
    if type(ra)~="number" then return true end
    return ra-os.time() <= (cfg.hamaLead or 60)
end
local function scanPest()
    local kebun=workspace:FindFirstChild("KebunWarga"); local l=kebun and kebun:FindFirstChild("Ladang")
    if not l then return nil end
    for _,t in ipairs(l:GetChildren()) do if ownPest(t) then return t end end
    return nil
end
local function handlePest(tile)
    if not cfg.autoHama or not FarmService or st.busy or st.pestBusy or not ownPest(tile) then return end
    st.pestBusy=true
    local t0=os.clock()
    while st.fishLock and os.clock()-t0<4 do task.wait(0.1) end
    local ok,err=pcall(function()
        saveCheckpoint()
        useFarmTool("pestisida",tile.Position,nil)
        unequipAll()
        restoreCheckpoint()
    end)
    st.pestBusy=false
    if not ok then warn("[AutoKebun] hama: "..tostring(err)) end
end
task.spawn(function()
    while not _G.AutoKebunStop do
        local ok=pcall(function()
            if not cfg.autoHama then st.pestNow=false; return end
            local t=scanPest(); st.pestNow = t~=nil
            if t and not st.busy and not st.pestBusy then task.spawn(handlePest,t) end
        end)
        task.wait(1)
    end
    st.pestNow=false
end)
local function setupHama()
    if st.hama_watched then return end; st.hama_watched=true
    local function attach(tile)
        if not tile:IsA("BasePart") then return end
        tile:GetAttributeChangedSignal("Pest"):Connect(function()
            if cfg.autoHama and ownPest(tile) then task.spawn(handlePest,tile) end
        end)
    end
    local function watchLadang()
        local l=getLadang(); if not l then return end
        for _,t in ipairs(l:GetChildren()) do attach(t) end
        l.ChildAdded:Connect(function(c) task.defer(attach,c) end)
    end
    watchLadang()
end

-- ── Help Others ─────────────────────────────────────────
local function doHelpOthers()
    if st.busy or st.fishLock or not FarmService then return end
    if os.clock()-st.lastHelp < 5 then return end
    saveCheckpoint()
    st.busy=true
    local helped=0
    for _,tile in ipairs(getTiles()) do
        if helped>=3 then break end
        local ow=tile:GetAttribute("Owner")
        if ow and ow~=lp.UserId then
            if tile:GetAttribute("Seed") and not tile:GetAttribute("Wet") then
                if getCanLv()<=0 then
                    unequipAll(); refillPenyiram(); task.wait(0.5); refreshData(); task.wait(0.2)
                end
                useFarmTool("siram",tile.Position,nil); helped=helped+1
            elseif tile:GetAttribute("Pest") then
                useFarmTool("pestisida",tile.Position,nil); helped=helped+1
            end
        end
    end
    if helped>0 then unequipAll(); restoreCheckpoint(); st.lastHelp=os.clock() end
    st.busy=false
end

-- ── Auto Ternak ─────────────────────────────────────────
-- ── Auto Beli Pakan ──────────────────────────────────────
local lastBuyPakan = 0
local function doBuyPakan()
    if not TernakService then return end
    if os.clock()-lastBuyPakan < 10 then return end
    local kind = lp:GetAttribute("TernakKind"); if not kind then return end
    local pakan = tonumber(lp:GetAttribute("TernakPakan")) or 0
    if pakan > 10 then return end  -- still has enough
    local qty = cfg.buyPakanQty or 50
    saveCheckpoint()
    -- TP to pakan area
    local h = getHRP()
    if h then
        h.CFrame = CFrame.new(PAKAN_POS + Vector3.new(0, 3, -3))
        h.AssemblyLinearVelocity = Vector3.zero
        task.wait(0.4)
    end
    TernakService:BuyPakan(qty):andThen(function(ok, msg)
        if ok then
            restoreCheckpoint()
            notify("Beli pakan "..qty.."x berhasil!")
        else
            restoreCheckpoint()
            notify("Gagal beli pakan: "..(msg or "?"))
        end
    end)
    lastBuyPakan = os.clock()
end

local function animalPos()
    local kind=lp:GetAttribute("TernakKind"); local folder=workspace:FindFirstChild("TernakLocal")
    if not kind or not folder then return nil end
    local cx,cz=tonumber(lp:GetAttribute("TernakCx")) or 55, tonumber(lp:GetAttribute("TernakCz")) or -15
    local best,bd
    for _,m in ipairs(folder:GetChildren()) do
        if m.Name=="Ternak_"..kind then
            local p=m:GetPivot().Position; local d=math.sqrt((p.X-cx)^2+(p.Z-cz)^2)
            if not bd or d<bd then best,bd=p,d end
        end
    end
    return best
end
local function doAutoTernak()
    if not TernakService then return end
    -- Auto beli pakan jika hampir habis
    doBuyPakan()
    if os.clock()-st.petCooldown < 60 then return end
    local ternakState = lp:GetAttribute("TernakState") or "diam"
    local food   = tonumber(lp:GetAttribute("TernakFood")) or 100
    local mood   = tonumber(lp:GetAttribute("TernakMood")) or 100
    local lazy   = lp:GetAttribute("TernakLazy")==true
    local pakan  = tonumber(lp:GetAttribute("TernakPakan")) or 0
    local starve = lp:GetAttribute("TernakStarve")
    local kind   = lp:GetAttribute("TernakKind"); if not kind then return end
    local petPos = animalPos() or Vector3.new(
        tonumber(lp:GetAttribute("TernakCx")) or 55, FC.FIELD.y,
        tonumber(lp:GetAttribute("TernakCz")) or -15)

    -- MARAH (angry from over-petting): stop all interaction until state changes
    if ternakState == "marah" then
        st.petCooldown = os.clock() + 120  -- back off 2 minutes
        notify(kind:gsub("^%l", string.upper).." marah! Tunggu tenang dulu...")
        return
    end

    -- TIDUR: skip — jangan ganggu tidur
    if ternakState == "tidur" then return end

    -- STARVING / running away — urgent
    if starve ~= nil then
        if pakan > 0 then
            tpTo(petPos); task.wait(0.2); TernakService:Feed()
            notify("Ternak lapar kabur! Dikasih makan")
        end
        st.petCooldown = os.clock() + 30; return
    end

    -- Needs food
    if food <= 70 and pakan > 0 then
        tpTo(petPos); task.wait(0.2); TernakService:Feed()
        notify("Kasih makan ternak"); st.petCooldown = os.clock() + 30; return
    end

    -- MALAS: tap once to wake
    if lazy then
        tpTo(petPos); task.wait(0.2); TernakService:Pet(lp.UserId)
        notify("Bangunin ternak malas"); st.petCooldown = os.clock() + 15; return
    end

    -- Normal: approach ternak, tap while state is positive, stop if marah
    if mood < 55 then
        saveCheckpoint()
        -- Approach: blink to pet position (within 8 studs)
        local h = getHRP()
        if h then
            local dist = (h.Position - petPos).Magnitude
            if dist > 8 then
                h.CFrame = CFrame.new(petPos + Vector3.new(3, 2.5, 0))
                h.AssemblyLinearVelocity = Vector3.zero
                task.wait(0.3)
            end
        end
        -- Dynamic tap: continue while state is senang/cium/diam, stop on marah
        local taps, MAX_TAPS = 0, 6
        while taps < MAX_TAPS and (tonumber(lp:GetAttribute("TernakMood")) or 100) < 75 do
            local ap=animalPos(); local hh=getHRP()
            if ap and hh then hh.CFrame=CFrame.new(ap+Vector3.new(4,2,0)); hh.AssemblyLinearVelocity=Vector3.zero end
            local curState = lp:GetAttribute("TernakState") or "diam"
            if curState == "marah" then
                notify(kind:gsub("^%l",string.upper).." marah setelah "..taps.."x elus! Stop.")
                st.petCooldown = os.clock() + 120; return
            end
            if curState == "tidur" then break end
            TernakService:Pet(lp.UserId); taps = taps + 1; task.wait(1.2)
            local newState = lp:GetAttribute("TernakState") or "diam"
            if newState == "marah" then
                notify(kind:gsub("^%l",string.upper).." marah! Stop elus.")
                st.petCooldown = os.clock() + 120; return
            end
            if not (newState=="senang" or newState=="cium" or newState=="diam" or newState=="jalan") then break end
        end
        if taps > 0 then notify("Elus "..kind.." "..taps.."x") end
        restoreCheckpoint()
        st.petCooldown = os.clock()
    end
end

local function enableFly()
    if st.flying then return end
    local char=getChar(); if not char then return end
    local hrp=char:FindFirstChild("HumanoidRootPart"); local hum=char:FindFirstChild("Humanoid")
    if not hrp or not hum then return end
    st.flying=true; hum.PlatformStand=true
    local bg=Instance.new("BodyGyro"); bg.MaxTorque=Vector3.one*1e5; bg.D=400; bg.P=10000; bg.Parent=hrp
    local vel=Instance.new("BodyVelocity"); vel.MaxForce=Vector3.one*1e5; vel.Velocity=Vector3.zero; vel.Parent=hrp
    st.flyConn=RunService.RenderStepped:Connect(function()
        if not cfg.fly then
            pcall(function() vel:Destroy(); bg:Destroy() end)
            if hum and hum.Parent then hum.PlatformStand=false end
            st.flying=false; if st.flyConn then st.flyConn:Disconnect(); st.flyConn=nil end; return
        end
        local cam=workspace.CurrentCamera; if not cam then return end
        local d=Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then d+=cam.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then d-=cam.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then d-=cam.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then d+=cam.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then d+=Vector3.yAxis end
        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then d-=Vector3.yAxis end
        vel.Velocity=(d.Magnitude>0.01 and d.Unit or Vector3.zero)*cfg.flySpeed; bg.CFrame=cam.CFrame
    end)
end
local function setupAntiIdle()
    if st.idleTask then task.cancel(st.idleTask) end
    st.idleTask=task.spawn(function()
        while cfg.antiIdle and not _G.AutoKebunStop do
            task.wait(55)
            if cfg.antiIdle then
                pcall(function()
                    local VIM=game:GetService("VirtualInputManager")
                    VIM:SendKeyEvent(true,Enum.KeyCode.W,false,game)
                    task.wait(0.05)
                    VIM:SendKeyEvent(false,Enum.KeyCode.W,false,game)
                end)
            end
        end
    end)
end
local function setupAntiFling()
    if st.flingConn then st.flingConn:Disconnect() end
    st.flingConn=RunService.Heartbeat:Connect(function()
        if not cfg.antiFling then st.flingConn:Disconnect(); st.flingConn=nil; return end
        local hrp=getHRP()
        if hrp and hrp.AssemblyLinearVelocity.Magnitude>80 then hrp.AssemblyLinearVelocity=Vector3.zero end
    end)
end
local function enableAnchor()
    local hrp=getHRP(); if not hrp then return end
    st.anchorCF=hrp.CFrame
    if st.anchorConn then st.anchorConn:Disconnect() end
    st.anchorConn=RunService.Heartbeat:Connect(function()
        if not cfg.anchor then st.anchorConn:Disconnect(); st.anchorConn=nil; st.anchorCF=nil; return end
        local h=getHRP()
        if h and st.anchorCF then h.CFrame=st.anchorCF; h.AssemblyLinearVelocity=Vector3.zero; h.AssemblyAngularVelocity=Vector3.zero end
    end)
end
local function setupAntiItem()
    local char=getChar(); if not char then return end
    if st.itemConn then st.itemConn:Disconnect() end
    st.itemConn=char.ChildAdded:Connect(function(obj)
        if not cfg.antiItem then st.itemConn:Disconnect(); st.itemConn=nil; return end
        if obj:IsA("Tool") and not obj:GetAttribute("FarmTool") and not obj:GetAttribute("GardenFishingRod") and not obj:GetAttribute("WinterIceSaw") then
            task.defer(function() if obj.Parent==char then obj.Parent=lp.Backpack end end)
        end
    end)
end

-- Events
if FarmService then
    if FarmService.Changed   then FarmService.Changed:Connect(function() refreshData() end) end
    if FarmService.Harvested then FarmService.Harvested:Connect(function() refreshData() end) end
end
if EconomyService then
    pcall(function()
        EconomyService.CoinsChanged:Connect(function(v) st.coins=tonumber(v) or st.coins end)
        EconomyService:GetCoins():andThen(function(v) st.coins=tonumber(v) or 0 end)
    end)
end

refreshData(); task.spawn(setupHama)
cfg.antiIdle = true; task.spawn(setupAntiIdle)  -- anti-idle ON at startup

-- Throttle trackers
local lastHarvest,lastBuy,lastSell,lastTile,lastPlant,lastHelp = 0,0,0,0,0,0
local INTERVAL = {harvest=2, buy=5, sell=6, tile=1.5, plant=1.5, help=5}

task.spawn(function()
    while not _G.AutoKebunStop do
        local ok,err=pcall(function()
            if st.busy then return end
            if cfg.autoHama and (st.pestNow or st.pestBusy) then return end
            if st.fishLock then
                if cfg.masterAuto or cfg.autoHarvest or cfg.autoSell or cfg.autoBuy or cfg.autoTile or cfg.autoPlant or cfg.autoWater or cfg.helpOthers or cfg.autoTernak or cfg.autoHama then st.farmWantAt = os.clock() end
                return
            end
            st.farmWantAt = nil
            local now=os.clock()
            local masterOn=cfg.masterAuto
            if (masterOn or cfg.autoHarvest) and now-lastHarvest>INTERVAL.harvest then doAutoHarvest(); lastHarvest=os.clock() end
            if (masterOn or cfg.autoSell)    and now-lastSell  >INTERVAL.sell    then doAutoSell();    lastSell=os.clock() end
            if cfg.autoBuy and now-lastBuy>INTERVAL.buy then doAutoBuy(); lastBuy=os.clock() end
            if (masterOn or cfg.autoTile)    and now-lastTile  >INTERVAL.tile    then task.spawn(doAutoTile)  end
            if (masterOn or cfg.autoPlant)   and now-lastPlant >INTERVAL.plant   then task.spawn(doAutoPlant) end
            if (masterOn or cfg.autoWater)   then task.spawn(doAutoWater) end
            if cfg.helpOthers and now-lastHelp>INTERVAL.help then task.spawn(doHelpOthers) end
            if cfg.autoTernak then doAutoTernak() end
        end)
        if not ok then warn("[AutoKebun] "..tostring(err)) end
        task.wait(1.5)
    end
    _G.AutoKebunRunning=false
end)

-- ── Crop Status Cron ─────────────────────────────────────
-- Runs every 8 seconds independently of main loop.
-- Catches: hama missed by attribute watcher, dry plants,
-- ready harvests, dead plants. Acts immediately.
task.spawn(function()
    while not _G.AutoKebunStop do
        task.wait(8)
        if _G.AutoKebunStop then break end
        local ok, err = pcall(function()
            if st.busy or st.fishLock then return end  -- main loop / mancing sedang jalan
            local kebun  = workspace:FindFirstChild("KebunWarga")
            local ladang = kebun and kebun:FindFirstChild("Ladang")
            if not ladang then return end

            local hasPest    = false
            local hasDry     = false
            local hasHarvest = false
            local hasDead    = false

            for _, tile in ipairs(ladang:GetChildren()) do
                local isMine = tile:GetAttribute("Owner") == lp.UserId
                local pest   = tile:GetAttribute("Pest")
                local seed   = tile:GetAttribute("Seed")
                local wet    = tile:GetAttribute("Wet")
                local dead   = tile:GetAttribute("Dead")
                local grown  = tile:GetAttribute("Grown") or 0
                local need   = tile:GetAttribute("Need") or 1

                -- Pest on any tile (mine or others if helpOthers enabled)
                if pest and (isMine or cfg.helpOthers) then
                    hasPest = true
                end
                if isMine then
                    if seed and not wet and not dead and grown < need then hasDry = true end
                    if seed and need <= grown and not dead            then hasHarvest = true end
                    if seed and dead                                   then hasDead = true end
                end
            end

            -- Dispatch actions based on what's found
            -- Priority: pest > harvest > dry > dead
            if hasPest and cfg.autoHama then
                for _, tile in ipairs(ladang:GetChildren()) do
                    if ownPest(tile) then
                        do
                            task.spawn(handlePest, tile)
                            task.wait(0.2)  -- stagger multiple pests
                        end
                    end
                end
            end
            if hasHarvest and (cfg.masterAuto or cfg.autoHarvest) then
                task.spawn(doAutoHarvest)
            end
            if hasDry and (cfg.masterAuto or cfg.autoWater) then
                task.spawn(doAutoWater)
            end
            if hasDead and (cfg.masterAuto or cfg.autoTile) then
                -- Cangkul dead tiles to clear them
                if not st.busy and FarmService then
                    st.busy = true
                    saveCheckpoint()
                    if equipSingle("cangkul") then
                        for _, tile in ipairs(ladang:GetChildren()) do
                            if tile:GetAttribute("Owner")==lp.UserId
                                and tile:GetAttribute("Seed")
                                and tile:GetAttribute("Dead") then
                                tpTo(tile.Position + Vector3.new(3, 2.5, 0), tile.Position)
                                FarmService:Use("cangkul", tile.Position, nil)
                                task.wait(FC.Clips and FC.Clips.cangkul or 1.1)
                            end
                        end
                        unequipAll()
                    end
                    restoreCheckpoint()
                    st.busy = false
                end
            end
        end)
        if not ok then warn("[AutoKebun Cron] "..tostring(err)) end
    end
end)


-- ── Unload ──────────────────────────────────────────────
local function unload()
    _G.AutoKebunStop    = true
    _G.AutoKebunRunning = false
    -- Stop all utility loops
    cfg.fly       = false
    cfg.antiIdle  = false
    cfg.anchor    = false
    cfg.antiFling = false
    cfg.antiItem  = false
    if _G.AK and _G.AK.hooks then for _, fn in ipairs(_G.AK.hooks) do pcall(fn) end end
    if _G.AK and _G.AK.destroyGui then pcall(_G.AK.destroyGui) end
    -- Unequip all farm tools
    pcall(unequipAll)
    -- Destroy GUI
    local lp2 = game:GetService("Players").LocalPlayer
    for _, g in ipairs(lp2.PlayerGui:GetChildren()) do
        if g.Name == "AK_GUI" or g:GetAttribute("AutoKebunGui") then
            g:Destroy()
        end
    end
    -- Also destroy Rayfield if present
    for _, g in ipairs(lp2.PlayerGui:GetChildren()) do
        if g.Name:find("Rayfield") or g.Name:find("AutoKebun") then g:Destroy() end
    end
    _G.AK = nil
    notify("AutoKebun unloaded.")
    print("[AutoKebun] Unloaded.")
end


_G.AK = {
    cfg=cfg, st=st, FC=FC,
    SEEDS_BY_SELL=SEEDS_BY_SELL,
    refillPenyiram=refillPenyiram,
    refreshData=refreshData,
    getTiles=getTiles, myTiles=myTiles,
    getCanLv=getCanLv, getSeed=getSeed,
    enableFly=enableFly, setupAntiIdle=setupAntiIdle,
    setupAntiFling=setupAntiFling, enableAnchor=enableAnchor,
    setupAntiItem=setupAntiItem,
    doAutoWater=doAutoWater, doAutoHarvest=doAutoHarvest, doBuyPakan=doBuyPakan,
    unload=unload, hooks={},
    doAutoSell=doAutoSell,
}
print("[AutoKebun] Core v3.1 loaded. Tiles:"..#ALL_TILES.." Can:"..getCanLv())

end
__M["gui"] = function(...)
local AK = _G.AK
if not AK then warn("[AutoKebun GUI] Core not loaded"); return end
local cfg = AK.cfg; local st = AK.st; local FC = AK.FC
local lp  = game:GetService("Players").LocalPlayer
local RS  = game:GetService("ReplicatedStorage")

local Rayfield
local ok, err = pcall(function()
    Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()
end)
if not ok or not Rayfield then
    warn("[AutoKebun GUI] Rayfield: "..tostring(err)); return
end

local STATE_EMOJI = {
    diam="😴", jalan="🚶", makan="🍽️",
    tidur="💤", malas="🥱", marah="😠",
    senang="😊", cium="🤗",
}

-- ── Notifikasi Rayfield: default MATI ────────────────────
cfg.notify = false
do
    local rawNotify = Rayfield.Notify
    Rayfield.Notify = function(self, d)
        if cfg.notify or (type(d) == "table" and d.Force) then
            return rawNotify(self, d)
        end
    end
end
-- ── Extra cfg for auto-buy trigger ───────────────────────
cfg.buyMinQty = cfg.buyMinQty or 0   -- trigger beli jika seed < nilai ini (0 = disabled)

-- ── Window ───────────────────────────────────────────────
local Win = Rayfield:CreateWindow({
    Name="Garden Voice Toolkit Auto", LoadingTitle="Garden Voice Toolkit Auto",
    LoadingSubtitle="Farming + Mancing", Theme="Green",
    DisableRayfieldPrompts=false, DisableBuildWarnings=true,
    ConfigurationSaving={Enabled=true, FileName="AutoKebun31"},
})

-- ── Toggle registry for 2-way sync ───────────────────────
local toggles = {}
local MASTER_MODULES = {"autoHarvest","autoSell","autoTile","autoPlant","autoWater","autoHama","autoTernak"}
-- Note: helpOthers, autoBuy, autoTernak are NOT master modules (always manual)

local function allMasterModulesOn()
    for _, k in ipairs(MASTER_MODULES) do
        if not cfg[k] then return false end
    end
    return true
end
local syncing, ready = false, false
local function syncToggle(key, val)
    local t = toggles[key]; if not t then return end
    local prev = syncing; syncing = true
    pcall(function() t:Set(val) end)
    syncing = prev
end
local function onSubToggleChanged(key, value)
    cfg[key] = value
    if syncing or not ready then return end
    if not value and cfg.masterAuto then
        cfg.masterAuto = false; syncToggle("masterAuto", false)
    elseif value and allMasterModulesOn() then
        cfg.masterAuto = true; syncToggle("masterAuto", true)
    end
end
local function onMasterChanged(value)
    cfg.masterAuto = value
    if syncing or not ready then return end
    if value then
        local prev = syncing; syncing = true
        for _, k in ipairs(MASTER_MODULES) do
            cfg[k] = true; syncToggle(k, true)
        end
        syncing = prev
        cfg.antiIdle = true
        if AK.setupAntiIdle then pcall(AK.setupAntiIdle) end
        syncToggle("antiIdle", true)
        Rayfield:Notify({Title="AUTO FARM ON",
            Content="Tile·Tanam·Siram·Panen·Jual·Hama·Ternak·Anti-Idle aktif.", Duration=4})
    else
        local prev = syncing; syncing = true
        for _, k in ipairs(MASTER_MODULES) do cfg[k] = false; syncToggle(k, false) end
        syncing = prev
        Rayfield:Notify({Title="AUTO FARM OFF",Content="Farming dimatikan.",Duration=3})
    end
end

local function mkToggle(tab, name, cfgKey, isMaster, extraFn)
    local t = tab:CreateToggle({
        Name=name, CurrentValue=cfg[cfgKey] or false, Flag=cfgKey,
        Callback=function(v)
            if isMaster then onSubToggleChanged(cfgKey, v)
            else cfg[cfgKey]=v end
            if extraFn then extraFn(v) end
        end,
    })
    toggles[cfgKey] = t; return t
end

-- ══════════════════════════════════════════════════════════════
-- Tab: Master
-- ══════════════════════════════════════════════════════════════
local TabMaster = Win:CreateTab("Master", 0)
TabMaster:CreateSection("MASTER UTAMA")
TabMaster:CreateParagraph({Title="Farming + Mancing",
    Content="ON: AUTO FARM SEMUA dan Auto Mancing Turbo menyala bersamaan. Keduanya bergantian tanpa bentrok (tool, posisi, lemparan): farming mendapat giliran di sela siklus mancing.\nOFF: keduanya mati."})
local mainSyncUntil = 0
local mainT
mainT = TabMaster:CreateToggle({Name="AUTO SEMUA (Farming + Mancing)", CurrentValue=false, Callback=function(v)
    if os.clock() < mainSyncUntil or not ready then return end
    if toggles["masterAuto"] then pcall(function() toggles["masterAuto"]:Set(v) end) end
    if toggles["fishAuto"] then pcall(function() toggles["fishAuto"]:Set(v) end) end
end})
AK.mainToggle = mainT
TabMaster:CreateSection("Auto Farm Control")
TabMaster:CreateParagraph({
    Title="Master Toggle",
    Content="ON: Tile·Tanam·Siram·Panen·Jual·Hama·Ternak·Anti-Idle.\nSub-toggle OFF → Master OFF. Semua ON → Master ON.\nBantu Teman & Auto Beli = manual saja.",
})
local masterT = TabMaster:CreateToggle({
    Name="AUTO FARM SEMUA", CurrentValue=false,
    Callback=function(v)
        local ok, e = pcall(onMasterChanged, v)
        if not ok then warn("[AutoKebun] master: " .. tostring(e)) end
    end,
})
toggles["masterAuto"] = masterT

local StatusPara = TabMaster:CreateParagraph({Title="Status Farm",Content="Memuat..."})

TabMaster:CreateSection("Quick Actions")
TabMaster:CreateButton({Name="Isi Penyiram Sekarang",Callback=function()
    task.spawn(AK.refillPenyiram) end})
TabMaster:CreateButton({Name="Panen Semua Sekarang",Callback=function()
    require(RS.Packages.Knit).GetService("FarmService"):HarvestAll()
    AK.refreshData()
    Rayfield:Notify({Title="Panen!",Content="Harvest all done.",Duration=2})
end})
TabMaster:CreateButton({Name="Jual Semua Sekarang",Callback=function()
    require(RS.Packages.Knit).GetService("FarmService"):Sell("all"):andThen(function(e)
        if e and e>0 then AK.refreshData()
            Rayfield:Notify({Title="Terjual!",Content="+"..tostring(e).." koin",Duration=3}) end
    end)
end})
local unloadArmed = false
TabMaster:CreateButton({Name="⛔ UNLOAD Script",Callback=function()
    if not unloadArmed then
        unloadArmed = true
        Rayfield:Notify({Title="Konfirmasi Unload",
            Content="Tekan UNLOAD sekali lagi dalam 5 detik untuk menghentikan dan menutup script.",
            Duration=5, Force=true})
        task.delay(5, function() unloadArmed = false end)
        return
    end
    unloadArmed = false
    Rayfield:Notify({Title="Unload", Content="Script dihentikan.", Duration=2, Force=true})
    task.wait(0.4)
    if AK.unload then AK.unload() end
end})
TabMaster:CreateButton({Name="Refresh Data",Callback=function()
    AK.refreshData(); Rayfield:Notify({Title="Refreshed",Content="Data diperbarui.",Duration=2}) end})

-- ══════════════════════════════════════════════════════════════
-- Tab: Farming
-- ══════════════════════════════════════════════════════════════
local TabFarm = Win:CreateTab("Farming", 0)
TabFarm:CreateSection("Sub-Module (sync dua arah dengan Master)")
mkToggle(TabFarm,"Auto Tile (Cangkul)",     "autoTile",    true)
mkToggle(TabFarm,"Auto Tanam Bibit",         "autoPlant",   true)
mkToggle(TabFarm,"Auto Siram (1-per-1)",     "autoWater",   true)
mkToggle(TabFarm,"Auto Panen",               "autoHarvest", true)
mkToggle(TabFarm,"Auto Jual Panen",          "autoSell",    true)
mkToggle(TabFarm,"Auto Basmi Hama",          "autoHama",    true)
mkToggle(TabFarm,"Bantu Teman (Siram+Hama)", "helpOthers",  false)

TabFarm:CreateSection("Pola Tile")
TabFarm:CreateDropdown({Name="Pola Cangkul",
    Options={"grid6x6","grid4x4","grid3x3","heart","cross","line"},
    CurrentOption={cfg.tilePattern}, MultipleOptions=false, Flag="TilePattern",
    Callback=function(opt) cfg.tilePattern=type(opt)=="table" and opt[1] or opt end})
TabFarm:CreateParagraph({Title="Info Pola",
    Content="6x6=36  4x4=16  3x3=9  heart=28  cross=24  line=33 horizontal"})
TabFarm:CreateSection("Hama")
TabFarm:CreateSlider({Name="Basmi hama saat sisa waktu panen (detik)", Range={10,300}, Increment=5, Suffix="s",
    CurrentValue=cfg.hamaLead or 60, Flag="HamaLead", Callback=function(v) cfg.hamaLead=v end})
local PestPara = TabFarm:CreateParagraph({Title="Status Hama", Content="Memuat..."})

-- ══════════════════════════════════════════════════════════════
-- Tab: Bibit & Jual
-- ══════════════════════════════════════════════════════════════
local TabSeed = Win:CreateTab("Bibit & Jual", 0)

TabSeed:CreateSection("Auto Beli Bibit (Manual — tidak ikut Master)")
TabSeed:CreateParagraph({Title="Trigger Beli",
    Content="Beli otomatis jika stok bibit yang dipilih < Min Stok.\nSet Min Stok = 0 untuk matikan trigger (beli terus).\nAktifkan toggle 'Auto Beli' untuk mulai."})
mkToggle(TabSeed,"Auto Beli Bibit","autoBuy",false)

TabSeed:CreateSection("Pilih Bibit Target")
local seedOpts, seedMap = {}, {}
local SeedDrop
local seedBusy = false
local function buildSeedOpts()
    seedOpts={}; seedMap={}
    for _, s in ipairs(AK.SEEDS_BY_SELL) do
        local chosen = s.id==cfg.selectedSeed
        local label  = s.name.."  —  jual "..tostring(s.sell)..(chosen and "   ✓" or "")
        table.insert(seedOpts, label)
        seedMap[label] = s.id
        seedMap[s.name.."  —  jual "..tostring(s.sell)] = s.id
    end
end
buildSeedOpts()
SeedDrop = TabSeed:CreateDropdown({
    Name="Bibit (sorted paling mahal)", Options=seedOpts,
    CurrentOption={seedOpts[1]}, MultipleOptions=false, Flag="SelectedSeed",
    Callback=function(opt)
        if seedBusy then return end
        local display=type(opt)=="table" and opt[1] or opt
        if type(display) ~= "string" then return end
        local clean=display:gsub("%s*✓$","")
        for _,s in ipairs(AK.SEEDS_BY_SELL) do
            if clean:find(s.name,1,true) then cfg.selectedSeed=s.id; break end
        end
        seedBusy = true
        pcall(function()
            buildSeedOpts(); SeedDrop:Refresh(seedOpts)
            for _,label in ipairs(seedOpts) do
                if label:find("✓") then SeedDrop:Set({label}); break end
            end
        end)
        seedBusy = false
    end,
})

TabSeed:CreateSection("Pengaturan Beli")

-- Min stok trigger (0 = disabled, beli terus)
local MinStokSlider = TabSeed:CreateSlider({
    Name="Min Stok Trigger (0=disabled)", Range={0,500}, Increment=1,
    Suffix=" bibit", CurrentValue=cfg.buyMinQty or 0, Flag="BuyMinQty",
    Callback=function(v) cfg.buyMinQty=v end})

-- Qty per beli
local QtySlider = TabSeed:CreateSlider({
    Name="Qty per Beli", Range={1,100}, Increment=1, Suffix="x",
    CurrentValue=cfg.buyQty or 10, Flag="BuyQty",
    Callback=function(v) cfg.buyQty=v end})

-- Shortcut buttons: x10 x50 x100
TabSeed:CreateParagraph({Title="Shortcut Qty",Content="Klik tombol di bawah untuk set qty beli dengan cepat."})
TabSeed:CreateButton({Name="Set Qty: x10",Callback=function()
    cfg.buyQty=10; QtySlider:Set(10)
    Rayfield:Notify({Title="Qty Beli",Content="Diset ke x10.",Duration=2}) end})
TabSeed:CreateButton({Name="Set Qty: x50",Callback=function()
    cfg.buyQty=50; QtySlider:Set(50)
    Rayfield:Notify({Title="Qty Beli",Content="Diset ke x50.",Duration=2}) end})
TabSeed:CreateButton({Name="Set Qty: x100",Callback=function()
    cfg.buyQty=100; QtySlider:Set(100)
    Rayfield:Notify({Title="Qty Beli",Content="Diset ke x100.",Duration=2}) end})

TabSeed:CreateSection("Pengaturan Jual")
TabSeed:CreateSlider({Name="Min Qty Jual",Range={1,100},Increment=1,Suffix=" buah",
    CurrentValue=cfg.sellMinQty,Flag="SellMinQty",Callback=function(v) cfg.sellMinQty=v end})
TabSeed:CreateSlider({Name="Budget Min (koin)",Range={0,200000},Increment=1000,Suffix=" koin",
    CurrentValue=cfg.buyBudget,Flag="BuyBudget",Callback=function(v) cfg.buyBudget=v end})

-- ══════════════════════════════════════════════════════════════
-- Tab: Ternak
-- ══════════════════════════════════════════════════════════════
local TabTernak = Win:CreateTab("Ternak", 0)
TabTernak:CreateSection("Status Langsung")
local TernakPara = TabTernak:CreateParagraph({Title="Status Ternak",Content="Memuat..."})

TabTernak:CreateSection("Auto Ternak (Manual — tidak ikut Master)")
mkToggle(TabTernak,"Auto Ternak (state-aware)","autoTernak",false)
TabTernak:CreateSlider({
    Name="Qty Beli Pakan (beli jika pakan<=10)", Range={10,200}, Increment=10,
    Suffix="x", CurrentValue=cfg.buyPakanQty or 50, Flag="BuyPakanQty",
    Callback=function(v) cfg.buyPakanQty=v end})
TabTernak:CreateButton({Name="Beli Pakan Sekarang (50x)",Callback=function()
    if AK.doBuyPakan then
        -- Override threshold temporarily
        local tmp = tonumber(lp:GetAttribute("TernakPakan")) or 0
        task.spawn(function()
            local TS = require(RS.Packages.Knit).GetService("TernakService")
            local h  = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
            if h then
                local pp = Vector3.new(254.59, 6.35, 82.92)
                h.CFrame = CFrame.new(pp+Vector3.new(0,3,-3))
                h.AssemblyLinearVelocity = Vector3.zero
                task.wait(0.4)
            end
            TS:BuyPakan(cfg.buyPakanQty or 50):andThen(function(ok, msg)
                if ok then
                    Rayfield:Notify({Title="Pakan Dibeli!",Content=tostring(msg),Duration=3})
                else
                    Rayfield:Notify({Title="Gagal",Content=tostring(msg),Duration=3})
                end
            end)
        end)
    end
end})
TabTernak:CreateParagraph({
    Title="Logika State Machine",
    Content="MARAH: stop + cooldown 2 menit.\nTIDUR: skip.\nMALAS: tap 1x untuk bangun.\n"..
            "LAPAR (food<=70): kasih makan jika ada pakan.\n"..
            "NORMAL: elus selama state = senang/diam, stop jika marah."})

-- Manual pet button with dynamic tap logic
TabTernak:CreateButton({
    Name="Elus Sekarang (dynamic)",
    Callback=function()
        local ts = lp:GetAttribute("TernakState") or "diam"
        if ts=="marah" then
            Rayfield:Notify({Title="Marah!",Content="Ternak lagi marah. Tunggu tenang dulu.",Duration=4}); return
        end
        if ts=="tidur" then
            Rayfield:Notify({Title="Tidur!",Content="Ternak lagi tidur. Jangan diganggu.",Duration=3}); return
        end
        task.spawn(function()
            local TS  = require(RS.Packages.Knit).GetService("TernakService")
            -- Approach ternak first
            local px  = tonumber(lp:GetAttribute("TernakCx")) or 55
            local pz  = tonumber(lp:GetAttribute("TernakCz")) or -15
            local petPos = Vector3.new(px, 5, pz)
            local h = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
            if not h then return end
            -- Blink close to ternak (within 8 studs)
            local dist = (h.Position - petPos).Magnitude
            if dist > 8 then
                h.CFrame = CFrame.new(petPos + Vector3.new(3, 2.5, 0))
                h.AssemblyLinearVelocity = Vector3.zero
                task.wait(0.3)
            end
            -- Dynamic tap: continue while state is not marah
            -- Stop as soon as state becomes marah
            local taps = 0
            local MAX_TAPS = 8  -- safety cap
            while taps < MAX_TAPS do
                local curState = lp:GetAttribute("TernakState") or "diam"
                if curState == "marah" then
                    Rayfield:Notify({Title="Marah!",Content="Berhenti elus — ternak kesal setelah "..taps.."x tap.",Duration=4})
                    return
                end
                if curState == "tidur" then break end
                TS:Pet(lp.UserId)
                taps = taps + 1
                task.wait(0.5)
                -- After tap, check new state
                local newState = lp:GetAttribute("TernakState") or "diam"
                if newState == "marah" then
                    Rayfield:Notify({Title="Marah!",Content="Stop di tap "..taps.."x — ternak kesal.",Duration=4})
                    return
                end
                -- Continue only if still senang/cium/diam (positive states)
                if not (newState=="senang" or newState=="cium" or newState=="diam") then break end
            end
            Rayfield:Notify({Title="Dielus!",Content="Selesai "..taps.."x tap.",Duration=2})
        end)
    end,
})

-- ══════════════════════════════════════════════════════════════
-- Tab: Utilitas
-- ══════════════════════════════════════════════════════════════
local TabUtil = Win:CreateTab("Utilitas", 0)
TabUtil:CreateSection("Notifikasi")
TabUtil:CreateToggle({Name="Notifikasi Rayfield", CurrentValue=false, Callback=function(v)
    cfg.notify = v
end})
TabUtil:CreateSection("Fly Mode")
mkToggle(TabUtil,"Fly","fly",false,function(v) if v then task.spawn(AK.enableFly) end end)
TabUtil:CreateSlider({Name="Fly Speed",Range={10,300},Increment=5,Suffix=" studs/s",
    CurrentValue=cfg.flySpeed,Flag="FlySpeed",Callback=function(v) cfg.flySpeed=v end})

TabUtil:CreateSection("Proteksi")
-- Anti-idle starts ON
mkToggle(TabUtil,"Anti-Idle (nyala otomatis)","antiIdle",false,function(v)
    cfg.antiIdle=v; if v then AK.setupAntiIdle() end end)
mkToggle(TabUtil,"Anchor (freeze posisi, cocok mancing)","anchor",false,function(v)
    cfg.anchor=v; if v then AK.enableAnchor() end end)
mkToggle(TabUtil,"Anti-Fling (counter Cambuk Lecut)","antiFling",false,function(v)
    cfg.antiFling=v; if v then AK.setupAntiFling() end end)
mkToggle(TabUtil,"Anti-Item (block tool random)","antiItem",false,function(v)
    cfg.antiItem=v; if v then AK.setupAntiItem() end end)

TabUtil:CreateSection("Quick Actions")
TabUtil:CreateButton({Name="Isi Penyiram Instant",Callback=function() task.spawn(AK.refillPenyiram) end})
TabUtil:CreateButton({Name="Refresh Data Farm",Callback=function()
    AK.refreshData(); Rayfield:Notify({Title="Refreshed",Content="Data diperbarui.",Duration=2}) end})

-- ══════════════════════════════════════════════════════════════
-- Status loop
-- ══════════════════════════════════════════════════════════════
task.spawn(function()
    -- Reflect anti-idle already ON in toggle
    task.wait(0.5)
    syncToggle("antiIdle", cfg.antiIdle)
    while not _G.AutoKebunStop do
        task.wait(2)
        local fd = st.farmData
        if fd then
            local ready,water = 0,0
            for _,tile in ipairs(AK.myTiles()) do
                if tile:GetAttribute("Seed") then
                    local g=tile:GetAttribute("Grown") or 0; local n=tile:GetAttribute("Need") or 1
                    if n<=g and not tile:GetAttribute("Dead") then ready=ready+1 end
                    if not tile:GetAttribute("Wet") and not tile:GetAttribute("Dead") and g<n then water=water+1 end
                end
            end
            local seedData=FC.ById[cfg.selectedSeed]
            local seedStock = AK.getSeed(cfg.selectedSeed)
            local buyTrigger = (cfg.buyMinQty or 0) > 0
            StatusPara:Set({Title="Status Farm",Content=string.format(
                "Master: %s  |  Busy: %s\n"..
                "Petak: %d/%d  |  Panen: %d\n"..
                "Siram: %d  |  Air: %d/30\n"..
                "Koin: %s  |  %s: %dx%s",
                cfg.masterAuto and "ON" or "OFF", tostring(st.busy),
                fd.tiles or 0, fd.max or 0, ready,
                water, AK.getCanLv(),
                tostring(math.floor(st.coins)),
                seedData and seedData.name or cfg.selectedSeed, seedStock,
                buyTrigger and (" (beli jika <"..tostring(cfg.buyMinQty)..")") or ""
            )})
        end
        do
            local lead = cfg.hamaLead or 60
            local total, due, nextLeft, nextName = 0, 0, nil, nil
            local now = os.time()
            local lad = workspace:FindFirstChild("KebunWarga") and workspace.KebunWarga:FindFirstChild("Ladang")
            if lad then
                for _, t in ipairs(lad:GetChildren()) do
                    local pest = t:GetAttribute("Pest")
                    if pest and (t:GetAttribute("Owner") == lp.UserId or cfg.helpOthers) then
                        total = total + 1
                        local ra = t:GetAttribute("ReadyAt")
                        local left = type(ra) == "number" and (ra - now) or 0
                        if left <= lead then due = due + 1 end
                        if not nextLeft or left < nextLeft then nextLeft, nextName = left, tostring(pest) end
                    end
                end
            end
            local function fmt(s) s = math.max(0, math.floor(s)); return string.format("%dm %02ds", s // 60, s % 60) end
            local line1 = not cfg.autoHama and "Auto Basmi Hama: OFF" or (total == 0 and "Tidak ada hama" or string.format("Hama aktif: %d  |  Siap dibasmi: %d", total, due))
            local line2 = nextLeft and string.format("Terdekat: %s, sisa panen %s", nextName, fmt(nextLeft)) or "Terdekat: -"
            local line3 = string.format("Basmi saat sisa <= %ds  |  Status: %s", lead, st.pestBusy and "MEMBASMI" or (due > 0 and "SIAP" or (total > 0 and "MENUNGGU" or "AMAN")))
            pcall(function() PestPara:Set({Title = "Status Hama", Content = line1 .. "\n" .. line2 .. "\n" .. line3}) end)
        end
        -- Ternak
        local ts    = lp:GetAttribute("TernakState") or "diam"
        local food  = tonumber(lp:GetAttribute("TernakFood")) or 0
        local mood  = tonumber(lp:GetAttribute("TernakMood")) or 0
        local lazy  = lp:GetAttribute("TernakLazy")==true
        local starve= lp:GetAttribute("TernakStarve")
        local kindT = lp:GetAttribute("TernakKind") or "?"
        local icon  = STATE_EMOJI[ts] or "❓"
        local warnLine
        if ts=="marah" then               warnLine="⚠️ MARAH — auto elus diblokir hingga tenang"
        elseif starve~=nil then           warnLine="🚨 LAPAR KABUR — butuh makan SEKARANG!"
        elseif food<=25 then              warnLine="🍖 Sangat lapar — perlu makan segera"
        elseif food<=70 then              warnLine="🍖 Lapar — akan dikasih makan otomatis"
        elseif lazy then                  warnLine="🥱 Malas — akan ditap untuk bangun"
        elseif ts=="tidur" then           warnLine="💤 Tidur — tidak akan diganggu"
        elseif mood<40 then               warnLine="💢 Mood buruk — perlu dielus"
        else                              warnLine="✅ Normal — benefit aktif"
        end
        TernakPara:Set({
            Title=string.format("%s %s — %s",icon,kindT:upper(),ts:upper()),
            Content=string.format("Makan: %d%%  |  Mood: %d%%\n%s",food,mood,warnLine)
        })
    end
end)

AK.Win = Win; AK.Rayfield = Rayfield; AK.mkToggle = mkToggle
AK.destroyGui = function() pcall(function() Rayfield:Destroy() end) end
AK.toggles = toggles; AK.onReady = {}
if true then
    local okP, errP = pcall(function() __AK_MOD("profile")() end)
    if not okP then warn("[AutoKebun] profile: " .. tostring(errP)) end
end
if true then
    local okF, errF = pcall(function() __AK_MOD("fishing")() end)
    if not okF then warn("[AutoKebun] fishing: " .. tostring(errF)) end
end

pcall(function() Rayfield:LoadConfiguration() end)
local function resetFarm()
    syncing = true
    for _, k in ipairs({"masterAuto","helpOthers","autoBuy","autoTernak","fly","anchor"}) do cfg[k] = false; syncToggle(k, false) end
    for _, k in ipairs(MASTER_MODULES) do cfg[k] = false; syncToggle(k, false) end
    cfg.antiIdle = true; syncToggle("antiIdle", true)
    syncing = false
end
resetFarm()
task.delay(1.5, function()
    resetFarm()
    ready = true
    task.spawn(function()
        local last = false
        while _G.AK == AK and not _G.AutoKebunStop do
            task.wait(0.5)
            local want = (cfg.masterAuto == true and cfg.fishAuto == true)
            if want ~= last then
                last = want; mainSyncUntil = os.clock() + 0.6
                pcall(function() mainT:Set(want) end)
            end
        end
    end)
    if AK.setupAntiIdle then pcall(AK.setupAntiIdle) end
    for _, f in ipairs(AK.onReady) do task.spawn(f) end
end)
Rayfield:Notify({
    Title="Garden Voice Toolkit Auto",
    Content="Anti-Idle ON. Master sync dua arah. Auto Beli: trigger min stok. Elus: dynamic tap.",
    Duration=6,
})
print("[AutoKebun] GUI v3.1 final ready")

end
-- AutoKebun v3.1 Loader
if _G.AutoKebunStop ~= nil then _G.AutoKebunStop = true; task.wait(0.6) end
_G.AutoKebunStop = false; _G.AK = nil
local lp = game:GetService("Players").LocalPlayer
for _,n in ipairs({"AK_GUI","AutoKebunGui","Rayfield"}) do
    local g = lp.PlayerGui:FindFirstChild(n); if g then g:Destroy() end
end
local ok1, e1 = pcall(__AK_MOD("core"))
if not ok1 then warn("[AutoKebun] Core: "..tostring(e1)); return end
task.wait(0.3)
local ok2, e2 = pcall(__AK_MOD("gui"))
if not ok2 then warn("[AutoKebun] GUI: "..tostring(e2)); return end
