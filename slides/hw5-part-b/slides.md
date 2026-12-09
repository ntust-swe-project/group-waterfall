---
theme: default
layout: center
colorSchema: dark
transition: fade-out
title: HW5 Part B — AI 設計審查（group-waterfall）
info: |
  group-waterfall · Waterfall + AI 組
  HW5 Part B：讓 AI agent 審查 SDS 的設計
fonts:
  sans: DM Sans, Noto Sans TC
  mono: Fira Code
drawings:
  persist: false
mdc: true
routerMode: hash
glowSeed: 229
---

<div translate-x--14>

<h1 text-5xl>讓 AI 審查我們的設計</h1>

HW5 Part B · group-waterfall（Waterfall + AI 組）

</div>

<div absolute bottom-10 right-14 flex items-center gap-2 text-sm opacity-60>
  <div i-carbon:bot />
  <span>AI 是 reviewer，不是 author</span>
</div>

---
class: py-10
glowSeed: 100
---

# 我們交給 AI 什麼

<span>設計來源、審查面向、以及我們刻意不給的東西</span>

<div mt-6 />

<div grid grid-cols-3 gap-3 h-78>

<v-clicks>

<div border="2 solid white/5" rounded-lg overflow-hidden bg="white/5" backdrop-blur-sm h-full>
  <div flex items-center bg="white/10" px-3 py-2 rounded-md>
    <div i-carbon:document text-blue-300 text-sm mr-2 />
    <div font-semibold>設計來源</div>
  </div>
  <div px-4 py-3 flex flex-col gap-3>
    <div><div text-sm font-medium>第 2 章 元件表</div><div text-xs opacity-70>模組清單</div></div>
    <div><div text-sm font-medium>第 3 章 D1～D4</div><div text-xs opacity-70>已做過的設計決定</div></div>
    <div><div text-sm font-medium>4.2 Station、4.3 危機與時間</div><div text-xs opacity-70>Component 2、3 的類別</div></div>
    <div><div text-sm font-medium>兩張類別圖</div><div text-xs opacity-70>class-station-crisis（PR #9）、class-colonist-control</div></div>
  </div>
</div>

<div border="2 solid white/5" rounded-lg overflow-hidden bg="white/5" backdrop-blur-sm h-full>
  <div flex items-center bg="white/10" px-3 py-2 rounded-md>
    <div i-carbon:search text-amber-300 text-sm mr-2 />
    <div font-semibold>審查方式</div>
  </div>
  <div px-4 py-3 flex flex-col gap-3>
    <div><div text-sm font-medium>獨立的 AI agent</div><div text-xs opacity-70>Claude Opus 5.5，只看得到 prompt</div></div>
    <div><div text-sm font-medium>耦合・內聚・資訊隱藏・SOLID</div><div text-xs opacity-70>四個審查面向</div></div>
    <div><div text-sm font-medium>每條建議五個欄位</div><div text-xs opacity-70>元素、原則、為什麼重要、具體改法、回歸測試</div></div>
  </div>
</div>

<div border="2 solid white/5" rounded-lg overflow-hidden bg="white/5" backdrop-blur-sm h-full>
  <div flex items-center bg="white/10" px-3 py-2 rounded-md>
    <div i-carbon:locked text-green-300 text-sm mr-2 />
    <div font-semibold>沒有給的</div>
  </div>
  <div px-4 py-3 flex flex-col gap-3>
    <div><div text-sm font-medium>密碼、API key</div><div text-xs opacity-70>prompt 裡完全沒有</div></div>
    <div><div text-sm font-medium>個人資料</div><div text-xs opacity-70>組員姓名改成「組員 A／B」</div></div>
    <div><div text-sm font-medium>決定權</div><div text-xs opacity-70>收或不收由我們決定</div></div>
  </div>
</div>

</v-clicks>

</div>

<div v-click mt-5 flex justify-center>
  <div border="2 solid white/5" bg="white/5" backdrop-blur-sm rounded-lg px-6 py-3 flex items-center gap-3>
    <div i-carbon:document-attachment text-yellow-300 text-2xl />
    <span>完整 prompt 與 AI 輸出原文：SDS 附錄 B、repo <code>docs/hw5/part-b/</code></span>
  </div>
</div>

---
layout: center
class: text-center
glowSeed: 50
---

# 14 條建議

