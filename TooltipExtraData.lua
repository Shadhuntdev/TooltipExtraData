local addonName, TED = ...

TooltipExtraDataDB = TooltipExtraDataDB or {}

-- =========================
-- Defaults
-- =========================
local defaults = {
  enabled = true,
  colorGray = "808080",

  inspect = {
    cacheExpire = 600,
    delay = 0.05,
  },

  modules = {
    stack      = true,  -- current/max stack, plus (owned) in bags, or owned/max in AH/Auctionator
    itemid     = true,  -- ItemID on item tooltips
    spellid    = true,  -- SpellID on spell tooltips
    iconid     = true,  -- IconID (texture FileID) below ItemID/SpellID
    proficons  = true,  -- icons of the professions that use the item as a reagent
    notes      = true,  -- short user notes at the end of item tooltips
  },

  -- Data shown on player tooltips: other players (via inspect) and yourself
  playerInfo = {
    other = { spec = true, ilvl = true, repair = true },
    self  = { spec = true, ilvl = true, repair = true },
  },

  -- Color of the shown values (hex RRGGBB), set with the color swatches or /ted color
  colors = {
    stack   = "808080", -- stack numbers (current/max)
    itemid  = "ffffff",
    spellid = "ffffff",
    iconid  = "ffffff",
    repair  = "808080", -- repair percentage on player tooltips
    note    = "66ccff", -- item note text
  },

  -- Mouse shortcut that opens the note editor over an item tooltip
  noteBinding = {
    ctrl   = true,
    alt    = true,
    shift  = false,
    button = "RightButton", -- "LeftButton" | "RightButton" | "MiddleButton"
  },

  -- Item notes, keyed by ItemID: [itemID] = "text"
  itemNotes = {},

  professionIcons = {
    position = "bottom", -- "bottom" (end of tooltip) | "title" (below the item name)
    size     = "medium", -- "small" | "medium" | "large"
    filter   = "all",    -- "all" | "learned" | "manual"
    -- Manual selection, keyed by profession SkillLine ID
    selected = {
      [171] = true, [164] = true, [333] = true, [202] = true, [182] = true,
      [773] = true, [755] = true, [165] = true, [186] = true, [393] = true,
      [197] = true, [185] = true, [356] = true, [129] = true,
    },
  },
}

local function CopyDefaults(dst, src)
  for k, v in pairs(src) do
    if type(v) == "table" then
      if type(dst[k]) ~= "table" then
        dst[k] = {}
      end
      CopyDefaults(dst[k], v)
    elseif dst[k] == nil then
      dst[k] = v
    end
  end
end

local function Gray(text)
  local hex = (TooltipExtraDataDB and TooltipExtraDataDB.colorGray) or "808080"
  return "|cff" .. hex .. tostring(text) .. "|r"
end

local function Enabled()
  return TooltipExtraDataDB and TooltipExtraDataDB.enabled
end

local function NormalizeHex(hex)
  if type(hex) ~= "string" then return nil end
  hex = hex:gsub("^#", ""):lower()
  if hex:match("^%x%x%x%x%x%x$") then
    return hex
  end
  return nil
end

local function HexToRGB(hex)
  hex = NormalizeHex(hex) or "ffffff"
  return tonumber(hex:sub(1, 2), 16) / 255,
    tonumber(hex:sub(3, 4), 16) / 255,
    tonumber(hex:sub(5, 6), 16) / 255
end

local function RGBToHex(r, g, b)
  local function byte(v)
    return math.floor(math.max(0, math.min(1, tonumber(v) or 1)) * 255 + 0.5)
  end
  return string.format("%02x%02x%02x", byte(r), byte(g), byte(b))
end

local function GetColorHex(key)
  local colors = TooltipExtraDataDB and TooltipExtraDataDB.colors
  return (colors and NormalizeHex(colors[key])) or defaults.colors[key]
end

local function GetColor(key)
  return HexToRGB(GetColorHex(key))
end

local function ColorByKey(key, text)
  return "|cff" .. GetColorHex(key) .. tostring(text) .. "|r"
end

local function ModuleOn(key)
  return Enabled() and TooltipExtraDataDB.modules and TooltipExtraDataDB.modules[key]
end

-- who: "other" | "self"; field: "spec" | "ilvl" | "repair"
local function PlayerInfoOn(who, field)
  local info = TooltipExtraDataDB and TooltipExtraDataDB.playerInfo
  return Enabled() and info and info[who] and info[who][field]
end

local function AnyPlayerInfoOn(who)
  return PlayerInfoOn(who, "spec") or PlayerInfoOn(who, "ilvl") or PlayerInfoOn(who, "repair")
end

-- Up to 1.9.2 a single option (modules.playerinfo / modules.playerself) covered the three values.
local function MigratePlayerInfo(db)
  if type(db.modules) ~= "table" then return end
  for who, oldKey in pairs({ other = "playerinfo", self = "playerself" }) do
    if db.modules[oldKey] == false then
      db.playerInfo = db.playerInfo or {}
      db.playerInfo[who] = { spec = false, ilvl = false, repair = false }
    end
    db.modules[oldKey] = nil
  end
end

local function GetInspectCacheExpire()
  local value = TooltipExtraDataDB
    and TooltipExtraDataDB.inspect
    and TooltipExtraDataDB.inspect.cacheExpire

  value = tonumber(value)
  if value and value > 0 then
    return value
  end

  return 600
end

local function GetInspectDelay()
  local value = TooltipExtraDataDB
    and TooltipExtraDataDB.inspect
    and TooltipExtraDataDB.inspect.delay

  value = tonumber(value)
  if value and value >= 0 then
    return value
  end

  return 0.05
end

-- =========================
-- Safe helpers
-- =========================
local function SafeCall(fn, ...)
  if type(fn) ~= "function" then
    return false
  end
  return pcall(fn, ...)
end

-- Detecta valores secretos de Retail (no se pueden comparar ni indexar).
local function IsSecret(value)
  if issecretvalue then
    local ok, secret = pcall(issecretvalue, value)
    return not ok or secret and true or false
  end
  return false
end

-- Devuelve un número utilizable, o nil si es secreto o no numérico.
local function SafeNumber(value)
  if value == nil or IsSecret(value) then
    return nil
  end

  local ok, n = pcall(tonumber, value)
  if not ok or type(n) ~= "number" then
    return nil
  end

  -- Si la comparación falla, el número sigue siendo secreto.
  local okCmp = pcall(function() return n > 0 end)
  if not okCmp then
    return nil
  end

  return n
end

local function SafeCompare(a, b)
  local ta, tb = type(a), type(b)
  if ta ~= tb then
    return false
  end

  if ta == "nil" then
    return true
  end

  if ta == "number" or ta == "boolean" then
    return a == b
  end

  -- Evita comparar strings tainted/secret strings directamente.
  if ta == "string" then
    return false
  end

  local ok, result = pcall(function()
    return a == b
  end)

  return ok and result or false
end

local function IsSafeTableKey(key)
  local test = {}
  local ok = pcall(function()
    test[key] = true
    test[key] = nil
  end)

  return ok
end

local function SafeTableGet(tbl, key)
  if type(tbl) ~= "table" or key == nil then
    return nil
  end

  local ok, value = pcall(function()
    return tbl[key]
  end)

  if ok then
    return value
  end

  return nil
end

local function SafeTableSet(tbl, key, value)
  if type(tbl) ~= "table" or key == nil then
    return false
  end

  local ok = pcall(function()
    tbl[key] = value
  end)

  return ok
end

-- =========================
-- Tooltip state helpers
-- =========================
local function ensureTooltipState(tooltip)
  if not tooltip then return nil end
  tooltip.TED_State = tooltip.TED_State or {}
  return tooltip.TED_State
end

local function wasAdded(tooltip, key, value)
  local state = ensureTooltipState(tooltip)
  if not state then return false end

  if value == nil then
    return state[key] and true or false
  end

  return SafeCompare(state[key], value)
end

local function markAdded(tooltip, key, value)
  local state = ensureTooltipState(tooltip)
  if not state then return end

  if value == nil then
    state[key] = true
  else
    state[key] = value
  end
end

local function clearTooltipState(tooltip)
  if tooltip then
    tooltip.TED_State = nil
    tooltip.TED_InspectPending = nil
    tooltip.TED_NextPlayerInfoCheck = nil
  end
end

-- =========================
-- Tooltip helpers
-- =========================
local function getTooltipName(tooltip)
  return tooltip and tooltip.GetName and tooltip:GetName() or nil
end

local function addDoubleLine(tooltip, leftText, rightText, rr, rg, rb)
  if not tooltip or not tooltip.AddDoubleLine then return end

  local ok = SafeCall(
    tooltip.AddDoubleLine,
    tooltip,
    leftText,
    rightText,
    nil, nil, nil,
    rr or WHITE_FONT_COLOR.r,
    rg or WHITE_FONT_COLOR.g,
    rb or WHITE_FONT_COLOR.b
  )

  if ok then
    SafeCall(tooltip.Show, tooltip)
  end
end

local function addSingleLine(tooltip, text, r, g, b)
  if not tooltip or not tooltip.AddLine or not text or text == "" then return end

  local ok = SafeCall(tooltip.AddLine, tooltip, text, r or 1, g or 1, b or 1, true)
  if ok then
    SafeCall(tooltip.Show, tooltip)
  end
end

local function SafeHookScript(frame, scriptName, fn)
  if frame and frame.HasScript and frame:HasScript(scriptName) then
    frame:HookScript(scriptName, fn)
  end
end

local function GetUnitClassColor(unit)
  if not unit or not UnitClass then
    return 1, 1, 1
  end

  local _, classFile = UnitClass(unit)
  if not classFile then
    return 1, 1, 1
  end

  local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
  if color then
    return color.r or 1, color.g or 1, color.b or 1
  end

  return 1, 1, 1
end

local function ColorizeText(text, r, g, b)
  if not text then return "" end
  r = math.max(0, math.min(1, tonumber(r) or 1))
  g = math.max(0, math.min(1, tonumber(g) or 1))
  b = math.max(0, math.min(1, tonumber(b) or 1))
  return string.format("|cff%02x%02x%02x%s|r", r * 255, g * 255, b * 255, tostring(text))
end

local function GetItemIDFromLink(link)
  if not link then return nil end
  return tonumber(link:match("item:(%d+)"))
end

local function GetItemIDFromItemKey(...)
  local a1, a2 = ...
  if type(a1) == "table" then
    return tonumber(a1.itemID or a1.itemId or a1.id)
  end
  if type(a1) == "number" then
    return tonumber(a1)
  end
  if type(a2) == "number" then
    return tonumber(a2)
  end
  return nil
end

local function NormalizeCount(count)
  if count == nil then
    return nil
  end

  local ok, n = pcall(function()
    return tonumber(count)
  end)

  if ok and n ~= nil then
    return n
  end

  return nil
end

local function ExtractCountFromTooltipData(data)
  if type(data) ~= "table" then return nil end

  local count = data.stackCount
    or data.quantity
    or data.count
    or data.itemCount
    or data.stackSize
    or data.charges

  return NormalizeCount(count)
end

local function ExtractItemIDFromAny(data)
  if type(data) ~= "table" then return nil end

  return tonumber(
    data.itemID
    or data.itemId
    or data.id
    or (type(data.itemKey) == "table" and (data.itemKey.itemID or data.itemKey.itemId))
    or (type(data.itemKeyInfo) == "table" and (data.itemKeyInfo.itemID or data.itemKeyInfo.itemId))
    or (type(data.auctionInfo) == "table" and (data.auctionInfo.itemID or data.auctionInfo.itemId))
  )
end

local function ExtractCountFromAny(data)
  if type(data) ~= "table" then return nil end

  return NormalizeCount(
    data.quantity
    or data.stackCount
    or data.count
    or data.itemCount
    or data.stackSize
  )
end

-- Las funciones globales ya no existen en Retail; se usan solo si falta la versión nueva.
local GetItemCount = (C_Item and C_Item.GetItemCount) or GetItemCount

local function GetOwnedItemCount(itemId)
  if not itemId or not GetItemCount then
    return 0
  end

  local ok, count = pcall(GetItemCount, itemId)
  if not ok or count == nil then
    return 0
  end

  local normalized = NormalizeCount(count)
  if normalized == nil then
    return 0
  end

  return normalized
end

-- Unidades que vende el vendedor en cada compra.
local function GetMerchantStack(index)
  if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
    local info = C_MerchantFrame.GetItemInfo(index)
    return info and info.stackCount
  end
  if GetMerchantItemInfo then
    return (select(4, GetMerchantItemInfo(index)))
  end
  return nil
end

local function GetBagStack(bag, slot)
  local info = C_Container and C_Container.GetContainerItemInfo and C_Container.GetContainerItemInfo(bag, slot)
  return info and (info.stackCount or info.quantity)
end

