-- Carga el addon completo sobre una API de WoW simulada y comprueba los tooltips.
-- Ejecutar con: python scripts/run-tests.py

local anyMethod = { __index = function() return function() end end }

local function FontString(owner)
  return setmetatable({
    SetText = function(_, text) owner.label = owner.label or text end,
    GetStringWidth = function() return 40 end,
  }, anyMethod)
end

local function Tooltip(name)
  local tip = { lines = {}, hooks = {}, name = name }
  _G[name .. "TextRight1"] = { SetText = function(_, text) tip.stack = text end, Show = function() end }
  function tip:GetName() return self.name end
  function tip:IsShown() return true end
  function tip:Show() end
  function tip:HasScript(script) return not script:find("^OnTooltipSet") end
  function tip:HookScript(script, fn)
    self.hooks[script] = self.hooks[script] or {}
    table.insert(self.hooks[script], fn)
  end
  function tip:Fire(script) for _, fn in ipairs(self.hooks[script] or {}) do fn(self) end end
  function tip:AddLine(text) table.insert(self.lines, text) end
  function tip:AddDoubleLine(left, right) table.insert(self.lines, left .. " " .. right) end
  function tip:GetItem() return "Item", "item:100" end
  function tip:GetOwner() return { GetName = function() return self.ownerName end } end
  function tip:GetPrimaryTooltipInfo() return self.info end
  -- Como TooltipDataHandlerMixin: limpia, y avisa a los addons antes de volver.
  function tip:Refresh()
    self.lines, self.stack = {}, nil
    self:Fire("OnTooltipCleared")
    self.info = self.info or {}
    self.info.tooltipData = { id = 100 }
    PostItem(self, self.info.tooltipData)
  end
  for method, getter in pairs({ SetBagItem = "GetBagItem", SetMerchantItem = "GetMerchantItem",
                                SetLootItem = "GetLootItem", SetAction = "GetAction",
                                SetItemKey = "GetItemKey", SetQuestItem = "GetQuestItem" }) do
    tip[method] = function(self, ...)
      self.info = { getterName = getter, getterArgs = { ... } }
      self:Refresh()
    end
  end
  function tip:SetHyperlink() end
  return tip
end