<div mt-10 flex justify-center gap-6>
  <div v-click border="2 solid green-700" bg="green-800/20" rounded-xl w-44 py-6>
    <div text-6xl font-semibold text-green-300>9</div>
    <div mt-2 opacity-80>接受</div>
  </div>
  <div v-click border="2 solid amber-700" bg="amber-800/20" rounded-xl w-44 py-6>
    <div text-6xl font-semibold text-amber-300>1</div>
    <div mt-2 opacity-80>部分接受</div>
  </div>
  <div v-click border="2 solid red-800" bg="red-800/20" rounded-xl w-44 py-6>
    <div text-6xl font-semibold text-red-300>4</div>
    <div mt-2 opacity-80>拒絕</div>
  </div>
</div>

<div v-click mt-10 text-sm opacity-70 flex flex-col gap-1>
  <div>作業最低要求：≥8 條、≥2 接受、≥2 拒絕、≥1 實作並跑測試 <span text-green-300>→ 全部達到</span></div>
  <div>理由全部對齊第 3 章 D1～D4 · 決定是草案，由組內確認後定稿</div>
</div>

---
class: py-10
glowSeed: 175
---

# 建議一覽（1/2）

<span>耦合與資訊隱藏，集中在 Station 與 Facility</span>

<div mt-5 />

| # | 建議 | 原則 | 決定 |
| --- | --- | --- | --- |
| 1 | 預留物資改用 `SupplyReservation` 物件，每筆只結算一次 | 資訊隱藏、耦合 | <span text-green-300>接受・已實作</span> |
| 2 | Station ↔ TaskDispatcher 雙向依賴 → Station 發 `repair_needed` signal | 耦合、DIP | <span text-green-300>接受</span> |
| 3 | 維修去重需要 Task 狀態 → 移到 `TaskDispatcher.requestRepair()` | 資訊隱藏、內聚 | <span text-green-300>接受</span> |
| 4 | Station 20 個方法 → 拆成 4 個窄介面 | ISP、SRP | <span text-red-300>拒絕</span> |
| 5 | `produce()`／`isAssignable()` 移到 Facility 基底，給預設值 | LSP、OCP | <span text-green-300>接受</span> |
| 6 | `Facility.neighbors()` 需要地圖 → `Station.getNeighbors()` | 耦合、LoD | <span text-green-300>接受</span> |
| 7 | 查詢回傳可改的 Facility → 改回傳唯讀 view | 資訊隱藏 | <span text-red-300>拒絕</span> |

---
class: py-10
glowSeed: 120
---

# 建議一覽（2/2）

<span>危機、時間與殖民者</span>

<div mt-5 />

| # | 建議 | 原則 | 決定 |
| --- | --- | --- | --- |
| 8 | FR-STN-18 單次上限要用 k → 由 Station 統一削減 | 資訊隱藏、內聚 | <span text-red-300>拒絕・交組內與客戶</span> |
| 9 | `Crisis.apply()` → `apply(ctx) -> bool` | DIP、耦合 | <span text-green-300>接受</span> |
| 10 | GameClock → CrisisManager → Wave → GameClock 循環 → 傳 callback | 耦合、DIP | <span text-green-300>接受</span> |
| 11 | GameClock 職責太多 → 抽 `FailureRules`、`GameSession` | SRP、內聚 | <span text-amber-300>部分接受</span> |
| 12 | CrisisManager 拆 `CoefficientPolicy`、`DebugLogSink` | SRP、DIP | <span text-red-300>拒絕・實作時再評估</span> |
| 13 | Colonist 欄位公開、存活人數算三次 → 私有 + `aliveCount()` | 資訊隱藏、內聚 | <span text-green-300>接受・待確認</span> |
| 14 | Task 狀態轉換沒人負責 → Task 持有轉換表 | 內聚、資訊隱藏 | <span text-green-300>接受・待確認</span> |

---
class: py-10
glowSeed: 205
---

# 為什麼接受

<span>三個代表性的例子</span>

<div mt-6 grid grid-cols-3 gap-4>

<v-clicks>