-- Cantidad exacta según el origen que Blizzard guarda en el tooltip. Se lee en cada
-- refresco, porque un refresco no vuelve a llamar a SetBagItem, SetMerchantItem, etc.
local STACK_BY_GETTER = {
  GetBagItem      = GetBagStack,
  GetMerchantItem = GetMerchantStack,
  GetLootItem     = function(slot) return (select(3, GetLootSlotInfo(slot))) end,
  GetLootRollItem = function(rollID) return (select(3, GetLootRollItemInfo(rollID))) end,
}

-- Devuelve la cantidad y si el objeto está en una bolsa.
local function GetSourceStack(tooltip)
  local ok, count, isBag = pcall(function()
    local info = tooltip:GetPrimaryTooltipInfo()
    local stack = STACK_BY_GETTER[info.getterName](unpack(info.getterArgs))
    return stack, info.getterName == "GetBagItem"
  end)
  if ok then return count, isBag end
  return nil
end

-- =========================
-- API wrappers
-- =========================
local GetItemMaxStackSizeByID = (C_Item and C_Item.GetItemMaxStackSizeByID) and C_Item.GetItemMaxStackSizeByID
local GetItemIconByID = (C_Item and C_Item.GetItemIconByID) and C_Item.GetItemIconByID or GetItemIconByID
local GetSpellTexture = (C_Spell and C_Spell.GetSpellTexture) and C_Spell.GetSpellTexture or GetSpellTexture

-- =========================
-- Safe unit resolution for inspect
-- =========================
local function ResolveInspectableUnit(tooltip)
  if tooltip ~= GameTooltip then
    return nil
  end

  local unit = "mouseover"

  if not UnitExists(unit) then return nil end
  if not UnitIsPlayer(unit) then return nil end
  if UnitIsUnit and UnitIsUnit(unit, "player") then
    if not AnyPlayerInfoOn("self") then
      return nil
    end
  elseif not AnyPlayerInfoOn("other") then
    return nil
  end
  if UnitIsConnected and not UnitIsConnected(unit) then return nil end
  if CanInspect and not CanInspect(unit, true) then return nil end

  return unit
end

-- =========================
-- Inspect cache / queue
-- =========================
TED.InspectCache = TED.InspectCache or {}
TED.InspectQueue = TED.InspectQueue or {}

local inspectFrame = CreateFrame("Frame")
local inspectTickerActive = false
local pendingInspectUnit = nil
local pendingInspectTooltip = nil
local pendingInspectGUID = nil
local pendingInspectStarted = nil
local lastInspectRequestByKey = {}

-- Si INSPECT_READY no llega (fuera de rango, otro addon pisó el NotifyInspect, etc.),
-- liberamos la petición pendiente para no bloquear la cola para siempre.
local INSPECT_TIMEOUT = 4
-- Reintentos para leer la durabilidad: los tooltips de los objetos inspeccionados
-- pueden no estar cargados todavía cuando llega INSPECT_READY.
local REPAIR_RETRY_INTERVAL = 0.25
local REPAIR_RETRY_MAX = 8
local INCOMPLETE_CACHE_EXPIRE = 30
local pendingInspectRetrying = false

local function CanReadInspectRepair()
  return PlayerInfoOn("other", "repair") and C_TooltipInfo and C_TooltipInfo.GetInventoryItem and true or false
end

local function SafeGUIDMatches(unit, guid)
  if type(unit) ~= "string" or guid == nil or IsSecret(guid) then return false end
  if not UnitExists(unit) then return false end
  local okGuid, unitGuid = pcall(UnitGUID, unit)
  if not okGuid or unitGuid == nil or IsSecret(unitGuid) then return false end
  local okCmp, same = pcall(function() return unitGuid == guid end)
  return okCmp and same == true
end

-- Busca un token de unidad que apunte al GUID inspeccionado. El ratón puede haberse
-- movido a otro jugador antes de que llegue INSPECT_READY.
local function FindUnitByGUID(guid)
  if SafeGUIDMatches("mouseover", guid) then return "mouseover" end
  if SafeGUIDMatches("target", guid) then return "target" end
  if SafeGUIDMatches("focus", guid) then return "focus" end
  for i = 1, 4 do
    local unit = "party" .. i
    if SafeGUIDMatches(unit, guid) then return unit end
  end
  if IsInRaid and IsInRaid() then
    for i = 1, 40 do
      local unit = "raid" .. i
      if SafeGUIDMatches(unit, guid) then return unit end
    end
  end
  return nil
end

local function ResetPendingInspect(clearInspect)
  if pendingInspectTooltip then
    pendingInspectTooltip.TED_InspectPending = nil
  end
  pendingInspectUnit = nil
  pendingInspectTooltip = nil
  pendingInspectGUID = nil
  pendingInspectStarted = nil
  pendingInspectRetrying = false
  if clearInspect and ClearInspectPlayer and not (InspectFrame and InspectFrame:IsShown()) then
    SafeCall(ClearInspectPlayer)
  end
end

local function GetSafeUnitKey(unit)
  -- Avoid UnitFullName() for inspect cache keys.
  -- In modern Retail, UnitFullName() can return secret/tainted strings from tooltip-driven flows,
  -- and comparing/concatenating those values can throw secure execution errors.
  if unit ~= "mouseover" then return nil end
  if not UnitExists or not UnitExists(unit) then return nil end
  if not UnitIsPlayer or not UnitIsPlayer(unit) then return nil end

  local okGuid, guid = pcall(UnitGUID, unit)
  if okGuid and type(guid) == "string" and IsSafeTableKey(guid) then
    return guid
  end

  return nil
end

local function GetCachedInspectData(unit)
  local key = GetSafeUnitKey(unit)
  if not key then return nil end

  local data = SafeTableGet(TED.InspectCache, key)
  if type(data) ~= "table" then
    return nil
  end

  -- Si faltó el repair (tooltips de objetos aún sin cargar), la entrada dura poco
  -- para que el próximo hover vuelva a inspeccionar en vez de esperar 10 minutos.
  local expire = GetInspectCacheExpire()
  if data.repairPercent == nil and CanReadInspectRepair() then
    expire = math.min(expire, INCOMPLETE_CACHE_EXPIRE)
  end

  local age = time() - (data.timestamp or 0)
  if age >= expire then
    SafeTableSet(TED.InspectCache, key, nil)
    return nil
  end

  return data
end

local function SetCachedInspectData(key, data)
  if not key or type(data) ~= "table" then return end

  data.timestamp = time()
  SafeTableSet(TED.InspectCache, key, data)
end

local function QueueInspect(unit, tooltip)
  if not AnyPlayerInfoOn("other") then return end
  if not unit or not tooltip then return end
  if type(unit) ~= "string" then return end
  if not UnitExists or not UnitExists(unit) then return end
  if not UnitIsPlayer or not UnitIsPlayer(unit) then return end
  if UnitIsUnit and UnitIsUnit(unit, "player") then return end
  if UnitIsConnected and not UnitIsConnected(unit) then return end
  if CanInspect and not CanInspect(unit, true) then return end

  if InCombatLockdown and InCombatLockdown() then return end

  local key = GetSafeUnitKey(unit)
  if not key then return end

  if GetCachedInspectData(unit) then
    return
  end

  local now = GetTime and GetTime() or time()
  local lastInspectRequest = SafeTableGet(lastInspectRequestByKey, key)
  if lastInspectRequest and (now - lastInspectRequest) < 3 then
    return
  end

  if tooltip.TED_InspectPending then
    return
  end

  for i = 1, #TED.InspectQueue do
    local entry = TED.InspectQueue[i]
    if entry and entry.tooltip == tooltip then
      return
    end
  end

  tooltip.TED_InspectPending = true

  table.insert(TED.InspectQueue, {
    unit = unit,
    tooltip = tooltip,
    key = key,
  })
end

local function ProcessInspectQueue()
  if pendingInspectUnit then
    local now = GetTime and GetTime() or time()
    if pendingInspectStarted and (now - pendingInspectStarted) >= INSPECT_TIMEOUT then
      ResetPendingInspect(false)
    else
      return
    end
  end

  if InCombatLockdown and InCombatLockdown() then
    return
  end

  while #TED.InspectQueue > 0 do
    local entry = table.remove(TED.InspectQueue, 1)
    if entry then
      local tooltip = entry.tooltip
      local unit = ResolveInspectableUnit(tooltip)

      -- Solo inspeccionar si el ratón sigue sobre el mismo jugador que se encoló.
      if tooltip and tooltip:IsShown() and unit and SafeGUIDMatches(unit, entry.key) then
        if CanInspect and CanInspect(unit, true) then
          pendingInspectUnit = unit
          pendingInspectTooltip = tooltip
          pendingInspectGUID = entry.key
          pendingInspectStarted = GetTime and GetTime() or time()
          if entry.key then
            SafeTableSet(lastInspectRequestByKey, entry.key, GetTime and GetTime() or time())
          end
          SafeCall(NotifyInspect, unit)
          return
        end
      end

      if tooltip then
        tooltip.TED_InspectPending = nil
      end
    end
  end
end

local function StartInspectTicker()
  if inspectTickerActive then return end
  inspectTickerActive = true

  C_Timer.NewTicker(0.35, function()
    if not AnyPlayerInfoOn("other") then
      return
    end
    ProcessInspectQueue()
  end)
end

local function GetSpecNameByID(specID)
  specID = SafeNumber(specID)
  if not specID or specID <= 0 then
    return nil
  end

  local ok, _, name = SafeCall(GetSpecializationInfoByID, specID)
  if not ok or IsSecret(name) then
    return nil
  end
  return name
end

-- Forever (1.60.1) no expone las funciones globales de especialización; usa C_SpecializationInfo.
local GetInspectSpecializationAPI = GetInspectSpecialization
  or (C_SpecializationInfo and C_SpecializationInfo.GetInspectSpecialization)
local GetSpecializationAPI = GetSpecialization
  or (C_SpecializationInfo and C_SpecializationInfo.GetSpecialization)
local GetSpecializationInfoAPI = GetSpecializationInfo
  or (C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo)

local function GetInspectSpecID(unit)
  local ok, specID = SafeCall(GetInspectSpecializationAPI, unit)
  return ok and SafeNumber(specID) or nil
end

local function FormatItemLevel(value)
  value = SafeNumber(value)
  if not value or value <= 0 then
    return nil
  end

  return tostring(math.floor(value + 0.5))
end

local function FormatRepairPercent(value)
  value = SafeNumber(value)
  if not value or value < 0 then
    return nil
  end

  if value > 100 then
    value = 100
  end

  return tostring(math.floor(value + 0.5)) .. "%"
end

local durableInventorySlots = {
  1,  -- Head
  3,  -- Shoulder
  5,  -- Chest
  6,  -- Waist
  7,  -- Legs
  8,  -- Feet
  9,  -- Wrist
  10, -- Hands
  16, -- Main hand
  17, -- Off hand
  18, -- Ranged (Forever)
}

-- Patrón construido a partir de la cadena localizada de durabilidad ("Durability %d / %d").
-- Un patrón genérico "N / M" también encajaba en otras líneas como "Upgrade Level: Hero 6/6",
-- que en Retail aparece antes que la durabilidad y daba un porcentaje falso.
local durabilityPattern
do
  local template = type(DURABILITY_TEMPLATE) == "string" and DURABILITY_TEMPLATE or nil
  if template then
    local p = template:gsub("%%%d?%$?d", "\001")
    p = p:gsub("[%%%(%)%.%+%-%*%?%[%]%^%$]", "%%%0")
    p = p:gsub("\001", "(%%d+)")
    durabilityPattern = p
  end
end

local function ParseDurabilityLine(text)
  if type(text) ~= "string" then
    return nil, nil
  end

  local ok, current, max = pcall(function()
    local currentText, maxText
    if durabilityPattern then
      currentText, maxText = text:match(durabilityPattern)
    else
      currentText, maxText = text:match("(%d+)%s*/%s*(%d+)")
    end
    return tonumber(currentText), tonumber(maxText)
  end)

  if ok and current and max and max > 0 and current >= 0 and current <= max then
    return current, max
  end

  return nil, nil
end

local function GetInspectRepairPercent(unit)
  if not unit or type(unit) ~= "string" then return nil end
  if not C_TooltipInfo or not C_TooltipInfo.GetInventoryItem then return nil end

  local totalCurrent = 0
  local totalMax = 0

  for _, slot in ipairs(durableInventorySlots) do
    if slot then
      local okTooltip, tooltipData = pcall(C_TooltipInfo.GetInventoryItem, unit, slot)
      if okTooltip and tooltipData and type(tooltipData.lines) == "table" then
        for _, line in ipairs(tooltipData.lines) do
          local current, max = ParseDurabilityLine(line and line.leftText)
          if current and max then
            totalCurrent = totalCurrent + current
            totalMax = totalMax + max
            break
          end
        end
      end
    end
  end

  if totalMax <= 0 then
    return nil
  end

  return (totalCurrent / totalMax) * 100
end

