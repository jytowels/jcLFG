-- 团本开放当天（2026-12-10）的一键自检。
-- 用法：wuxian run --whole "$(cat 插件/_工具/团本开放当天检查.lua)"
-- 目的：把交接文档第三节 4.1「还剩的事」1–3 步一次跑完，输出给人看。
-- 只读，不改任何东西；不需要有搜索结果。
--
-- 接口形状（2026-12-02 在 build 71139 上现读，别照抄旧文档）：
--   C_LFGList.GetAvailableCategories()      -> 一个 table（#N），没有「数量」这个返回值
--   C_LFGList.GetAvailableActivities(catID) -> 一个 table（#N），同上
--   C_LFGList.GetSearchResults()            -> 数量, table   ← 只有这个是「数量 + 表」

local out = {}
local function add(s) out[#out + 1] = s end

-- 1) 分类 114（团队副本）是否进了可用分类 ---------------------------------
local ok, cats = pcall(C_LFGList.GetAvailableCategories)
if not ok then
  add("GetAvailableCategories 调用失败：" .. tostring(cats))
  return table.concat(out, "\n")
end
local has114, list = false, {}
if type(cats) == "table" then
  for i = 1, #cats do
    list[#list + 1] = tostring(cats[i])
    if cats[i] == 114 then has114 = true end
  end
end
add(string.format("【分类】共 %d 个：[%s]", #list, table.concat(list, ",")))
add("【114 团队副本】" .. (has114 and "已出现 ✅" or "还没出现 ❌（服务端未开闸，插件不用改）"))
if not has114 then
  return table.concat(out, "\n")
end

-- 2) 114 下的真实活动（不要用 836/838 那批经典团本 ID 顶替）------------------
local okA, acts = pcall(C_LFGList.GetAvailableActivities, 114)
if not okA or type(acts) ~= "table" then
  add("GetAvailableActivities(114) 调用失败：" .. tostring(acts))
  return table.concat(out, "\n")
end
add(string.format("【114 活动】%d 个", #acts))
for i = 1, #acts do
  local aid = acts[i]
  local okI, t = pcall(C_LFGList.GetActivityInfoTable, aid)
  if okI and type(t) == "table" then
    add(string.format("  id=%s  max=%s  %s", tostring(aid), tostring(t.maxNumPlayers),
      tostring(t.fullName or t.name)))
  else
    add(string.format("  id=%s  取不到活动信息", tostring(aid)))
  end
end

-- 3) 团本进度（GetSearchResultEncounterInfo）能不能用 ----------------------
-- 只有存在搜索结果时才有意义；全拿不到就把「团本进度」这个功能砍掉，别写进文案。
local okR, rcnt, ids = pcall(C_LFGList.GetSearchResults)
if okR and type(rcnt) == "number" and rcnt > 0 and type(ids) == "table" then
  local probe, nilCount = 0, 0
  for i = 1, math.min(#ids, 20) do
    local okE, info = pcall(C_LFGList.GetSearchResultEncounterInfo, ids[i])
    probe = probe + 1
    if not okE or info == nil then nilCount = nilCount + 1 end
  end
  add(string.format("【团本进度】抽 %d 条：%d 条拿不到 encounter 信息%s",
    probe, nilCount, (nilCount == probe) and " → 砍掉「团本进度」功能" or ""))
else
  add("【团本进度】当前没有搜索结果，先搜一次再跑这条")
end

-- 4) 编制表当前用的预案值（开放后按真实编制校正，只改 Data.lua 这一张表）-----
add("【编制预案】10→2/2/6  15→按 20 档  20→2/4/14  25→按 40 档  40→3/7/30")

return table.concat(out, "\n")