<div border="2 solid green-800" bg="green-800/15" rounded-lg overflow-hidden h-full>
  <div bg="green-800/40" px-4 py-2 flex items-center>
    <div i-carbon:checkmark-outline text-green-300 text-xl mr-2 />
    <span font-bold>#1 預留只結算一次</span>
  </div>
  <div px-4 py-3 text-sm flex flex-col gap-3>
    <div>4.2 的 <code>completeBuild()</code> 會 consume，IF-03 又讓 TaskDispatcher 呼叫 <code>consumeSupply()</code>。</div>
    <div>兩條路都走時，第二次 consume <span text-amber-300>會吃掉別人的進食預留</span>。</div>
    <div text-xs opacity-70>補強 D1，不是推翻 D1</div>
  </div>
</div>

<div border="2 solid green-800" bg="green-800/15" rounded-lg overflow-hidden h-full>
  <div bg="green-800/40" px-4 py-2 flex items-center>
    <div i-carbon:arrow-right text-green-300 text-xl mr-2 />
    <span font-bold>#2 單向依賴</span>
  </div>
  <div px-4 py-3 text-sm flex flex-col gap-3>
    <div>4.2 自己就把 Station ↔ TaskDispatcher 列為已知耦合點。</div>
    <div>改成 signal 後，Station 可以<span text-amber-300>不靠 TaskDispatcher 單獨測</span>，開局也不會有一邊是 null。</div>
  </div>
</div>

<div border="2 solid amber-800" bg="amber-800/15" rounded-lg overflow-hidden h-full>
  <div bg="amber-800/40" px-4 py-2 flex items-center>
    <div i-carbon:split text-amber-300 text-xl mr-2 />
    <span font-bold>#11 只收 FailureRules</span>
  </div>
  <div px-4 py-3 text-sm flex flex-col gap-3>
    <div>25% 剛好不觸發、119 秒不觸發是 FR-CORE-08～10 的驗收重點，<span text-amber-300>純函式才好測</span>。</div>
    <div text-xs opacity-70>不收 GameSession：單一場景的小遊戲，多一個組裝類別換不到新的可測性</div>
  </div>
</div>

</v-clicks>

</div>

---
class: py-10
glowSeed: 33
---

# 為什麼拒絕

<span>理由對齊第 3 章已做過的設計決定</span>

<div mt-6 grid grid-cols-3 gap-4>

<v-clicks>

<div border="2 solid red-800" bg="red-800/15" rounded-lg overflow-hidden h-full>
  <div bg="red-800/40" px-4 py-2 flex items-center>
    <div i-carbon:close-outline text-red-300 text-xl mr-2 />
    <span font-bold>#4、#7 → D1</span>
  </div>
  <div px-4 py-3 text-sm flex flex-col gap-3>
    <div>Station 方法多、有 god class 風險，是 D1 <span text-amber-300>已經接受的取捨</span>：換到物資與損壞只有一個入口。</div>
    <div text-xs opacity-70>兩人的課程專案多 4 個轉手 view 類別，成本大於好處；改由 4.2 介面表與 code review 把關</div>
  </div>
</div>

<div border="2 solid red-800" bg="red-800/15" rounded-lg overflow-hidden h-full>
  <div bg="red-800/40" px-4 py-2 flex items-center>
    <div i-carbon:user text-red-300 text-xl mr-2 />
    <span font-bold>#8 → D4 由人決定</span>
  </div>
  <div px-4 py-3 text-sm flex flex-col gap-3>
    <div>超過單次上限要平均分攤、先削相鄰設施、還是不讓危機抽到這麼大，<span text-amber-300>會改變危機的手感</span>。</div>
    <div text-xs opacity-70>依第 3 章不交給 AI。「k 改了上限要跟著改」這點正確，記為待組內與客戶討論</div>
  </div>
</div>

<div border="2 solid red-800" bg="red-800/15" rounded-lg overflow-hidden h-full>
  <div bg="red-800/40" px-4 py-2 flex items-center>
    <div i-carbon:time text-red-300 text-xl mr-2 />
    <span font-bold>#12 → YAGNI</span>
  </div>
  <div px-4 py-3 text-sm flex flex-col gap-3>
    <div>4.3 已決定 rawTarget 公式<span text-amber-300>留到實作時依試玩決定</span>（NFR-10）。</div>
    <div text-xs opacity-70>現在替還沒定的公式設計介面太早；公式變複雜時再拆</div>
  </div>
</div>

</v-clicks>

</div>

---
class: py-10
glowSeed: 88
---

# 實作 #1：SupplyReservation