-- Para el propio jugador la API directa es inmediata y no depende de que el
-- tooltip del objeto esté cargado.
local function GetPlayerRepairPercent()
  if not GetInventoryItemDurability then
    return GetInspectRepairPercent("player")
  end

  local totalCurrent = 0
  local totalMax = 0
  for _, slot in ipairs(durableInventorySlots) do
    local ok, current, max = pcall(GetInventoryItemDurability, slot)
    current, max = ok and SafeNumber(current), ok and SafeNumber(max)
    if current and max and max > 0 then
      totalCurrent = totalCurrent + current
      totalMax = totalMax + max
    end
  end

  if totalMax <= 0 then
    return nil
  end

  return (totalCurrent / totalMax) * 100
end
-- =========================
-- Modules
-- =========================
TED.Modules = {}

-- ---- Stack module
-- showOwned adds the owned total in parentheses when there are more units outside this stack.
function TED.Modules.Stack(tooltip, itemId, currentCount, showOwned)
  if not ModuleOn("stack") then return end
  if not GetItemMaxStackSizeByID then return end
  if not tooltip or not itemId or currentCount == nil then return end

  local itemIdNum = tonumber(itemId)
  local currentNum = NormalizeCount(currentCount)
  if not itemIdNum or currentNum == nil then return end

  local okMax, maxStack = pcall(GetItemMaxStackSizeByID, itemIdNum)
  if not okMax or not maxStack then return end

  local maxNum = NormalizeCount(maxStack)
  if maxNum == nil or maxNum <= 1 then return end

  local name = getTooltipName(tooltip)
  if not name then return end

  local right1 = _G[name .. "TextRight1"]
  if not right1 or not right1.SetText then return end

  local displayText = tostring(currentNum) .. "/" .. tostring(maxNum)
  if showOwned then
    local stack, owned = SafeNumber(currentNum), SafeNumber(GetOwnedItemCount(itemIdNum))
    if stack and owned and owned > stack then
      displayText = displayText .. " (" .. owned .. ")"
    end
  end

  local ok = SafeCall(right1.SetText, right1, ColorByKey("stack", displayText))
  if ok then
    SafeCall(right1.Show, right1)
    SafeCall(tooltip.Show, tooltip)
  end
end

-- ---- ItemID module
function TED.Modules.ItemID(tooltip, itemId)
  if not ModuleOn("itemid") then return end
  if not tooltip or not itemId then return end

  itemId = tonumber(itemId)
  if not itemId then return end

  if wasAdded(tooltip, "itemid", itemId) then return end
  addDoubleLine(tooltip, "ItemID", tostring(itemId), GetColor("itemid"))
  markAdded(tooltip, "itemid", itemId)
end

-- ---- SpellID module
function TED.Modules.SpellID(tooltip, spellId)
  if not ModuleOn("spellid") then return end
  if not tooltip or not spellId then return end

  spellId = tonumber(spellId)
  if not spellId then return end

  if wasAdded(tooltip, "spellid", spellId) then return end
  addDoubleLine(tooltip, "SpellID", tostring(spellId), GetColor("spellid"))
  markAdded(tooltip, "spellid", spellId)
end

-- ---- IconID module
function TED.Modules.IconID(tooltip, iconId)
  if not ModuleOn("iconid") then return end
  if not tooltip or not iconId then return end

  iconId = tonumber(iconId)
  if not iconId then return end

  if wasAdded(tooltip, "iconid", iconId) then return end
  addDoubleLine(tooltip, "IconID", tostring(iconId), GetColor("iconid"))
  markAdded(tooltip, "iconid", iconId)
end

-- ---- ProfessionIcons module
-- Bit order must match $Professions in scripts/build-profession-data.ps1 (bit = 2^(index-1)).
local PROFESSION_ORDER = { 171, 164, 333, 202, 182, 773, 755, 165, 186, 393, 197, 185, 356, 129 }

local PROFESSION_NAMES = {
  [171] = "Alchemy", [164] = "Blacksmithing", [333] = "Enchanting", [202] = "Engineering",
  [182] = "Herbalism", [773] = "Inscription", [755] = "Jewelcrafting", [165] = "Leatherworking",
  [186] = "Mining", [393] = "Skinning", [197] = "Tailoring", [185] = "Cooking",
  [356] = "Fishing", [129] = "First Aid",
}

local PROFESSION_ICON_SIZES = { small = 14, medium = 18, large = 24 }

local PROFESSION_BITS = {}
for index, skillLine in ipairs(PROFESSION_ORDER) do
  PROFESSION_BITS[skillLine] = 2 ^ (index - 1)
end

local function HasBit(mask, bitValue)
  return math.floor(mask / bitValue) % 2 == 1
end

local function GetProfessionIconSettings()
  return (TooltipExtraDataDB and TooltipExtraDataDB.professionIcons) or defaults.professionIcons
end

local function GetProfessionDisplayName(skillLine)
  if C_TradeSkillUI and C_TradeSkillUI.GetTradeSkillDisplayName then
    local ok, name = SafeCall(C_TradeSkillUI.GetTradeSkillDisplayName, skillLine)
    if ok and type(name) == "string" and name ~= "" and not IsSecret(name) then
      return name
    end
  end
  return PROFESSION_NAMES[skillLine] or tostring(skillLine)
end