-- `api` cambia o añade funciones de la API simulada antes de cargar el addon.
local function Load(api)
  frames = {}
  CreateFrame = function()
    local frame = setmetatable({ scripts = {} }, anyMethod)
    frame.Text = FontString(frame)
    frame.CreateFontString = function() return FontString({}) end
    frame.CreateTexture = function() return setmetatable({}, anyMethod) end
    frame.GetWidth = function() return 600 end
    frame._init = false
    frame.label = false
    frame.OnRefresh = false
    frame.SetScript = function(self, script, fn) self.scripts[script] = fn end
    frames[#frames + 1] = frame
    return frame
  end
  hooksecurefunc = function(object, method, fn)
    if type(object) ~= "table" then return end
    local original = object[method]
    object[method] = function(...) original(...) fn(...) end
  end
  WHITE_FONT_COLOR = { r = 1, g = 1, b = 1 }
  HIGHLIGHT_FONT_COLOR = setmetatable({}, anyMethod)
  GRAY_FONT_COLOR = HIGHLIGHT_FONT_COLOR
  Enum = { TooltipDataType = { Item = 1, Spell = 2 } }
  TooltipDataProcessor = { AddTooltipPostCall = function(kind, fn) if kind == 1 then PostItem = fn else PostSpell = fn end end }
  C_Timer = { NewTicker = function() end, After = function() end }
  C_Item = {
    GetItemMaxStackSizeByID = function() return 200 end,
    GetItemIconByID = function() return 7 end,
    GetItemCount = function() return 40 end,
  }
  C_Container = {
    GetContainerItemID = function() return 100 end,
    GetContainerItemInfo = function() return { stackCount = 5 } end,
  }
  C_MerchantFrame = { GetItemInfo = function() return { stackCount = 20 } end }
  GetMerchantItemInfo = nil
  GetMerchantItemLink = function() return "item:100" end
  GetLootSlotLink = GetMerchantItemLink
  GetLootSlotInfo = function() return "icon", "Item", 3 end
  GetActionInfo = function() return "item", 100 end
  GetActionCount = function() return 0 end
  UnitExists = function() return true end
  UnitIsPlayer = UnitExists
  UnitIsUnit = UnitExists
  UnitClass = function() return "Mage", "MAGE" end
  UnitGUID = function() return "Player-1" end
  GetTime = function() return 100 end
  GetBuildInfo = function() return "12.1.7", "71586", "", 120107 end
  time = GetTime
  GetSpecialization = function() return 1 end
  GetSpecializationInfo = function() return 64, "Frost" end
  SlashCmdList = {}
  TooltipExtraDataDB = nil
  for name, value in pairs(api or {}) do _G[name] = value end

  GameTooltip, ItemRefTooltip = Tooltip("GameTooltip"), Tooltip("ItemRefTooltip")
  TED = { Changelog = changelog }
  assert(loadfile("TooltipExtraData.lua"))("TooltipExtraData", TED)
  for _, event in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN" }) do
    for i = 1, #frames do
      local onEvent = frames[i].scripts.OnEvent
      if onEvent then onEvent(frames[i], event, "TooltipExtraData") end
    end
  end
  return GameTooltip
end

local function Check(what, actual, expected)
  assert(actual == expected, what .. ": " .. tostring(actual) .. " (expected " .. tostring(expected) .. ")")
  print("ok", what)
end
local function Stack(tip) return tip.stack and tip.stack:match("^|c%x%x%x%x%x%x%x%x(.-)|r$") end

-- Todos los archivos que carga el TOC existen y no tienen errores de sintaxis.
for line in io.lines("TooltipExtraData.toc") do
  local file = line:match("^([^#%s].-%.lua)%s*$")
  if file then
    assert(loadfile((file:gsub("\\", "/"))))
    print("ok", "syntax of " .. file)
  end
end

local tip = Load()
tip:SetBagItem(0, 1)
Check("bag stack and total", Stack(tip), "5/200 (40)")
tip:Refresh()
Check("bag stack after a refresh", Stack(tip), "5/200 (40)")
tip:SetMerchantItem(1)
Check("vendor stack", Stack(tip), "20/200")
tip:Refresh()
Check("vendor stack after a refresh", Stack(tip), "20/200")
tip:SetLootItem(1)
Check("loot stack", Stack(tip), "3/200")
tip:SetAction(1)
Check("action bar shows the owned count", Stack(tip), "40/200")

-- Clientes cuyo tooltip no guarda el origen: decide el hook.
tip.GetPrimaryTooltipInfo = nil
tip:SetBagItem(0, 1)
Check("bag stack without tooltip info", Stack(tip), "5/200 (40)")

tip = Load()
C_Container.GetContainerItemInfo = function() return { stackCount = 40 } end
tip:SetBagItem(0, 1)
Check("single stack has no total", Stack(tip), "40/200")

tip = Load()
tip.ownerName = "AuctionHouseFrame"
tip:SetBagItem(0, 1)
Check("auction house shows the owned count", Stack(tip), "40/200")
tip:SetItemKey({ itemID = 100 })
Check("auction house search result", Stack(tip), "40/200")
tip.ownerName = "AuctionatorShoppingRow"
tip:SetItemKey({ itemID = 100 })
Check("Auctionator shows the owned count", Stack(tip), "40/200")
tip.ownerName = "QuestInfoItem1"
tip:SetQuestItem("reward", 1)
Check("other items show the owned count", Stack(tip), "40/200")
tip.ownerName = "AuctionHouseFrame"
TooltipExtraDataDB.modules.stack = false
TooltipExtraDataDB.itemNotes[100] = "my note"
tip:Refresh()
Check("auction house without stack", Stack(tip), nil)
Check("auction house keeps the other lines", #tip.lines, 3)

-- Spec, item level y repair son independientes, para ti y para los demás.
local function PlayerLines(isSelf, saved, build)
  local t = Load({
    GetBuildInfo = build,
    UnitIsUnit = function() return isSelf end,
    TooltipExtraDataDB = saved,
    GetAverageItemLevel = function() return 250 end,
    GetInventoryItemDurability = function() return 50, 100 end,
  })
  if isSelf then t:Fire("OnUpdate") else TED.Modules.PlayerInfo(t, "mouseover", "Frost", 250, 50) end
  return (table.concat(t.lines, " / "):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end
local function Only(who, field)
  local off = { spec = false, ilvl = false, repair = false }
  off[field] = true
  return { playerInfo = { [who] = off } }
end
for who, isSelf in pairs({ self = true, other = false }) do
  Check(who .. ": all", PlayerLines(isSelf), "Frost [250] / Repair: [50%]")
  Check(who .. ": only spec", PlayerLines(isSelf, Only(who, "spec")), "Frost")
  Check(who .. ": only item level", PlayerLines(isSelf, Only(who, "ilvl")), "[250]")
  Check(who .. ": only repair", PlayerLines(isSelf, Only(who, "repair")), "Repair: [50%]")
end

-- Forever no da la durabilidad de otros jugadores: allí solo existe tu repair.
local function Forever() return "1.60.1", "71619", "", 16001 end
Check("Forever: no repair for others", PlayerLines(false, nil, Forever), "Frost [250]")
Check("Forever: your repair", PlayerLines(true, nil, Forever), "Frost [250] / Repair: [50%]")

-- Configuración guardada por 1.9.2 o anterior.
Check("old playerself = false is kept", PlayerLines(true, { modules = { playerself = false } }), "")
Check("old playerinfo = false is kept", PlayerLines(false, { modules = { playerinfo = false } }), "")
Check("old playerinfo = false leaves your own", PlayerLines(true, { modules = { playerinfo = false } }), "Frost [250] / Repair: [50%]")

-- Tooltips que el addon no engancha: los datos salen también la segunda vez.
Load()
local other = Tooltip("EmbeddedItemTooltip")
other:Refresh()
local firstLines = #other.lines
other:Refresh()
Check("other tooltips keep their lines", #other.lines, firstLines)
Check("other tooltips have lines", firstLines > 0, true)
other.info = { tooltipData = { id = 100 } }
PostItem(other, { id = 100 })
Check("appended data does not repeat lines", #other.lines, firstLines)

-- Los valores secretos se ignoran.
tip = Load({ issecretvalue = function(value) return value == "item:999" or value == 999 or value == "spell:999" end })
tip.GetItem = function() return "Item", "item:999" end
tip:Refresh()
Check("secret item link", #tip.lines, 0)
tip.GetSpell = function() return "Spell", 999 end
PostSpell(tip, {})
tip:SetHyperlink("spell:999")
Check("secret spell", #tip.lines, 0)
tip.GetSpell = function() return "Spell", 50 end
PostSpell(tip, {})
Check("normal spell", tip.lines[1]:find("50") ~= nil, true)
issecretvalue = nil

-- No se inspecciona a nadie mientras Blizzard muestra a un jugador inspeccionado.
local inspected, now = 0, 100
tip = Load({
  UnitIsUnit = function() return false end,
  CanInspect = function() return true end,
  NotifyInspect = function() inspected = inspected + 1 end,
  C_Timer = { NewTicker = function() end, After = function(_, fn) fn() end },
})
GetTime = function() return now end
local function Hover() now = now + 10 tip:Fire("OnUpdate") return inspected end
local shown, talents = true, false
InspectFrame = { IsShown = function() return shown end }
PlayerSpellsFrame = { IsShown = function() return talents end, IsInspecting = function() return true end }
Check("no inspect with the Inspect window open", Hover(), 0)
shown, talents = false, true
Check("no inspect with inspected talents open", Hover(), 0)
talents = false
Check("inspect works after closing them", Hover(), 1)
InspectFrame, PlayerSpellsFrame, CanInspect = nil, nil, nil

-- La ventana de novedades se abre solo si hay cambios que mostrar.
local function OpensChangelog(seen, entries)
  changelog = entries
  local opened = false
  Load({
    TooltipExtraDataDB = { enabled = true, changelogSeenVersion = seen },
    C_AddOns = { GetAddOnMetadata = function() return "1.10.2" end },
    C_Timer = { NewTicker = function() end, After = function(delay) opened = opened or delay == 3 end },
  })
  changelog = nil
  return opened
end
local news = { { version = "1.10.1", sections = {} } }
Check("changelog opens after an update", OpensChangelog("1.10.0", news), true)
Check("changelog stays closed without new entries", OpensChangelog("1.10.1", news), false)
Check("changelog stays closed without data", OpensChangelog("1.10.0", {}), false)

-- Comandos.
Load()
local ted, info = SlashCmdList.TOOLTIPEXTRADATA, TooltipExtraDataDB.playerInfo
local realPrint = print
print = function() end
ted("playerinfo ilvl")
local one = tostring(info.other.spec) .. tostring(info.other.ilvl) .. tostring(info.self.ilvl)
ted("playerself")
local group = tostring(info.self.spec) .. tostring(info.self.ilvl) .. tostring(info.self.repair)
ted("playerself nothing")
print = realPrint
Check("/ted playerinfo ilvl", one, "truefalsetrue")
Check("/ted playerself", group, "falsefalsefalse")

-- El panel de opciones se abre y cada casilla cambia solo su valor.
local function OpenPanel()
  local boxes = {}
  for i = 1, #frames do
    if frames[i].scripts.OnShow then frames[i].scripts.OnShow(frames[i]) break end
  end
  for i = 1, #frames do
    local label = frames[i].label
    if label then boxes[label] = boxes[label] or {} table.insert(boxes[label], frames[i]) end
  end
  return boxes
end
local boxes = OpenPanel()
Check("one Repair check per row", #boxes.Repair, 2)
info.self.repair = true
boxes.Repair[1].GetChecked = function() return false end
boxes.Repair[1].scripts.OnClick(boxes.Repair[1])
Check("panel: other repair", info.other.repair, false)
Check("panel: self repair unchanged", info.self.repair, true)

-- En Forever: una sola casilla Repair, y el comando no cambia nada.
Load({ GetBuildInfo = Forever })
Check("Forever panel: only your Repair check", #OpenPanel().Repair, 1)
info = TooltipExtraDataDB.playerInfo
print = function() end
SlashCmdList.TOOLTIPEXTRADATA("playerinfo repair")
info.other.spec, info.other.ilvl = false, false
SlashCmdList.TOOLTIPEXTRADATA("playerinfo")
print = realPrint
Check("Forever: /ted playerinfo repair changes nothing", info.other.repair, true)
Check("Forever: /ted playerinfo turns the rest on", info.other.spec and info.other.ilvl, true)