<span>「只結算一次」的檢查收進 SupplyStock，不變量只在一處維護</span>

<div mt-5 bg="white/5" backdrop-blur-sm border="1 white/10" rounded-lg>

```gdscript
# Station 對外的介面（D1：仍是唯一入口）
func reserveSupply(amount: int) -> SupplyReservation   # 不夠時回傳 null
func consumeSupply(res: SupplyReservation) -> bool     # 已結算過 → false
func releaseSupply(res: SupplyReservation) -> bool     # 已結算過 → false
func getSupply() -> Dictionary                         # {total, reserved, available}
```

</div>

<div mt-5 grid grid-cols-3 gap-3 text-sm>
  <div v-click border="2 solid white/5" bg="white/5" rounded-lg px-4 py-3 flex items-start gap-2>
    <div i-carbon:tag text-blue-300 text-lg mt-0.5 />
    <div><div font-medium>SupplyReservation</div><div text-xs opacity-70>記住自己是否已結算</div></div>
  </div>
  <div v-click border="2 solid white/5" bg="white/5" rounded-lg px-4 py-3 flex items-start gap-2>
    <div i-carbon:data-base text-blue-300 text-lg mt-0.5 />
    <div><div font-medium>SupplyStock</div><div text-xs opacity-70>拒絕 null 與已結算的預留</div></div>
  </div>
  <div v-click border="2 solid white/5" bg="white/5" rounded-lg px-4 py-3 flex items-start gap-2>
    <div i-carbon:security text-blue-300 text-lg mt-0.5 />
    <div><div font-medium>呼叫端</div><div text-xs opacity-70>不能再用數量去扣別人的預留</div></div>
  </div>
</div>

---
class: py-10
glowSeed: 140
---

# CI/CD 結果

<span>每次 push 與 PR 都在 GitHub Actions 上自動跑單元測試</span>

<div mt-6 flex items-center justify-center gap-3 text-sm>
  <div v-click flex items-center gap-2 border="2 solid white/5" bg="white/5" rounded-lg px-4 py-2>
    <div i-carbon:branch text-blue-300 text-lg /><span>push／PR 到 main</span>
  </div>
  <div v-after i-carbon:arrow-right opacity-50 />
  <div v-after flex items-center gap-2 border="2 solid white/5" bg="white/5" rounded-lg px-4 py-2>
    <div i-carbon:container-software text-blue-300 text-lg /><span>Godot 4.7.2 headless</span>
  </div>
  <div v-after i-carbon:arrow-right opacity-50 />
  <div v-after flex items-center gap-2 border="2 solid white/5" bg="white/5" rounded-lg px-4 py-2>
    <div i-carbon:test-tool text-blue-300 text-lg /><span>gdUnit4 6.2.2</span>
  </div>
  <div v-after i-carbon:arrow-right opacity-50 />
  <div v-after flex items-center gap-2 border="2 solid white/5" bg="white/5" rounded-lg px-4 py-2>
    <div i-carbon:task text-blue-300 text-lg /><span>Run GdUnit4 Tests</span>
  </div>
</div>

<div mt-6 grid grid-cols-2 gap-6>
  <div v-click border="2 solid white/5" bg="white/5" rounded-lg overflow-hidden>
    <div bg="white/10" px-4 py-2 flex items-center>
      <div i-carbon:list-checked text-blue-300 text-xl mr-2 />
      <span font-bold>CI 跑的測試</span>
    </div>
    <div px-4 py-3 font-mono text-xs flex flex-col gap-1>
      <div>test_reservation_cannot_be_settled_twice</div>
      <div>test_released_reservation_cannot_be_consumed</div>
      <div>test_reserve_more_than_available_returns_null</div>
      <div>test_consume_lowers_total_and_reserved</div>
    </div>
  </div>
  <div v-click border="2 solid white/5" bg="white/5" rounded-lg overflow-hidden>
    <div bg="white/10" px-4 py-2 flex items-center>
      <div i-carbon:warning-alt text-amber-300 text-xl mr-2 />
      <span font-bold>測試真的抓得到錯嗎？</span>
    </div>
    <div px-4 py-3 text-sm flex flex-col gap-2>
      <div>把「只結算一次」的檢查拿掉再跑一次</div>
      <div><span text-red-300 font-semibold>2 個測試失敗</span><span opacity-70>：Expecting 'false' but is 'true'</span></div>
      <div text-xs opacity-60>先讓測試在舊設計上失敗，才相信它守得住規則</div>
    </div>
  </div>