-- Professions available in this client (Forever has no Inscription/Jewelcrafting, Retail no First Aid).
local function GetAvailableProfessions()
  local data = TED.ProfessionData
  local list = {}
  for _, skillLine in ipairs(PROFESSION_ORDER) do
    if data and data.icons and data.icons[skillLine] then
      list[#list + 1] = skillLine
    end
  end
  return list
end

-- Learned professions mask, invalidated on SKILL_LINES_CHANGED.
local learnedProfessionMask

local function GetLearnedProfessionMask()
  if learnedProfessionMask then return learnedProfessionMask end

  local mask = 0
  local okList, p1, p2, archaeology, fishing, cooking = SafeCall(GetProfessions)
  if okList then
    local indices = { p1, p2, archaeology, fishing, cooking }
    for i = 1, 5 do
      local index = SafeNumber(indices[i])
      if index then
        local okInfo, _, _, _, _, _, _, skillLine = SafeCall(GetProfessionInfo, index)
        skillLine = okInfo and SafeNumber(skillLine) or nil
        local bitValue = skillLine and PROFESSION_BITS[skillLine]
        if bitValue and not HasBit(mask, bitValue) then
          mask = mask + bitValue
        end
      end
    end
  end

  learnedProfessionMask = mask
  return mask
end

local function BuildProfessionIconsText(itemId)
  local data = TED.ProfessionData
  if not data or not data.items or not data.icons then return nil end

  local itemMask = data.items[itemId]
  if not itemMask then return nil end

  local settings = GetProfessionIconSettings()
  local filter = settings.filter
  local learnedMask = (filter == "learned") and GetLearnedProfessionMask() or nil
  local size = PROFESSION_ICON_SIZES[settings.size] or PROFESSION_ICON_SIZES.medium

  local parts = {}
  for _, skillLine in ipairs(PROFESSION_ORDER) do
    local bitValue = PROFESSION_BITS[skillLine]
    local icon = data.icons[skillLine]
    if icon and HasBit(itemMask, bitValue) then
      local show = true
      if filter == "learned" then
        show = HasBit(learnedMask, bitValue)
      elseif filter == "manual" then
        show = settings.selected and settings.selected[skillLine] and true or false
      end
      if show then
        parts[#parts + 1] = "|T" .. icon .. ":" .. size .. ":" .. size .. "|t"
      end
    end
  end

  if #parts == 0 then return nil end
  return table.concat(parts, " ")
end

-- Puts the icons at the start of line 2 so they appear right below the item name.
-- The title line is left untouched because other addons read the item name from it.
local function InsertBelowTitle(tooltip, text)
  local name = getTooltipName(tooltip)
  if not name or not tooltip.NumLines then return false end

  local okLines, numLines = SafeCall(tooltip.NumLines, tooltip)
  numLines = okLines and SafeNumber(numLines) or nil
  if not numLines or numLines < 2 then return false end

  local line = _G[name .. "TextLeft2"]
  if not line or not line.GetText or not line.SetText then return false end

  local okText, current = SafeCall(line.GetText, line)
  if not okText or IsSecret(current) then return false end

  local newText = text
  if type(current) == "string" and current ~= "" then
    newText = text .. "\n" .. current
  end

  local ok = SafeCall(line.SetText, line, newText)
  if ok then
    SafeCall(tooltip.Show, tooltip)
  end
  return ok
end

function TED.Modules.ProfessionIcons(tooltip, itemId)
  if not ModuleOn("proficons") then return end
  if not tooltip or not itemId then return end

  itemId = tonumber(itemId)
  if not itemId then return end

  if wasAdded(tooltip, "proficons", itemId) then return end

  local text = BuildProfessionIconsText(itemId)
  if not text then return end

  local placed = false
  if GetProfessionIconSettings().position == "title" then
    placed = InsertBelowTitle(tooltip, text)
  end
  if not placed then
    -- Blank line to separate the icons from the previous line.
    addSingleLine(tooltip, " ")
    addSingleLine(tooltip, text)
  end

  markAdded(tooltip, "proficons", itemId)
end

-- ---- Item notes
local NOTE_MAX_LENGTH = 120
local NOTE_MODIFIERS = { "ctrl", "alt", "shift" }
local NOTE_MODIFIER_NAMES = { ctrl = "Ctrl", alt = "Alt", shift = "Shift" }
local NOTE_BUTTON_NAMES = {
  LeftButton   = "Left click",
  RightButton  = "Right click",
  MiddleButton = "Middle click",
}

local function GetItemNote(itemId)
  itemId = tonumber(itemId)
  local notes = TooltipExtraDataDB and TooltipExtraDataDB.itemNotes
  if not itemId or type(notes) ~= "table" then return nil end

  local note = notes[itemId]
  if type(note) == "string" and note ~= "" then
    return note
  end
  return nil
end

-- One line of plain text: no line breaks and no "|" escape sequences (colors, links, textures).
local function SanitizeNote(text)
  if type(text) ~= "string" or IsSecret(text) then return nil end
  text = text:gsub("[\r\n]+", " "):gsub("|", "")
  text = text:match("^%s*(.-)%s*$")
  if text == "" then return nil end
  return text
end

local function SetItemNote(itemId, text)
  itemId = tonumber(itemId)
  if not itemId then return nil end

  TooltipExtraDataDB.itemNotes = TooltipExtraDataDB.itemNotes or {}
  local note = SanitizeNote(text)
  TooltipExtraDataDB.itemNotes[itemId] = note
  return note
end

local function GetNoteBinding()
  local binding = TooltipExtraDataDB and TooltipExtraDataDB.noteBinding
  if type(binding) ~= "table" or not NOTE_BUTTON_NAMES[binding.button] then
    return defaults.noteBinding
  end
  return binding
end

local function DescribeNoteBinding()
  local binding = GetNoteBinding()
  local parts = {}
  for _, key in ipairs(NOTE_MODIFIERS) do
    if binding[key] then
      parts[#parts + 1] = NOTE_MODIFIER_NAMES[key]
    end
  end
  parts[#parts + 1] = NOTE_BUTTON_NAMES[binding.button]
  return table.concat(parts, " + ")
end

-- The pressed button and modifiers must match the shortcut exactly.
local function NoteBindingMatches(button)
  local binding = GetNoteBinding()
  if button ~= binding.button then return false end

  local pressed = {
    ctrl  = IsControlKeyDown and IsControlKeyDown() and true or false,
    alt   = IsAltKeyDown and IsAltKeyDown() and true or false,
    shift = IsShiftKeyDown and IsShiftKeyDown() and true or false,
  }
  local anyModifier = false
  for _, key in ipairs(NOTE_MODIFIERS) do
    if pressed[key] ~= (binding[key] and true or false) then
      return false
    end
    anyModifier = anyModifier or pressed[key]
  end
  -- Never react to a plain click.
  return anyModifier
end

function TED.Modules.Note(tooltip, itemId)
  if not ModuleOn("notes") then return end
  if not tooltip or not itemId then return end

  itemId = tonumber(itemId)
  if not itemId then return end

  if wasAdded(tooltip, "note", itemId) then return end

  local note = GetItemNote(itemId)
  if not note then return end

  addSingleLine(tooltip, Gray("Note: ") .. ColorByKey("note", note))
  markAdded(tooltip, "note", itemId)
end

-- Tooltip line scanning intentionally disabled for player info to avoid secret string comparisons.

-- ---- PlayerInfo module
function TED.Modules.PlayerInfo(tooltip, unit, specName, itemLevel, repairPercent)
  if not Enabled() then return end
  if not tooltip or not unit then return end

  local who = UnitIsUnit and UnitIsUnit(unit, "player") and "self" or "other"
  if not PlayerInfoOn(who, "spec") then specName = nil end
  local ilevelText = PlayerInfoOn(who, "ilvl") and FormatItemLevel(itemLevel) or nil
  local repairText = PlayerInfoOn(who, "repair") and FormatRepairPercent(repairPercent) or nil
  if not specName and not ilevelText and not repairText then return end

  local r, g, b = GetUnitClassColor(unit)
  local coloredSpec = specName and ColorizeText(specName, r, g, b) or nil

  local lineText
  if coloredSpec and ilevelText then
    lineText = coloredSpec .. " " .. Gray("[" .. ilevelText .. "]")
  elseif coloredSpec then
    lineText = coloredSpec
  elseif ilevelText then
    lineText = Gray("[" .. ilevelText .. "]")
  end

  -- Do not scan existing tooltip font strings here.
  -- FontString:GetText() may return secret/tainted strings, and comparing them can throw
  -- "attempt to compare ... secret string value" errors. Use our own per-tooltip state instead.
  if lineText and not wasAdded(tooltip, "playerinfo") then
    addSingleLine(tooltip, lineText)
    markAdded(tooltip, "playerinfo")
  end

  if repairText and not wasAdded(tooltip, "playerrepair") then
    addSingleLine(tooltip, Gray("Repair: ") .. ColorByKey("repair", "[" .. repairText .. "]"))
    markAdded(tooltip, "playerrepair")
  end
end

-- =========================
-- Common item/spell appliers
-- =========================
local function ApplyItemModules(tooltip, itemId, count, showOwned)
  if not Enabled() then return end
  if not tooltip or not itemId then return end

  itemId = tonumber(itemId)
  if not itemId then return end

  if count ~= nil then
    count = NormalizeCount(count)
    if count ~= nil then
      TED.Modules.Stack(tooltip, itemId, count, showOwned)
    end
  end

  TED.Modules.ItemID(tooltip, itemId)

  local okIcon, iconId = pcall(function()
    return GetItemIconByID and GetItemIconByID(itemId)
  end)

  if okIcon and iconId then
    TED.Modules.IconID(tooltip, iconId)
  end

  TED.Modules.ProfessionIcons(tooltip, itemId)
  TED.Modules.Note(tooltip, itemId)
end

local function ApplySpellModules(tooltip, spellId)
  if not Enabled() then return end
  if not tooltip or not spellId then return end

  spellId = tonumber(spellId)
  if not spellId then return end

  TED.Modules.SpellID(tooltip, spellId)

  local okIcon, iconId = pcall(function()
    return GetSpellTexture and GetSpellTexture(spellId)
  end)

  if okIcon and iconId then
    TED.Modules.IconID(tooltip, iconId)
  end
end

local function ApplyAHOwnedStack(tooltip, itemId)
  if not Enabled() then return end
  if not tooltip or not itemId then return end

  itemId = tonumber(itemId)
  if not itemId then return end

  local ownedCount = GetOwnedItemCount(itemId)
  ApplyItemModules(tooltip, itemId, ownedCount)
end

local function ApplyPlayerInfoToTooltip(tooltip, unit)
  if not Enabled() then return end
  if not tooltip or not unit then return end
  if type(unit) ~= "string" then return end
  if not UnitExists(unit) or not UnitIsPlayer(unit) then return end
  -- Special-case: if the unit is the player themselves and any `self` option
  -- is enabled, fetch local data immediately (no inspect queue).
  if UnitIsUnit and UnitIsUnit(unit, "player") and AnyPlayerInfoOn("self") then
    local specName = nil
    local okIndex, specIndex = SafeCall(GetSpecializationAPI)
    specIndex = okIndex and SafeNumber(specIndex) or nil
    if specIndex and specIndex > 0 then
      local okInfo, _, name = SafeCall(GetSpecializationInfoAPI, specIndex)
      if okInfo and type(name) == "string" and not IsSecret(name) then
        specName = name
      end
    end

    -- Fallback: try inspect-style API to get spec ID/name for player
    if not specName then
      local specID = GetInspectSpecID("player")
      if specID and specID > 0 then
        specName = GetSpecNameByID(specID)
      end
    end

    local itemLevel = (C_PaperDollInfo and C_PaperDollInfo.GetInspectItemLevel and C_PaperDollInfo.GetInspectItemLevel("player"))
    -- Fallback: use GetAverageItemLevel when available
    itemLevel = SafeNumber(itemLevel)
    if (not itemLevel or itemLevel == 0) and GetAverageItemLevel then
      local ok, avg = pcall(function() return GetAverageItemLevel() end)
      if ok and avg and tonumber(avg) then
        itemLevel = avg
      end
    end
    local repairPercent = GetPlayerRepairPercent()

    TED.Modules.PlayerInfo(tooltip, unit, specName, itemLevel, repairPercent)
    return
  end

  local cached = GetCachedInspectData(unit)
  if cached then
    TED.Modules.PlayerInfo(tooltip, unit, cached.specName, cached.itemLevel, cached.repairPercent)
    return
  end

  local capturedUnit = unit
  local capturedTooltip = tooltip
  local delay = GetInspectDelay()

  if delay <= 0 then
    QueueInspect(capturedUnit, capturedTooltip)
    ProcessInspectQueue()
    return
  end

  C_Timer.After(delay, function()
    if not capturedTooltip or not capturedTooltip:IsShown() then return end
    if type(capturedUnit) ~= "string" then return end
    if not UnitExists(capturedUnit) then return end
    if not UnitIsPlayer(capturedUnit) then return end
    if UnitIsUnit and UnitIsUnit(capturedUnit, "player") then return end

    QueueInspect(capturedUnit, capturedTooltip)
    ProcessInspectQueue()
  end)
end

-- =========================
-- Generic frame/data scanning
-- =========================
local function FindCountInFrameChain(frame, maxDepth)
  local depth = 0
  local current = frame
  maxDepth = maxDepth or 8

  while current and depth < maxDepth do
    local directCount = NormalizeCount(
      current.quantity
      or current.stackCount
      or current.count
      or current.itemCount
    )
    if directCount ~= nil then
      return directCount
    end

    if current.GetElementData then
      local ok, data = pcall(current.GetElementData, current)
      if ok and type(data) == "table" then
        local count = NormalizeCount(
          data.quantity
          or data.stackCount
          or data.count
          or data.itemCount
        )
        if count ~= nil then
          return count
        end

        if type(data.itemKeyInfo) == "table" then
          count = NormalizeCount(
            data.itemKeyInfo.quantity
            or data.itemKeyInfo.stackCount
            or data.itemKeyInfo.count
            or data.itemKeyInfo.itemCount
          )
          if count ~= nil then
            return count
          end
        end

        if type(data.auctionInfo) == "table" then
          count = NormalizeCount(
            data.auctionInfo.quantity
            or data.auctionInfo.stackCount
            or data.auctionInfo.count
            or data.auctionInfo.itemCount
          )
          if count ~= nil then
            return count
          end
        end
      end
    end

    current = current.GetParent and current:GetParent() or nil
    depth = depth + 1
  end

  return nil
end

local function IsAuctionatorFrame(frame)
  local depth = 0
  local current = frame

  while current and depth < 12 do
    local name = current.GetName and current:GetName()
    if type(name) == "string" and name:find("Auctionator", 1, true) then
      return true
    end

    if current.AuctionatorSellingFrame
      or current.AuctionatorShoppingFrame
      or current.AuctionatorCancellingFrame
      or current.AuctionatorTabMixin
      or current.Search
      or current.ResultsListing
      or current.BuyDisplay
    then
      return true
    end

    current = current.GetParent and current:GetParent() or nil
    depth = depth + 1
  end

  return false
end

local function ReadAuctionatorDataObject(data, wantedItemID, depth)
  if type(data) ~= "table" then return nil end
  depth = depth or 0
  if depth > 5 then return nil end

  local foundItemID = ExtractItemIDFromAny(data)
  local foundCount = ExtractCountFromAny(data)

  if foundCount ~= nil then
    if wantedItemID == nil or foundItemID == nil or foundItemID == wantedItemID then
      return foundCount
    end
  end

  local keys = {
    "data",
    "itemKey",
    "itemKeyInfo",
    "auctionInfo",
    "selectedData",
    "selectedRowData",
    "selectedResult",
    "selectedListing",
    "selectedItem",
    "selectedEntry",
    "rowData",
    "result",
    "listing",
    "searchResult",
    "currentRowData",
    "elementData",
    "searchData",
    "purchaseData",
    "buyData",
    "resultsData",
  }

  for _, key in ipairs(keys) do
    local sub = data[key]
    if type(sub) == "table" then
      local count = ReadAuctionatorDataObject(sub, wantedItemID, depth + 1)
      if count ~= nil then
        return count
      end
    end
  end

  return nil
end

local function ReadAuctionatorObject(obj, wantedItemID)
  if type(obj) ~= "table" then return nil end

  local count = ReadAuctionatorDataObject(obj, wantedItemID, 0)
  if count ~= nil then
    return count
  end

  local methods = {
    "GetElementData",
    "GetData",
    "GetSelectedData",
    "GetSelectedResult",
    "GetSelectedRowData",
    "GetResult",
    "GetListingData",
  }

  for _, methodName in ipairs(methods) do
    local method = obj[methodName]
    if type(method) == "function" then
      local ok, result = pcall(method, obj)
      if ok and type(result) == "table" then
        count = ReadAuctionatorDataObject(result, wantedItemID, 0)
        if count ~= nil then
          return count
        end
      end
    end
  end

  return nil
end

-- =========================
-- Owner/context-based stack detection
-- =========================
local function GetOwnerItemID(tooltip)
  if not tooltip or not tooltip.GetItem then return nil end
  local _, link = tooltip:GetItem()
  return GetItemIDFromLink(link)
end

local function IsAHLikeOwner(tooltip)
  local owner = tooltip and tooltip:GetOwner()
  if not owner then return false end

  local current = owner
  local depth = 0

  while current and depth < 12 do
    local name = current.GetName and current:GetName()
    if type(name) == "string" then
      if name:find("Auctionator", 1, true)
        or name:find("AuctionHouse", 1, true)
        or name:find("BrowseResults", 1, true)
        or name:find("Commodities", 1, true)
        or name:find("ItemBuyFrame", 1, true)
      then
        return true
      end
    end

    if IsAuctionatorFrame(current) then
      return true
    end

    current = current.GetParent and current:GetParent() or nil
    depth = depth + 1
  end

  return false
end

local function GetAuctionStackFromOwner(tooltip)
  local owner = tooltip and tooltip:GetOwner()
  if not owner then return nil end

  local itemId = GetOwnerItemID(tooltip)
  if not itemId then return nil end

  local count = FindCountInFrameChain(owner, 8)
  if count ~= nil then
    return GetOwnedItemCount(itemId)
  end

  return GetOwnedItemCount(itemId)
end

local function GetAuctionatorShoppingStack(tooltip)
  local owner = tooltip and tooltip:GetOwner()
  if not owner then return nil end

  local wantedItemID = GetOwnerItemID(tooltip)
  if not wantedItemID then return nil end

  local current = owner
  local depth = 0

  while current and depth < 12 do
    if IsAuctionatorFrame(current) then
      local count = ReadAuctionatorObject(current, wantedItemID)
      if count ~= nil then
        return GetOwnedItemCount(wantedItemID)
      end
    end

    current = current.GetParent and current:GetParent() or nil
    depth = depth + 1
  end

  local globalsToCheck = {
    "AuctionatorShoppingFrame",
    "AuctionatorShoppingTabFrame",
    "AuctionatorShoppingResultsListing",
    "AuctionatorShoppingResults",
    "AuctionatorResultsListing",
    "AuctionatorBuyCommodityFrame",
    "AuctionatorBuyItemFrame",
    "AuctionHouseFrame",
  }

  for _, globalName in ipairs(globalsToCheck) do
    local obj = rawget(_G, globalName)
    if type(obj) == "table" then
      local count = ReadAuctionatorObject(obj, wantedItemID)
      if count ~= nil then
        return GetOwnedItemCount(wantedItemID)
      end
    end
  end

  return GetOwnedItemCount(wantedItemID)
end

local function GetAuctionatorStackFromOwner(tooltip)
  local owner = tooltip and tooltip:GetOwner()
  if not owner then return nil end

  local itemId = GetOwnerItemID(tooltip)
  if not itemId then return nil end

  if not IsAuctionatorFrame(owner) then
    return GetAuctionatorShoppingStack(tooltip)
  end

  local count = FindCountInFrameChain(owner, 12)
  if count ~= nil then
    return GetOwnedItemCount(itemId)
  end

  count = ReadAuctionatorObject(owner, itemId)
  if count ~= nil then
    return GetOwnedItemCount(itemId)
  end

  return GetAuctionatorShoppingStack(tooltip)
end

local function ApplyContextStackFromOwner(tooltip)
  if not Enabled() then return end
  if not ModuleOn("stack") then return end
  if not tooltip then return end

  local itemId = GetOwnerItemID(tooltip)
  if not itemId then return end

  if IsAHLikeOwner(tooltip) then
    ApplyAHOwnedStack(tooltip, itemId)
    return
  end

  local auctionatorCount = GetAuctionatorStackFromOwner(tooltip)
  if auctionatorCount ~= nil then
    ApplyItemModules(tooltip, itemId, auctionatorCount)
    return
  end

  local auctionCount = GetAuctionStackFromOwner(tooltip)
  if auctionCount ~= nil then
    ApplyItemModules(tooltip, itemId, auctionCount)
    return
  end
end

-- =========================
-- Data extraction / hooks
-- =========================
local function handleItemFromTooltip(tooltip, data)
  if not Enabled() then return end
  if not tooltip or not tooltip.GetItem then return end

  local _, link = tooltip:GetItem()
  if not link then return end

  local itemId = GetItemIDFromLink(link)
  if not itemId then return end

  if IsAHLikeOwner(tooltip) then
    ApplyAHOwnedStack(tooltip, itemId)
    return
  end

  local count, isBag = GetSourceStack(tooltip)
  if count == nil then
    count = ExtractCountFromTooltipData(data)
  end
  ApplyItemModules(tooltip, itemId, count, isBag)

  if count == nil then
    ApplyContextStackFromOwner(tooltip)
  end
end

local function handleSpellFromTooltip(tooltip)
  if not Enabled() then return end
  if not tooltip or not tooltip.GetSpell then return end

  local _, spellId = tooltip:GetSpell()
  if not spellId then return end

  ApplySpellModules(tooltip, spellId)
end

local function handleUnitFromTooltip(tooltip)
  if not Enabled() then return end
  if not tooltip then return end

  local unit = ResolveInspectableUnit(tooltip)
  if not unit then return end

  ApplyPlayerInfoToTooltip(tooltip, unit)
end

local function onSetHyperlink(tooltip, link)
  if not Enabled() then return end
  if not link then return end

  local kind, id = link:match("^(%a+):(%d+)")
  id = tonumber(id)
  if not id then return end

  if kind == "item" then
    if IsAHLikeOwner(tooltip) then
      ApplyAHOwnedStack(tooltip, id)
    else
      ApplyItemModules(tooltip, id, nil)
    end
  elseif kind == "spell" then
    ApplySpellModules(tooltip, id)
  end
end

local function onSetItemKey(tooltip, ...)
  if not Enabled() then return end

  local itemId = GetItemIDFromItemKey(...)
  if not itemId then return end

  ApplyAHOwnedStack(tooltip, itemId)
  ApplyContextStackFromOwner(tooltip)
end

-- Bags
local function hookBags()
  if not (C_Container and C_Container.GetContainerItemInfo and C_Container.GetContainerItemID) then return end

  hooksecurefunc(GameTooltip, "SetBagItem", function(tooltip, bag, slot)
    if not Enabled() then return end

    local itemId = C_Container.GetContainerItemID(bag, slot)
    if not itemId then return end

    -- En la casa de subastas y Auctionator se muestra el total que tienes.
    if IsAHLikeOwner(tooltip) then
      ApplyAHOwnedStack(tooltip, itemId)
      return
    end

    ApplyItemModules(tooltip, itemId, GetBagStack(bag, slot), true)
  end)
end

-- Loot
local function hookLoot()
  if GetLootSlotLink and GetLootSlotInfo then
    hooksecurefunc(GameTooltip, "SetLootItem", function(tooltip, slot)
      if not Enabled() then return end

      local link = GetLootSlotLink(slot)
      if not link then return end

      local itemId = GetItemIDFromLink(link)
      local qty = select(3, GetLootSlotInfo(slot))

      if itemId then
        ApplyItemModules(tooltip, itemId, qty)
      end
    end)
  end

  if GetLootRollItemLink and GetLootRollItemInfo then
    hooksecurefunc(GameTooltip, "SetLootRollItem", function(tooltip, rollID)
      if not Enabled() then return end

      local link = GetLootRollItemLink(rollID)
      if not link then return end

      local itemId = GetItemIDFromLink(link)
      local qty = select(3, GetLootRollItemInfo(rollID))

      if itemId then
        ApplyItemModules(tooltip, itemId, qty)
      end
    end)
  end
end

-- Action bars
-- Resuelve el ItemID del objeto que muestra una macro en la barra de acción.
local function GetMacroActionItemID(tooltip, slot)
  local macroIndex

  if GetActionText and GetMacroIndexByName then
    local okName, macroName = SafeCall(GetActionText, slot)
    if okName and type(macroName) == "string" and not IsSecret(macroName) then
      local okIndex, index = SafeCall(GetMacroIndexByName, macroName)
      index = okIndex and SafeNumber(index) or nil
      if index and index > 0 then
        macroIndex = index
      end
    end
  end

  if macroIndex and GetMacroItem then
    local okItem, itemName, itemLink = SafeCall(GetMacroItem, macroIndex)
    if okItem then
      if not IsSecret(itemLink) then
        local okLink, itemId = pcall(GetItemIDFromLink, itemLink)
        if okLink and itemId then
          return itemId
        end
      end

      if type(itemName) == "string" and not IsSecret(itemName) and C_Item and C_Item.GetItemInfoInstant then
        local okInfo, itemId = SafeCall(C_Item.GetItemInfoInstant, itemName)
        itemId = okInfo and SafeNumber(itemId) or nil
        if itemId then
          return itemId
        end
      end
    end
  end

  -- Fallback: el objeto que Blizzard ya cargó en el tooltip de la macro.
  if tooltip and tooltip.GetItem then
    local okTip, _, link = SafeCall(tooltip.GetItem, tooltip)
    if okTip and link and not IsSecret(link) then
      local okLink, itemId = pcall(GetItemIDFromLink, link)
      if okLink and itemId then
        return itemId
      end
    end
  end

  return nil
end

local function hookActions()
  if not GetActionInfo then return end

  hooksecurefunc(GameTooltip, "SetAction", function(tooltip, slot)
    if not Enabled() then return end
    if not slot then return end

    local actionType, id = GetActionInfo(slot)

    local itemId
    if actionType == "item" and id then
      itemId = tonumber(id)
    elseif actionType == "macro" then
      itemId = GetMacroActionItemID(tooltip, slot)
    end
    if not itemId then return end

    -- GetActionCount puede devolver 0 o un valor secreto; se usa el total en bolsas.
    ApplyItemModules(tooltip, itemId, GetOwnedItemCount(itemId))
  end)
end

-- Merchants / vendors
local function hookMerchants()
  if GetMerchantItemLink then
    hooksecurefunc(GameTooltip, "SetMerchantItem", function(tooltip, index)
      if not Enabled() then return end
      if not index then return end

      local link = GetMerchantItemLink(index)
      if not link then return end

      local itemId = GetItemIDFromLink(link)
      if not itemId then return end

      ApplyItemModules(tooltip, itemId, GetMerchantStack(index))
    end)
  end
end

-- Auction House
local function hookAuctionHouse()
  if GameTooltip and GameTooltip.SetAuctionItem and GetAuctionItemLink and GetAuctionItemInfo then
    hooksecurefunc(GameTooltip, "SetAuctionItem", function(tooltip, list, index)
      if not Enabled() then return end
      if not list or not index then return end

      local link = GetAuctionItemLink(list, index)
      if not link then return end

      local itemId = GetItemIDFromLink(link)
      if not itemId then return end

      ApplyAHOwnedStack(tooltip, itemId)
    end)
  end
end

-- Auctionator / SetItemKey paths
local function hookItemKeyTooltips()
  if GameTooltip and GameTooltip.SetItemKey then
    hooksecurefunc(GameTooltip, "SetItemKey", function(tooltip, ...)
      onSetItemKey(tooltip, ...)
    end)
  end

  if ItemRefTooltip and ItemRefTooltip.SetItemKey then
    hooksecurefunc(ItemRefTooltip, "SetItemKey", function(tooltip, ...)
      onSetItemKey(tooltip, ...)
    end)
  end
end

-- =========================
-- Item note editor
-- =========================
local noteEditor

local function CreateNoteEditor()
  local frame = CreateFrame("Frame", "TooltipExtraDataNoteEditor", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  frame:SetSize(360, 132)
  frame:SetPoint("CENTER", 0, 160)
  frame:SetFrameStrata("DIALOG")
  frame:SetToplevel(true)
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:SetMovable(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  if frame.SetBackdrop then
    frame:SetBackdrop({
      bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
      edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
      tile = true, tileSize = 32, edgeSize = 32,
      insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
  end
  frame:Hide()

  local title = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  title:SetPoint("TOP", 0, -18)
  title:SetText("Item note")

  local itemText = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  itemText:SetPoint("TOP", title, "BOTTOM", 0, -8)
  itemText:SetWidth(320)
  itemText:SetWordWrap(false)
  frame.itemText = itemText

  local editBox = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
  editBox:SetSize(300, 20)
  editBox:SetPoint("TOP", itemText, "BOTTOM", 0, -10)
  editBox:SetAutoFocus(false)
  editBox:SetMaxLetters(NOTE_MAX_LENGTH)
  frame.editBox = editBox

  local function Save()
    local itemId = frame.itemId
    if itemId then
      local note = SetItemNote(itemId, editBox:GetText())
      if note then
        print("TooltipExtraData: note saved for " .. (frame.itemLabel or ("item " .. itemId)) .. ".")
      else
        print("TooltipExtraData: note removed for " .. (frame.itemLabel or ("item " .. itemId)) .. ".")
      end
    end
    frame:Hide()
  end

  local function Delete()
    local itemId = frame.itemId
    if itemId and GetItemNote(itemId) then
      SetItemNote(itemId, nil)
      print("TooltipExtraData: note removed for " .. (frame.itemLabel or ("item " .. itemId)) .. ".")
    end
    frame:Hide()
  end

  local function CreateButton(text, onClick)
    local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    button:SetSize(96, 22)
    button:SetText(text)
    button:SetScript("OnClick", onClick)
    return button
  end

  local saveButton = CreateButton("Save", Save)
  saveButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOM", -52, 18)
  local deleteButton = CreateButton("Delete", Delete)
  deleteButton:SetPoint("LEFT", saveButton, "RIGHT", 8, 0)
  local cancelButton = CreateButton("Cancel", function() frame:Hide() end)
  cancelButton:SetPoint("LEFT", deleteButton, "RIGHT", 8, 0)
  frame.deleteButton = deleteButton

  editBox:SetScript("OnEnterPressed", Save)
  editBox:SetScript("OnEscapePressed", function() frame:Hide() end)
  frame:SetScript("OnHide", function()
    editBox:ClearFocus()
    frame.itemId = nil
    frame.itemLabel = nil
  end)

  -- Escape also closes the editor when the edit box has no focus.
  if type(UISpecialFrames) == "table" then
    table.insert(UISpecialFrames, "TooltipExtraDataNoteEditor")
  end

  return frame
end

local function OpenNoteEditor(itemId, link)
  itemId = tonumber(itemId)
  if not itemId then return end

  noteEditor = noteEditor or CreateNoteEditor()

  local label = (type(link) == "string" and not IsSecret(link)) and link or ("ItemID " .. itemId)
  local okIcon, icon = pcall(function()
    return GetItemIconByID and GetItemIconByID(itemId)
  end)
  icon = okIcon and SafeNumber(icon) or nil

  noteEditor.itemId = itemId
  noteEditor.itemLabel = label
  noteEditor.itemText:SetText((icon and ("|T" .. icon .. ":16:16|t ") or "") .. label)

  local note = GetItemNote(itemId)
  noteEditor.editBox:SetText(note or "")
  noteEditor.deleteButton:SetEnabled(note ~= nil)

  noteEditor:Show()
  noteEditor:Raise()
  noteEditor.editBox:SetFocus()
  noteEditor.editBox:HighlightText()
end
TED.OpenNoteEditor = OpenNoteEditor

-- Item shown by a tooltip, read only through GetItem (no font string scanning).
local function GetTooltipItem(tooltip)
  if not tooltip or not tooltip.GetItem then return nil end

  local okShown, shown = SafeCall(tooltip.IsShown, tooltip)
  if not okShown or not shown then return nil end

  local ok, _, link = SafeCall(tooltip.GetItem, tooltip)
  if not ok or not link or IsSecret(link) then return nil end

  local okId, itemId = pcall(GetItemIDFromLink, link)
  if okId and itemId then
    return itemId, link
  end
  return nil
end

local lastNoteShortcut = 0

-- Opens the editor for the item under the mouse when the note shortcut is pressed.
-- The item comes from the visible item tooltip, so it works on bags, bank, action bars,
-- loot, vendors, chat links and any other frame that shows an item tooltip.
local function OnNoteShortcut(button, link)
  if not Enabled() or not ModuleOn("notes") then return end
  if not NoteBindingMatches(button) then return end

  local now = GetTime and GetTime() or time()
  if now - lastNoteShortcut < 0.3 then return end

  local itemId
  if link then
    local okId, id = pcall(GetItemIDFromLink, link)
    itemId = okId and id or nil
  end

  if not itemId then
    itemId, link = GetTooltipItem(GameTooltip)
  end

  if not itemId and ItemRefTooltip then
    local okOver, over = SafeCall(ItemRefTooltip.IsMouseOver, ItemRefTooltip)
    if okOver and over then
      itemId, link = GetTooltipItem(ItemRefTooltip)
    end
  end

  if not itemId then return end

  lastNoteShortcut = now
  OpenNoteEditor(itemId, link)
end

local noteShortcutFrame = CreateFrame("Frame")

local function hookNoteShortcut()
  -- GLOBAL_MOUSE_DOWN sees every click without touching secure buttons.
  local ok = pcall(noteShortcutFrame.RegisterEvent, noteShortcutFrame, "GLOBAL_MOUSE_DOWN")
  if ok then
    noteShortcutFrame:SetScript("OnEvent", function(_, event, button)
      if event == "GLOBAL_MOUSE_DOWN" then
        OnNoteShortcut(button)
      end
    end)
    return
  end

  -- Fallback for clients without GLOBAL_MOUSE_DOWN: modified clicks on items
  -- (bags, bank, loot, vendors, chat links) go through HandleModifiedItemClick.
  if type(HandleModifiedItemClick) == "function" and GetMouseButtonClicked then
    hooksecurefunc("HandleModifiedItemClick", function(link)
      if type(link) ~= "string" or IsSecret(link) then return end
      OnNoteShortcut(GetMouseButtonClicked(), link)
    end)
  end
end

-- =========================
-- Changelog window
-- =========================
-- Shown once per addon update (version from the TOC). The bottom checkbox stores the
-- current version in TooltipExtraDataDB.changelogSeenVersion, which hides the window
-- until the next update. The content comes from Data/Changelog.lua (generated).
local GetAddOnMetadataAPI = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
local changelogFrame
local isExistingInstall = false

local function GetAddonVersion()
  local ok, version = SafeCall(GetAddOnMetadataAPI, addonName, "Version")
  if ok and type(version) == "string" and version ~= "" and not IsSecret(version) then
    return version
  end
  return nil
end

local function ChangelogHidden()
  local version = GetAddonVersion()
  return version ~= nil and TooltipExtraDataDB.changelogSeenVersion == version
end

local function SetChangelogHidden(hidden)
  if hidden then
    TooltipExtraDataDB.changelogSeenVersion = GetAddonVersion()
  else
    TooltipExtraDataDB.changelogSeenVersion = nil
  end
end

local function BuildChangelogContent(content, width)
  local y = -4
  local function AddText(text, fontObject, indent, spacing)
    local fs = content:CreateFontString(nil, "ARTWORK", fontObject)
    fs:SetPoint("TOPLEFT", content, "TOPLEFT", indent, y)
    fs:SetWidth(width - indent)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(true)
    fs:SetText(text)
    y = y - (fs:GetStringHeight() or 12) - (spacing or 4)
    return fs
  end

  local entries = type(TED.Changelog) == "table" and TED.Changelog or {}
  if #entries == 0 then
    AddText("No changelog available.", "GameFontHighlight", 4)
  end

  for index, entry in ipairs(entries) do
    if index > 1 then
      y = y - 10
    end
    local header = "Version " .. tostring(entry.version)
    if entry.date and entry.date ~= "" then
      header = header .. "  " .. Gray("(" .. entry.date .. ")")
    end
    AddText(header, index == 1 and "GameFontNormalLarge" or "GameFontNormal", 4, 6)

    for _, section in ipairs(entry.sections or {}) do
      AddText(section.title, "GameFontNormalSmall", 10, 3)
      for _, item in ipairs(section.items or {}) do
        local bullet = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        bullet:SetPoint("TOPLEFT", content, "TOPLEFT", 16, y)
        bullet:SetText("-")
        AddText(item, "GameFontHighlightSmall", 26, 4)
      end
    end
  end

  content:SetHeight(math.max(1, -y + 8))
end

local function CreateChangelogFrame()
  local frame = CreateFrame("Frame", "TooltipExtraDataChangelog", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  frame:SetSize(540, 440)
  frame:SetPoint("CENTER")
  frame:SetFrameStrata("DIALOG")
  frame:SetToplevel(true)
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:SetMovable(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  if frame.SetBackdrop then
    frame:SetBackdrop({
      bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
      edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
      tile = true, tileSize = 32, edgeSize = 32,
      insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
  end
  frame:Hide()

  local title = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  title:SetPoint("TOP", 0, -20)
  frame.title = title

  local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", -6, -6)

  local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 22, -50)
  scroll:SetPoint("BOTTOMRIGHT", -40, 54)

  local content = CreateFrame("Frame", nil, scroll)
  content:SetSize(470, 1)
  scroll:SetScrollChild(content)
  BuildChangelogContent(content, 470)

  local hideCB = CreateFrame("CheckButton", nil, frame, "ChatConfigCheckButtonTemplate")
  hideCB:SetPoint("BOTTOMLEFT", 20, 18)
  hideCB.Text:SetText("Don't show again until the next update")
  hideCB:SetScript("OnClick", function(self)
    SetChangelogHidden(self:GetChecked() and true or false)
  end)
  frame.hideCB = hideCB

  local okButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
  okButton:SetSize(96, 22)
  okButton:SetPoint("BOTTOMRIGHT", -20, 18)
  okButton:SetText("Close")
  okButton:SetScript("OnClick", function() frame:Hide() end)

  if type(UISpecialFrames) == "table" then
    table.insert(UISpecialFrames, "TooltipExtraDataChangelog")
  end

  return frame
end

local function ShowChangelog()
  changelogFrame = changelogFrame or CreateChangelogFrame()
  local version = GetAddonVersion()
  changelogFrame.title:SetText("TooltipExtraData" .. (version and (" " .. version) or "") .. " - What's new")
  changelogFrame.hideCB:SetChecked(ChangelogHidden())
  changelogFrame:Show()
  changelogFrame:Raise()
end
TED.ShowChangelog = ShowChangelog

local function MaybeShowChangelogOnLogin()
  local version = GetAddonVersion()
  if not version then return end

  -- New install: nothing to announce, start counting from this version.
  if not isExistingInstall then
    TooltipExtraDataDB.changelogSeenVersion = version
    return
  end

  if ChangelogHidden() then return end
  if type(TED.Changelog) ~= "table" or #TED.Changelog == 0 then return end

  C_Timer.After(3, ShowChangelog)
end

-- =========================
-- Init (Retail-safe)
-- =========================
local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")

inspectFrame:RegisterEvent("INSPECT_READY")
inspectFrame:SetScript("OnEvent", function(_, event, guid)
  if event ~= "INSPECT_READY" then return end
  if not pendingInspectUnit then return end
  if not guid then
    ResetPendingInspect(true)
    ProcessInspectQueue()
    return
  end

  -- INSPECT_READY también llega por inspecciones de Blizzard u otros addons
  -- (p. ej. medidores de daño que inspeccionan al grupo). Ignorar las que no son nuestras.
  local requestedGUID = pendingInspectGUID
  if IsSecret(guid) or IsSecret(requestedGUID) then return end
  local okCmp, same = pcall(function() return guid == requestedGUID end)
  if not okCmp or not same then return end
  -- Ya estamos reintentando leer el repair de esta misma inspección.
  if pendingInspectRetrying then return end

  local currentTooltip = pendingInspectTooltip
  -- El ratón puede estar ya sobre otro jugador: leer los datos con un token que
  -- apunte de verdad al GUID inspeccionado, no con "mouseover" a ciegas.
  local currentUnit = FindUnitByGUID(requestedGUID)
  if not currentUnit then
    ResetPendingInspect(true)
    ProcessInspectQueue()
    return
  end

  local specID = GetInspectSpecID(currentUnit)
  local specName = GetSpecNameByID(specID)

  local itemLevel
  if C_PaperDollInfo then
    local okIlvl, value = SafeCall(C_PaperDollInfo.GetInspectItemLevel, currentUnit)
    itemLevel = okIlvl and SafeNumber(value) or nil
  end
  local repairPercent = SafeNumber(GetInspectRepairPercent(currentUnit))

  if specName or (itemLevel and itemLevel > 0) or repairPercent then
    SetCachedInspectData(requestedGUID, {
      specID = specID,
      specName = specName,
      itemLevel = itemLevel,
      repairPercent = repairPercent,
    })
  end

  local function RefreshTooltip()
    if currentTooltip and currentTooltip:IsShown() then
      local liveUnit = ResolveInspectableUnit(currentTooltip)
      if liveUnit then
        local cached = GetCachedInspectData(liveUnit)
        if cached then
          TED.Modules.PlayerInfo(currentTooltip, liveUnit, cached.specName, cached.itemLevel, cached.repairPercent)
        end
      end
    end
  end

  local function Finish()
    ResetPendingInspect(true)
    ProcessInspectQueue()
  end

  RefreshTooltip()

  if repairPercent or not CanReadInspectRepair() then
    Finish()
    return
  end

  -- Los tooltips de los objetos del jugador inspeccionado se cargan de forma asíncrona:
  -- reintentar la lectura de durabilidad un poco antes de soltar la inspección
  -- (ClearInspectPlayer borra los datos de inspección).
  pendingInspectRetrying = true
  pendingInspectStarted = GetTime and GetTime() or time()
  local attempts = 0

  local function RetryRepair()
    if pendingInspectGUID ~= requestedGUID or not pendingInspectRetrying then return end
    attempts = attempts + 1

    local unit = FindUnitByGUID(requestedGUID)
    local repair = unit and SafeNumber(GetInspectRepairPercent(unit)) or nil
    if repair then
      local data = SafeTableGet(TED.InspectCache, requestedGUID)
      if type(data) == "table" then
        data.repairPercent = repair
      else
        SetCachedInspectData(requestedGUID, { repairPercent = repair })
      end
      RefreshTooltip()
      Finish()
    elseif not unit or attempts >= REPAIR_RETRY_MAX then
      Finish()
    else
      C_Timer.After(REPAIR_RETRY_INTERVAL, RetryRepair)
    end
  end

  C_Timer.After(REPAIR_RETRY_INTERVAL, RetryRepair)
end)

f:SetScript("OnEvent", function(_, event, arg1)
  if event == "ADDON_LOADED" and arg1 == addonName then
    if type(TooltipExtraDataDB) ~= "table" then
      TooltipExtraDataDB = {}
    end
    -- Saved settings from an earlier version mean this is an update, not a new install.
    isExistingInstall = next(TooltipExtraDataDB) ~= nil
    MigratePlayerInfo(TooltipExtraDataDB)
    CopyDefaults(TooltipExtraDataDB, defaults)
  end

  if event == "PLAYER_LOGIN" then
    StartInspectTicker()
    MaybeShowChangelogOnLogin()

    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
      TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
        if not Enabled() then return end
        handleItemFromTooltip(tooltip, data)
      end)

      TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Spell, function(tooltip, data)
        if not Enabled() then return end
        handleSpellFromTooltip(tooltip, data)
      end)
    else
      SafeHookScript(GameTooltip, "OnTooltipSetItem", function(self)
        handleItemFromTooltip(self, nil)
      end)
      SafeHookScript(GameTooltip, "OnTooltipSetSpell", handleSpellFromTooltip)

      SafeHookScript(ItemRefTooltip, "OnTooltipSetItem", function(self)
        handleItemFromTooltip(self, nil)
      end)
      SafeHookScript(ItemRefTooltip, "OnTooltipSetSpell", handleSpellFromTooltip)
    end

    hooksecurefunc(GameTooltip, "SetHyperlink", onSetHyperlink)
    hooksecurefunc(ItemRefTooltip, "SetHyperlink", onSetHyperlink)

    hookBags()
    hookLoot()
    hookActions()
    hookMerchants()
    hookAuctionHouse()
    hookItemKeyTooltips()
    hookNoteShortcut()

    SafeHookScript(GameTooltip, "OnTooltipSetItem", function(self)
      ApplyContextStackFromOwner(self)
    end)

    SafeHookScript(ItemRefTooltip, "OnTooltipSetItem", function(self)
      ApplyContextStackFromOwner(self)
    end)

    SafeHookScript(GameTooltip, "OnTooltipSetUnit", function(self)
      self.TED_NextPlayerInfoCheck = nil
      handleUnitFromTooltip(self)
    end)

    SafeHookScript(GameTooltip, "OnUpdate", function(self)
      if not Enabled() then return end
      if not self:IsShown() then return end

      local now = GetTime and GetTime() or time()
      if self.TED_NextPlayerInfoCheck and now < self.TED_NextPlayerInfoCheck then return end
      self.TED_NextPlayerInfoCheck = now + 0.35

      local unit = ResolveInspectableUnit(self)
      if not unit then return end

      local cached = GetCachedInspectData(unit)
      if cached then
        TED.Modules.PlayerInfo(self, unit, cached.specName, cached.itemLevel, cached.repairPercent)
      elseif not self.TED_InspectPending then
        ApplyPlayerInfoToTooltip(self, unit)
      end
    end)

    SafeHookScript(GameTooltip, "OnTooltipCleared", function(self)
      clearTooltipState(self)
    end)
    SafeHookScript(GameTooltip, "OnHide", function(self)
      clearTooltipState(self)
    end)

    SafeHookScript(ItemRefTooltip, "OnTooltipCleared", function(self)
      clearTooltipState(self)
    end)
    SafeHookScript(ItemRefTooltip, "OnHide", function(self)
      clearTooltipState(self)
    end)

    f:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
    f:RegisterEvent("SKILL_LINES_CHANGED")
  elseif event == "SKILL_LINES_CHANGED" then
    learnedProfessionMask = nil
  elseif event == "UPDATE_MOUSEOVER_UNIT" then
    if not AnyPlayerInfoOn("other") then return end
    local unit = "mouseover"
    if not UnitExists(unit) or not UnitIsPlayer(unit) then return end
    if UnitIsUnit and UnitIsUnit(unit, "player") then return end

    ApplyPlayerInfoToTooltip(GameTooltip, unit)
  end
end)

-- =========================
-- Slash command
-- =========================
SLASH_TOOLTIPEXTRADATA1 = "/ted"
SlashCmdList.TOOLTIPEXTRADATA = function(msg)
  msg = (msg or ""):lower()

  if msg == "on" then
    TooltipExtraDataDB.enabled = true
    print("TooltipExtraData: enabled")

  elseif msg == "off" then
    TooltipExtraDataDB.enabled = false
    print("TooltipExtraData: disabled")

  elseif msg == "stack" then
    TooltipExtraDataDB.modules.stack = not TooltipExtraDataDB.modules.stack
    print("TooltipExtraData: stack = " .. tostring(TooltipExtraDataDB.modules.stack))

  elseif msg == "itemid" then
    TooltipExtraDataDB.modules.itemid = not TooltipExtraDataDB.modules.itemid
    print("TooltipExtraData: itemid = " .. tostring(TooltipExtraDataDB.modules.itemid))

  elseif msg == "spellid" then
    TooltipExtraDataDB.modules.spellid = not TooltipExtraDataDB.modules.spellid
    print("TooltipExtraData: spellid = " .. tostring(TooltipExtraDataDB.modules.spellid))

  elseif msg == "iconid" then
    TooltipExtraDataDB.modules.iconid = not TooltipExtraDataDB.modules.iconid
    print("TooltipExtraData: iconid = " .. tostring(TooltipExtraDataDB.modules.iconid))

  elseif msg == "playerinfo" or msg == "playerself" then
    -- Toggles the three values at once: all off if any is on, all on otherwise.
    local who = msg == "playerself" and "self" or "other"
    local info = TooltipExtraDataDB.playerInfo[who]
    local value = not (info.spec or info.ilvl or info.repair)
    info.spec, info.ilvl, info.repair = value, value, value
    print("TooltipExtraData: " .. msg .. " = " .. tostring(value))

  elseif msg:match("^playerinfo ") or msg:match("^playerself ") then
    local key, field = msg:match("^(%a+)%s+(%a+)%s*$")
    local info = TooltipExtraDataDB.playerInfo[key == "playerself" and "self" or "other"]
    if field and info[field] ~= nil then
      info[field] = not info[field]
      print("TooltipExtraData: " .. key .. " " .. field .. " = " .. tostring(info[field]))
    else
      print("/ted playerinfo | playerself [spec | ilvl | repair]")
    end

  elseif msg == "proficons" then
    TooltipExtraDataDB.modules.proficons = not TooltipExtraDataDB.modules.proficons
    print("TooltipExtraData: proficons = " .. tostring(TooltipExtraDataDB.modules.proficons))

  elseif msg:match("^proficons ") then
    local arg = msg:match("^proficons%s+(.-)%s*$")
    local settings = TooltipExtraDataDB.professionIcons
    local key, value

    if arg == "bottom" or arg == "title" then
      key, value = "position", arg
    elseif arg == "small" or arg == "medium" or arg == "large" then
      key, value = "size", arg
    elseif arg == "all" or arg == "learned" or arg == "manual" then
      key, value = "filter", arg
    end

    if key then
      settings[key] = value
      print("TooltipExtraData: proficons " .. key .. " = " .. value)
    else
      print("/ted proficons bottom | title | small | medium | large | all | learned | manual")
    end

  elseif msg == "changelog" or msg == "news" then
    ShowChangelog()

  elseif msg == "notes" then
    TooltipExtraDataDB.modules.notes = not TooltipExtraDataDB.modules.notes
    print("TooltipExtraData: notes = " .. tostring(TooltipExtraDataDB.modules.notes))

  elseif msg == "notekey" or msg:match("^notekey ") then
    local arg = msg:match("^notekey%s+(.-)%s*$")
    local binding = { ctrl = false, alt = false, shift = false }
    local valid = arg and arg ~= ""
    local buttons = { left = "LeftButton", right = "RightButton", middle = "MiddleButton" }

    if valid then
      for token in arg:gmatch("[^%s%-%+]+") do
        if token == "ctrl" or token == "alt" or token == "shift" then
          binding[token] = true
        elseif buttons[token] and not binding.button then
          binding.button = buttons[token]
        else
          valid = false
        end
      end
    end

    if valid and binding.button and (binding.ctrl or binding.alt or binding.shift) then
      TooltipExtraDataDB.noteBinding = binding
      print("TooltipExtraData: note shortcut = " .. DescribeNoteBinding())
    else
      print("/ted notekey <ctrl|alt|shift>-...-<left|right|middle>  (e.g. ctrl-alt-right; at least one modifier)")
      print("TooltipExtraData: note shortcut = " .. DescribeNoteBinding())
    end

  elseif msg == "color" or msg:match("^color ") then
    local target, hex = msg:match("^color%s+(%S+)%s*(%S*)%s*$")
    local colors = TooltipExtraDataDB.colors

    if target == "reset" then
      for key, value in pairs(defaults.colors) do
        colors[key] = value
      end
      print("TooltipExtraData: colors reset")
    elseif target and defaults.colors[target] and NormalizeHex(hex) then
      colors[target] = NormalizeHex(hex)
      print("TooltipExtraData: " .. target .. " color = |cff" .. colors[target] .. colors[target] .. "|r")
    else
      print("/ted color stack | itemid | spellid | iconid | repair | note <RRGGBB>   or   /ted color reset")
    end

  else
    print("TooltipExtraData commands:")
    print("/ted on | off")
    print("/ted changelog  (show the changelog window)")
    print("/ted stack | itemid | spellid | iconid | proficons | notes  (toggle)")
    print("/ted playerinfo | playerself [spec | ilvl | repair]  (toggle data of other players | yourself)")
    print("/ted proficons bottom | title  (position)")
    print("/ted proficons small | medium | large  (icon size)")
    print("/ted proficons all | learned | manual  (profession filter)")
    print("/ted notekey ctrl-alt-right  (item note shortcut: " .. DescribeNoteBinding() .. " on an item)")
    print("/ted color stack | itemid | spellid | iconid | repair | note <RRGGBB>  (value color), /ted color reset")
  end
end

-- =========================
-- Options panel
-- =========================
local panel = CreateFrame("Frame")
panel.name = "TooltipExtraData"

local function CreateCheck(parent, label, tooltipText, getter, setter)
  local cb = CreateFrame("CheckButton", nil, parent, "ChatConfigCheckButtonTemplate")
  cb.Text:SetText(label)
  if tooltipText then
    cb.tooltip = tooltipText
  end
  -- The template's click area is 145 px wider than the box and would cover the next check in a row.
  cb:SetHitRectInsets(0, -cb.Text:GetStringWidth(), 0, 0)

  function cb:Refresh()
    local ok, val = pcall(getter)
    if ok then
      self:SetChecked(val and true or false)
    else
      self:SetChecked(false)
    end
  end

  cb:SetScript("OnClick", function(self)
    setter(self:GetChecked() and true or false)
    self:Refresh()
  end)

  cb:Refresh()
  return cb
end

-- Opens the Blizzard color picker. Supports the current API (SetupColorPickerAndShow)
-- and the legacy one (func/cancelFunc fields).
local function OpenColorPicker(r, g, b, onChange)
  if not ColorPickerFrame then return end

  local function current()
    return ColorPickerFrame:GetColorRGB()
  end
  local function cancel()
    onChange(r, g, b)
  end

  if ColorPickerFrame.SetupColorPickerAndShow then
    ColorPickerFrame:SetupColorPickerAndShow({
      r = r, g = g, b = b,
      hasOpacity = false,
      swatchFunc = function() onChange(current()) end,
      cancelFunc = cancel,
    })
  else
    ColorPickerFrame:Hide()
    ColorPickerFrame.hasOpacity = false
    ColorPickerFrame.opacityFunc = nil
    ColorPickerFrame.previousValues = { r = r, g = g, b = b }
    ColorPickerFrame.func = function() onChange(current()) end
    ColorPickerFrame.cancelFunc = cancel
    ColorPickerFrame:SetColorRGB(r, g, b)
    ColorPickerFrame:Show()
  end
end

-- Color swatch bound to TooltipExtraDataDB.colors[key]. Left click picks a color, right click resets it.
local function CreateColorSwatch(parent, key, tooltipText)
  local swatch = CreateFrame("Button", nil, parent)
  swatch:SetSize(18, 18)
  swatch:RegisterForClicks("LeftButtonUp", "RightButtonUp")

  local border = swatch:CreateTexture(nil, "BACKGROUND")
  border:SetAllPoints()
  border:SetColorTexture(0.6, 0.6, 0.6, 1)

  local color = swatch:CreateTexture(nil, "ARTWORK")
  color:SetPoint("TOPLEFT", 2, -2)
  color:SetPoint("BOTTOMRIGHT", -2, 2)
  swatch.color = color

  local function setColor(r, g, b)
    TooltipExtraDataDB.colors[key] = RGBToHex(r, g, b)
    swatch:Refresh()
  end

  function swatch:Refresh()
    self.color:SetColorTexture(GetColor(key))
  end

  swatch:SetScript("OnClick", function(_, button)
    if button == "RightButton" then
      TooltipExtraDataDB.colors[key] = defaults.colors[key]
      swatch:Refresh()
      return
    end
    local r, g, b = GetColor(key)
    OpenColorPicker(r, g, b, setColor)
  end)

  swatch:SetScript("OnEnter", function(self)
    border:SetColorTexture(1, 0.82, 0, 1)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(tooltipText or "Color", 1, 1, 1)
    GameTooltip:AddLine("Left click: choose color. Right click: reset.", nil, nil, nil, true)
    GameTooltip:Show()
  end)
  swatch:SetScript("OnLeave", function()
    border:SetColorTexture(0.6, 0.6, 0.6, 1)
    GameTooltip:Hide()
  end)

  swatch:Refresh()
  return swatch
end

-- options: { { value = ..., text = ... }, ... }; buttons are laid out in `columns` columns.
local function CreateRadioGroup(parent, label, options, getter, setter, columns)
  columns = columns or 1
  local columnWidth, rowHeight = 110, 22

  local group = CreateFrame("Frame", nil, parent)
  group.buttons = {}

  local header = group:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  header:SetPoint("TOPLEFT", 0, 0)
  header:SetText(label)

  for i, option in ipairs(options) do
    local column = (i - 1) % columns
    local row = math.floor((i - 1) / columns)

    local rb = CreateFrame("CheckButton", nil, group, "UIRadioButtonTemplate")
    rb:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 4 + column * columnWidth, -6 - row * rowHeight)
    rb.value = option.value

    local text = rb:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    text:SetPoint("LEFT", rb, "RIGHT", 4, 0)
    text:SetText(option.text)

    rb:SetScript("OnClick", function()
      setter(option.value)
      group:Refresh()
    end)

    group.buttons[#group.buttons + 1] = rb
  end

  local rows = math.ceil(#options / columns)
  group:SetSize(columns * columnWidth, 18 + rows * rowHeight)

  function group:Refresh()
    local ok, current = pcall(getter)
    for _, rb in ipairs(self.buttons) do
      rb:SetChecked(ok and rb.value == current)
    end
    if self.OnRefresh then
      self:OnRefresh(ok and current or nil)
    end
  end

  group:Refresh()
  return group
end

panel:SetScript("OnShow", function(self)
  if type(TooltipExtraDataDB) ~= "table" then
    TooltipExtraDataDB = {}
  end
  CopyDefaults(TooltipExtraDataDB, defaults)

  if self._init then
    for _, c in ipairs(self._checks or {}) do
      if c and c.Refresh then
        c:Refresh()
      end
    end
    if self.UpdateContentHeight then
      self.UpdateContentHeight()
    end
    return
  end

  self._init = true
  self._checks = {}

  -- Color swatches line up in one column, clear of the longest checkbox label.
  local SWATCH_OFFSET = 280

  -- All options live in a scrollable content frame so the panel fits any window height.
  local scroll = CreateFrame("ScrollFrame", nil, self, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 0, -4)
  scroll:SetPoint("BOTTOMRIGHT", -28, 4)

  local content = CreateFrame("Frame", nil, scroll)
  content:SetSize(math.max((self:GetWidth() or 0) - 28, 400), 1)
  scroll:SetScrollChild(content)
  scroll:SetScript("OnSizeChanged", function(_, width)
    if width and width > 0 then
      content:SetWidth(width)
    end
  end)

  local title = content:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", 16, -16)
  title:SetText("TooltipExtraData")

  local sub = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
  sub:SetText("Toggle what data is shown in tooltips.")

  local changelogButton = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
  changelogButton:SetSize(130, 22)
  changelogButton:SetPoint("LEFT", title, "RIGHT", 16, 0)
  changelogButton:SetText("Show Changelog")
  changelogButton:SetScript("OnClick", ShowChangelog)

  local enabledCB = CreateCheck(
    content,
    "Enabled",
    "Master enable/disable for the addon.",
    function() return TooltipExtraDataDB.enabled end,
    function(v) TooltipExtraDataDB.enabled = v end
  )
  enabledCB:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -12)
  table.insert(self._checks, enabledCB)

  local stackCB = CreateCheck(
    content,
    "Show Stack",
    "Shows current/max normally, current/max (owned) in bags, and owned/max in AH/Auctionator.",
    function() return TooltipExtraDataDB.modules.stack end,
    function(v) TooltipExtraDataDB.modules.stack = v end
  )
  stackCB:SetPoint("TOPLEFT", enabledCB, "BOTTOMLEFT", 0, -10)
  table.insert(self._checks, stackCB)

  local stackSwatch = CreateColorSwatch(content, "stack", "Stack color")
  stackSwatch:SetPoint("LEFT", stackCB, "LEFT", SWATCH_OFFSET, 0)
  table.insert(self._checks, stackSwatch)

  local itemIdCB = CreateCheck(
    content,
    "Show ItemID",
    "Adds ItemID to item tooltips.",
    function() return TooltipExtraDataDB.modules.itemid end,
    function(v) TooltipExtraDataDB.modules.itemid = v end
  )
  itemIdCB:SetPoint("TOPLEFT", stackCB, "BOTTOMLEFT", 0, -10)
  table.insert(self._checks, itemIdCB)

  local itemidSwatch = CreateColorSwatch(content, "itemid", "ItemID color")
  itemidSwatch:SetPoint("LEFT", itemIdCB, "LEFT", SWATCH_OFFSET, 0)
  table.insert(self._checks, itemidSwatch)

  local spellIdCB = CreateCheck(
    content,
    "Show SpellID",
    "Adds SpellID to spell tooltips.",
    function() return TooltipExtraDataDB.modules.spellid end,
    function(v) TooltipExtraDataDB.modules.spellid = v end
  )
  spellIdCB:SetPoint("TOPLEFT", itemIdCB, "BOTTOMLEFT", 0, -10)
  table.insert(self._checks, spellIdCB)

  local spellidSwatch = CreateColorSwatch(content, "spellid", "SpellID color")
  spellidSwatch:SetPoint("LEFT", spellIdCB, "LEFT", SWATCH_OFFSET, 0)
  table.insert(self._checks, spellidSwatch)

  local iconIdCB = CreateCheck(
    content,
    "Show IconID",
    "Adds IconID (texture FileID) below ItemID/SpellID.",
    function() return TooltipExtraDataDB.modules.iconid end,
    function(v) TooltipExtraDataDB.modules.iconid = v end
  )
  iconIdCB:SetPoint("TOPLEFT", spellIdCB, "BOTTOMLEFT", 0, -10)
  table.insert(self._checks, iconIdCB)

  local iconidSwatch = CreateColorSwatch(content, "iconid", "IconID color")
  iconidSwatch:SetPoint("LEFT", iconIdCB, "LEFT", SWATCH_OFFSET, 0)
  table.insert(self._checks, iconidSwatch)

  -- One row with a check per value. Returns the first check.
  local function CreatePlayerInfoRow(anchor, label, who, tooltipText)
    local header = content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    header:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 2, -12)
    header:SetText(label)

    local first
    for i, option in ipairs({ { "spec", "Spec" }, { "ilvl", "Item Level" }, { "repair", "Repair" } }) do
      local field = option[1]
      local cb = CreateCheck(
        content,
        option[2],
        tooltipText,
        function() return TooltipExtraDataDB.playerInfo[who][field] end,
        function(v) TooltipExtraDataDB.playerInfo[who][field] = v end
      )
      cb:SetPoint("TOPLEFT", header, "BOTTOMLEFT", -2 + (i - 1) * 100, -4)
      table.insert(self._checks, cb)
      first = first or cb
    end
    return first
  end

  local otherCB = CreatePlayerInfoRow(iconIdCB, "Other Players", "other",
    "Shown on the tooltips of other players. Uses inspect data.")

  local repairSwatch = CreateColorSwatch(content, "repair", "Repair color")
  repairSwatch:SetPoint("LEFT", otherCB, "LEFT", SWATCH_OFFSET, 0)
  table.insert(self._checks, repairSwatch)

  local playerSelfCB = CreatePlayerInfoRow(otherCB, "Yourself", "self",
    "Shown on your own player tooltip.")

  -- ---- Profession icons
  local profHeader = content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  profHeader:SetPoint("TOPLEFT", playerSelfCB, "BOTTOMLEFT", 2, -20)
  profHeader:SetText("Profession Icons")

  local profIconsCB = CreateCheck(
    content,
    "Show Profession Icons",
    "Shows the icons of the professions that use the item as a reagent in some recipe.",
    function() return TooltipExtraDataDB.modules.proficons end,
    function(v) TooltipExtraDataDB.modules.proficons = v end
  )
  profIconsCB:SetPoint("TOPLEFT", profHeader, "BOTTOMLEFT", -2, -8)
  table.insert(self._checks, profIconsCB)

  local positionGroup = CreateRadioGroup(
    content,
    "Position",
    {
      { value = "bottom", text = "End of tooltip" },
      { value = "title",  text = "Below item name" },
    },
    function() return TooltipExtraDataDB.professionIcons.position end,
    function(v) TooltipExtraDataDB.professionIcons.position = v end,
    2
  )
  positionGroup:SetPoint("TOPLEFT", profIconsCB, "BOTTOMLEFT", 4, -10)
  table.insert(self._checks, positionGroup)

  local sizeGroup = CreateRadioGroup(
    content,
    "Icon Size",
    {
      { value = "small",  text = "Small" },
      { value = "medium", text = "Medium" },
      { value = "large",  text = "Large" },
    },
    function() return TooltipExtraDataDB.professionIcons.size end,
    function(v) TooltipExtraDataDB.professionIcons.size = v end,
    3
  )
  sizeGroup:SetPoint("TOPLEFT", positionGroup, "BOTTOMLEFT", 0, -10)
  table.insert(self._checks, sizeGroup)

  local filterGroup = CreateRadioGroup(
    content,
    "Professions",
    {
      { value = "all",     text = "All" },
      { value = "learned", text = "Learned only" },
      { value = "manual",  text = "Manual selection" },
    },
    function() return TooltipExtraDataDB.professionIcons.filter end,
    function(v) TooltipExtraDataDB.professionIcons.filter = v end,
    3
  )
  filterGroup:SetPoint("TOPLEFT", sizeGroup, "BOTTOMLEFT", 0, -10)

  -- Only professions that exist in this client. The checks always show which professions the
  -- current filter displays (all, learned or manual); they can only be changed in manual mode.
  local professionChecks = {}
  local lastProfessionCheck = filterGroup
  for i, skillLine in ipairs(GetAvailableProfessions()) do
    local cb = CreateCheck(
      content,
      GetProfessionDisplayName(skillLine),
      nil,
      function()
        local settings = TooltipExtraDataDB.professionIcons
        if settings.filter == "all" then
          return true
        elseif settings.filter == "learned" then
          return HasBit(GetLearnedProfessionMask(), PROFESSION_BITS[skillLine])
        end
        return settings.selected[skillLine]
      end,
      function(v) TooltipExtraDataDB.professionIcons.selected[skillLine] = v end
    )
    local column = (i - 1) % 3
    local row = math.floor((i - 1) / 3)
    cb:SetPoint("TOPLEFT", filterGroup, "BOTTOMLEFT", column * 150, -4 - row * 24)
    professionChecks[#professionChecks + 1] = cb
    if column == 0 then
      lastProfessionCheck = cb
    end
  end

  function filterGroup:OnRefresh(current)
    local manual = current == "manual"
    for _, cb in ipairs(professionChecks) do
      cb:SetEnabled(manual)
      if manual then
        cb.Text:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB())
      else
        cb.Text:SetTextColor(GRAY_FONT_COLOR:GetRGB())
      end
      cb:Refresh()
    end
  end
  filterGroup:Refresh()
  table.insert(self._checks, filterGroup)

  -- ---- Item notes
  local notesHeader = content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  notesHeader:SetPoint("TOPLEFT", lastProfessionCheck, "BOTTOMLEFT", 2, -20)
  notesHeader:SetText("Item Notes")

  local notesCB = CreateCheck(
    content,
    "Show Item Notes",
    "Shows your note at the end of the item tooltip. Use the shortcut below on an item to add, edit or remove its note.",
    function() return TooltipExtraDataDB.modules.notes end,
    function(v) TooltipExtraDataDB.modules.notes = v end
  )
  notesCB:SetPoint("TOPLEFT", notesHeader, "BOTTOMLEFT", -2, -8)
  table.insert(self._checks, notesCB)

  local noteSwatch = CreateColorSwatch(content, "note", "Note color")
  noteSwatch:SetPoint("LEFT", notesCB, "LEFT", SWATCH_OFFSET, 0)
  table.insert(self._checks, noteSwatch)

  local shortcutHeader = content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  shortcutHeader:SetPoint("TOPLEFT", notesCB, "BOTTOMLEFT", 6, -10)
  shortcutHeader:SetText("Note Shortcut")

  local shortcutText = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  shortcutText:SetPoint("LEFT", shortcutHeader, "RIGHT", 10, 0)
  local shortcutLabel = {}
  function shortcutLabel:Refresh()
    shortcutText:SetText(DescribeNoteBinding() .. " on an item")
  end
  shortcutLabel:Refresh()
  table.insert(self._checks, shortcutLabel)

  -- At least one modifier must stay selected, so a plain click never opens the editor.
  local modifierChecks = {}
  for i, key in ipairs(NOTE_MODIFIERS) do
    local cb = CreateCheck(
      content,
      NOTE_MODIFIER_NAMES[key],
      nil,
      function() return TooltipExtraDataDB.noteBinding[key] end,
      function(v)
        local binding = TooltipExtraDataDB.noteBinding
        if not v then
          local others = false
          for _, other in ipairs(NOTE_MODIFIERS) do
            if other ~= key and binding[other] then
              others = true
            end
          end
          if not others then
            print("TooltipExtraData: the note shortcut needs at least one modifier key.")
            return
          end
        end
        binding[key] = v
        shortcutLabel:Refresh()
      end
    )
    cb:SetPoint("TOPLEFT", shortcutHeader, "BOTTOMLEFT", -4 + (i - 1) * 110, -6)
    modifierChecks[i] = cb
    table.insert(self._checks, cb)
  end

  local buttonGroup = CreateRadioGroup(
    content,
    "Mouse Button",
    {
      { value = "LeftButton",   text = "Left" },
      { value = "RightButton",  text = "Right" },
      { value = "MiddleButton", text = "Middle" },
    },
    function() return TooltipExtraDataDB.noteBinding.button end,
    function(v)
      TooltipExtraDataDB.noteBinding.button = v
      shortcutLabel:Refresh()
    end,
    3
  )
  buttonGroup:SetPoint("TOPLEFT", modifierChecks[1], "BOTTOMLEFT", 4, -10)
  table.insert(self._checks, buttonGroup)

  local hint = content:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  hint:SetPoint("TOPLEFT", buttonGroup, "BOTTOMLEFT", -4, -14)
  hint:SetText("Tip: Use /ted for quick toggles. /reload refreshes existing tooltips.")

  -- Size the scroll child to its content once the layout has been resolved.
  local function UpdateContentHeight()
    local top, bottom = content:GetTop(), hint:GetBottom()
    if top and bottom then
      content:SetHeight(top - bottom + 16)
    end
  end
  self.UpdateContentHeight = UpdateContentHeight
  C_Timer.After(0, UpdateContentHeight)
end)

if InterfaceOptions_AddCategory then
  InterfaceOptions_AddCategory(panel)
elseif Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
  local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
  Settings.RegisterAddOnCategory(category)
end