</div>

<div mt-4 text-xs opacity-60 text-center>.github/workflows/tests.yml · godot-gdunit-labs/gdUnit4-action</div>

---
class: py-10
glowSeed: 61
---

# 對 SDS 的影響

<span>哪些章節要回頭更新</span>

<div mt-6 flex flex-col gap-3>
  <div v-click flex items-center gap-4 border="2 solid white/5" bg="white/5" rounded-lg px-5 py-3>
    <div i-carbon:edit text-blue-300 text-2xl />
    <div><span font-semibold>第 3 章 D1</span><span opacity-70 text-sm ml-3><code>reserveSupply()</code> 回傳 SupplyReservation（#1）、改發 <code>repair_needed</code>（#2）；決定本身不變</span></div>
  </div>
  <div v-click flex items-center gap-4 border="2 solid white/5" bg="white/5" rounded-lg px-5 py-3>
    <div i-carbon:edit text-blue-300 text-2xl />
    <div><span font-semibold>第 3 章 D2</span><span opacity-70 text-sm ml-3>取捨欄「只在部分子類別」在 #5 後不再成立，要改寫</span></div>
  </div>
  <div v-click flex items-center gap-4 border="2 solid white/5" bg="white/5" rounded-lg px-5 py-3>
    <div i-carbon:flow text-blue-300 text-2xl />
    <div><span font-semibold>4.2／4.3 與類別圖</span><span opacity-70 text-sm ml-3>#1、#2、#3、#5、#6、#9、#10 會改到方法簽名與關聯</span></div>
  </div>
  <div v-click flex items-center gap-4 border="2 solid white/5" bg="white/5" rounded-lg px-5 py-3>
    <div i-carbon:user-multiple text-amber-300 text-2xl />
    <div><span font-semibold>4.1 Component 1</span><span opacity-70 text-sm ml-3>#13、#14 由負責人確認後一起寫入</span></div>
  </div>
  <div v-click flex items-center gap-4 border="2 solid white/5" bg="white/5" rounded-lg px-5 py-3>
    <div i-carbon:package text-green-300 text-2xl />
    <div><span font-semibold>第 5 章 SOUP</span><span opacity-70 text-sm ml-3>gdUnit4 6.2.2 · MikeSchulze/gdUnit4 · MIT</span></div>
  </div>
</div>

---
class: py-10
glowSeed: 229
---

# 心得

<span>AI 找問題，人做決定</span>

<div mt-6 grid grid-cols-2 gap-6>
  <div v-click border="2 solid white/5" bg="white/5" rounded-lg overflow-hidden>
    <div bg="white/10" px-4 py-2 flex items-center>
      <div i-carbon:thumbs-up text-green-300 text-xl mr-2 />
      <span font-bold>AI 做得好的</span>
    </div>
    <div px-4 py-3 flex flex-col gap-3 text-sm>
      <div>抓到跨章節的不一致<div text-xs opacity-60>4.2 與 IF-03 兩條 consume 路徑</div></div>
      <div>找出類別圖沒畫的循環依賴<div text-xs opacity-60>#10 GameClock ↔ Wave</div></div>
      <div>每條都附上可以直接寫的回歸測試</div>
    </div>
  </div>
  <div v-click border="2 solid white/5" bg="white/5" rounded-lg overflow-hidden>
    <div bg="white/10" px-4 py-2 flex items-center>
      <div i-carbon:user-admin text-amber-300 text-xl mr-2 />
      <span font-bold>我們要把關的</span>
    </div>
    <div px-4 py-3 flex flex-col gap-3 text-sm>
      <div>AI 不知道 D1 是刻意的取捨<div text-xs opacity-60>會一直建議拆 Station</div></div>
      <div>遊戲手感的決定不交給 AI<div text-xs opacity-60>D4 即使 AI 說得有理也一樣</div></div>
      <div>先讓測試在舊設計上失敗，才相信它</div>
    </div>
  </div>
</div>

---
layout: center
class: text-center
glowSeed: 229
---

# 謝謝

<div mt-4 opacity-60 text-sm>
完整紀錄：SDS 附錄 A（審查紀錄）· 附錄 B（prompt 與輸出）
</div>
