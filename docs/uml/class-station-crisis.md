# 太空站與危機類別圖

- **負責人**：施家瑋（A）
- **依據**：SRS v1.0 §3.1 `FR-CORE-01`～`15`、§3.2 `FR-STN-01`～`24`、D-STN-1～4、§3.3 `FR-CRI-01`～`14`、§4.2 `IF-03`、`IF-05`～`IF-08`、`NFR-08`、`NFR-09`
- `Colonist`、`TaskDispatcher`、`Task`、`GameSession` 由張晏碩負責（`class-colonist-control.md`），本圖只畫名稱與關聯。
- **版本**：uml-v1.2（2026-12-23），依期末實作更新（PR #21、#22、#25、#26、#29、#36）

```mermaid
classDiagram
    direction TB

    class GameClock {
        -int day
        -float secondsInDay
        -GameState state
        -FailReason failReason
        -float commDownSeconds
        -Settlement settlement
        +startNewGame(seed, config)
        +setColonists(list)
        +tick(delta)
        +checkFailure() bool
        +endGame(state, reason)
        +aliveCount() int
    }
    class GameSession {
        -Dictionary names
    }
    class ColonistNames {
        <<static>>
        +pick(count, seed)$ List~string~
    }
    class GameState {
        <<enumeration>>
        PLAYING
        WON
        LOST
    }
    class FailReason {
        <<enumeration>>
        STATION_DESTROYED
        CONTACT_LOST
        ALL_COLONISTS_DEAD
    }
    class Settlement {
        -int dayReached
        -int daysSurvived
        -int builtCount
        -int autoCount
        -float integrity
        -int aliveColonists
        +fromGame(clock)$ Settlement
        +computeScore() int
    }
    class GameConfig {
        -float dayLengthSeconds
        -int lastDay
        -int startSupply
        -int paybackDays
        -float integrityLossPerDamage
        -float maxDropPerEvent
        -float minCoefficient
        -float maxCoefficient
        +fromFile(path)$ GameConfig
        +fromDict(values)$ GameConfig
    }

    class Station {
        +Vector2i QUARTERS$
        -float integrity
        +computeIntegrity() float
        +getDamagedFacilities() List~Facility~
        +isCommDown() bool
        +canBuild(spec) bool
        +requestBuild(spec, position) Facility
        +completeBuild(facility)
        +cancelBuild(facility)
        +placeBuilt(spec, position) Facility
        +getFacilityAt(position) Facility
        +completeRepair(facility)
        +assignOperator(facility, colonist) bool
        +releaseOperator(facility)
        +reserveSupply(amount) SupplyReservation
        +releaseSupply(reservation) bool
        +consumeSupply(reservation) bool
        +getSupply() Dictionary
        +collectProduction() int
        +getWaste() int
        +wasteHits() int
        +applyWasteDamage()
        +getAutoCount() int
        +getBuiltFacilities() List~Facility~
        +getOperatingFacilities() List~Facility~
        +getCommFacilities() List~Facility~
        +damageFacilities(damages) int
        +onFacilityDamaged(facility)
        +dailyDecay()
        +signal repair_needed(facility)
    }
    class SupplyStock {
        -int total
        -int reserved
        +available() int
        +add(amount)
        +reserve(amount) SupplyReservation
        +release(reservation) bool
        +consume(reservation) bool
    }
    class SupplyReservation {
        -int amount
        -bool settled
        +isSettled() bool
    }
    class FacilitySpec {
        -string name
        -FacilityCategory category
        -int buildCost
        -int outputPerDay
    }
    class FacilityCatalog {
        <<static>>
        +all(config)$ List~FacilitySpec~
        +get_spec(name, config)$ FacilitySpec
    }
    class FacilityCategory {
        <<enumeration>>
        MANUAL_PRODUCTION
        AUTO_PRODUCTION
        FUNCTION
    }
    class Facility {
        <<abstract>>
        -Vector2i position
        -bool built
        -int damage
        +isOperating() bool
        +takeDamage(amount)
        +repair()
        +neighbors() List~Facility~
        +produce() int
    }
    class ManualFacility {
        -Colonist operator
        +isAssignable() bool
        +produce() int
    }
    class AutoFacility
    class FunctionFacility {
        +produce() int
    }

    class CrisisManager {
        -int seed
        -float coefficient
        -float intensity
        -Wave currentWave
        -List~Wave~ history
        -Callable stopCheck
        +baseIntensity(day) float
        +onNewDay(day)
        +tick(secondsInDay)
        +onDayEnd(day)
        +scheduleWave(day) Wave
        +pickCrisis() Crisis
        +allCrisisTypes()$ List~Crisis~
        +currentMetrics() DevelopmentMetrics
        +evaluateDevelopment(metrics)
        +writeDebugLog(day)
    }
    class CrisisRandom {
        -RandomNumberGenerator rng
        +nextFloat() float
        +nextIndex(size) int
    }
    class CrisisContext {
        -RandomNumberGenerator rng
        -List targets
        -List~Colonist~ colonists
        -Station station
    }
    class CrisisCategory {
        <<enumeration>>
        EXTERNAL
        INTERNAL
        HUMAN
    }
    class DevelopmentMetrics {
        -int supply
        -float integrity
        -int autoCount
        -int aliveColonists
    }
    class Wave {
        -int day
        -float triggerSecond
        -bool triggered
        -int appliedCount
        +trigger(ctx, shouldStop) int
    }
    class Crisis {
        <<abstract>>
        -int severity
        -CrisisCategory category
        +apply(ctx) bool
        +pickFrom(candidates, rng)$ Variant
    }
    class MeteorStrike {
        -Facility target
    }
    class CommInterference {
        -Facility target
    }
    class EquipmentFailure {
        -Facility target
    }
    class SolarStorm {
        -List~Facility~ targets
    }
    class ColonistDeterioration {
        -int level
        -float durationSeconds
        -Colonist target
    }

    class Colonist
    class ColonistRoster {
        <<static>>
        +alive(colonists)$ List~Colonist~
        +aliveCount(colonists)$ int
    }
    class TaskDispatcher
    class Task

    GameSession --> GameClock : 開局時建立並 startNewGame()；每次 step() 呼叫 tick()
    GameSession --> TaskDispatcher
    GameSession ..> ColonistNames : 開局時抽名字（UI-13）
    GameClock --> GameState
    GameClock --> FailReason
    GameClock ..> Settlement : 遊戲結束時建立
    GameClock --> Station : 開局時建立；換日時 collectProduction()、dailyDecay()、applyWasteDamage()；讀取完整度、通訊中斷（IF-08）
    GameClock --> CrisisManager : 開局時建立；onNewDay()、tick()、onDayEnd()、writeDebugLog()
    GameClock ..> ColonistRoster : 讀取存活人數（IF-08）
    GameClock ..> FacilityCatalog : 取得開局設施的規格
    GameClock --> GameConfig : 開局時讀取，交給 Station、CrisisManager、FacilityCatalog、Settlement
    ColonistRoster ..> Colonist : isAlive

    Station "1" *-- "1" SupplyStock
    SupplyStock ..> SupplyReservation : 建立、每筆只結算一次
    Station "1" --> "*" SupplyReservation : 保管未建成設施的建造預留
    Station "1" *-- "*" Facility
    Facility --> FacilitySpec
    FacilitySpec --> FacilityCategory
    FacilityCatalog ..> FacilitySpec : 建立
    Facility <|-- ManualFacility
    Facility <|-- AutoFacility
    Facility <|-- FunctionFacility
    ManualFacility "0..1" --> "0..1" Colonist : 操作者
    TaskDispatcher ..> Station : 進食物資、建造／維修完成、取消建造、指派操作者；連接 repair_needed（IF-03）
    TaskDispatcher ..> Task

    CrisisManager "1" *-- "*" Wave
    CrisisManager ..> DevelopmentMetrics : 每天結束時評估（IF-08）
    CrisisManager ..> Station : 讀取物資、完整度、自動化設施數（IF-08）
    CrisisManager ..> ColonistRoster : 讀取存活人數（IF-08）
    CrisisManager "1" *-- "1" CrisisRandom : 以 seed 建立
    CrisisManager ..> CrisisContext : 觸發波次時建立
    Wave "1" *-- "1..*" Crisis
    Crisis ..> CrisisContext : apply(ctx)
    Crisis --> CrisisCategory
    Crisis <|-- MeteorStrike
    Crisis <|-- CommInterference
    Crisis <|-- EquipmentFailure
    Crisis <|-- ColonistDeterioration
    Crisis <|-- SolarStorm
    MeteorStrike ..> Station : 1 個已建成設施和相鄰設施受損
    CommInterference ..> Station : 1 座通訊設施受損
    EquipmentFailure ..> Station : 1 個運作中的設施受損
    SolarStorm ..> Station : 所有運作中、不需操作的設施受損
    ColonistDeterioration ..> ColonistRoster : 取得存活的殖民者
    ColonistDeterioration ..> Colonist : 等級 L、30 秒（IF-07）
```

## 設計說明

只寫 SRS 沒有規定、畫圖時才決定的事：

- **設施的分類用繼承表示**：`ManualFacility`、`AutoFacility`、`FunctionFacility` 對應 D-STN-1 的人工生產、自動化生產、功能設施。只有 `ManualFacility` 有 `operator` 和 `isAssignable()`，對應 `IF-03` 的「可指派狀態只有人工生產設施有」。人工農田和自動化農田是同一種產出、不同類別的兩個 `FacilitySpec`。**類別以 `spec.category` 為準**（HW5 SDS 決定）：`Station.requestBuild()` 依 `spec.category` 建立對應的子類別，只在建立時判斷一次，所以兩者一定一致；新增設施時只要在 `FacilityCatalog` 加一筆規格並指定類別，不用改 `Station`。
- **設施規格與設施分開**：`FacilitySpec` 記名稱、類別、建造成本、每天產出，對應 `NFR-07` 數值要集中在設定檔、不改程式碼就能調整。4 種設施的規格由 `FacilityCatalog` 依 `GameConfig` 建立：人工農田成本 4、自動化農田 8、通訊設施 6、回收站 6；每日產出 = 無條件進位（成本 ÷ 回本天數 10），通訊設施為 0（`FR-STN-08`、`10`、`11`）。設施的名稱與類別寫在 `FacilityCatalog`，不在設定檔。
- **數值集中在 `GameConfig`**（2026-12-19 決定）：`GameConfig.fromFile()` 讀 `res://config/game_config.json`；檔案不存在或不是 JSON 物件時全部用預設值，未知欄位發警告後略過。圖上只列一部分欄位，也只畫 `GameClock` 的關聯；`Station`、`CrisisManager`、`FacilityCatalog`、`Settlement` 都用同一份 `GameConfig`。殖民者與分派器的數值目前仍是各類別的常數，還沒搬進 `GameConfig`。
- **地圖與開局**（2026-12-18 決定）：地圖 8×8（`Station.MAP_SIZE`），相鄰指上下左右 4 格。`GameClock.startNewGame()` 建立 `Station` 與 `CrisisManager`，並用 `placeBuilt()` 在 (2, 3) 放人工農田、(5, 4) 放通訊設施；`placeBuilt()` 不花物資，只給開局與測試用（`FR-STN-19`、`21`）。
- **每日產出由 `Station.collectProduction()` 收**（2026-12-20 補，PR #26）：換日時 `GameClock` 先呼叫它，把每座已建成設施的 `produce()` 加進物資，再呼叫 `dailyDecay()`，所以當天還在運作的設施，即使當晚因連鎖損壞停止，也算得到當天的產出（`FR-STN-09`、`15`）。`Facility.produce()` 在運作中回傳 `outputPerDay`；`ManualFacility` 另外要有操作者，`FunctionFacility` 固定為 0（`FR-STN-06`、`07`）。
- **`canBuild(spec)`**：可用物資是否夠付建造成本，給建造按鈕判斷能不能按（`FR-STN-03`）；`requestBuild()` 也用它檢查。
- **物資庫存只有一份**：`SupplyStock` 屬於 `Station`。建造和進食的預留、釋放、扣除都經過 `Station`，再由 `Station` 轉給 `SupplyStock` 的 `reserve()`、`release()`、`consume()`：進食由 `TaskDispatcher` 透過 `IF-03` 呼叫 `reserveSupply()`、`consumeSupply()`、`releaseSupply()`；建造的預留由 `requestBuild()` 在 `Station` 內部處理（見下一條）；其他類別不直接呼叫 `SupplyStock`（資訊隱藏）。`Station` 是物資的唯一管理邊界，和張晏碩的 `seq-command.md` 一致（`FR-STN-22`、`FR-STN-24`、`FR-COL-26`、`FR-COL-27`）。`getSupply()` 回傳總量 F、已預留 R、可用 A；`available()` 回傳 `total - reserved`。**預留用 `SupplyReservation` 物件表示**（HW5 SDS 附錄 A 第 1 條，已實作，PR #10）：`reserve()` 回傳一筆預留（不足時回傳 `null`），`consume()`／`release()` 收這筆預留，收到 `null` 或已結算的預留時不更動庫存並回傳 `false`；「每筆只結算一次」由 `SupplyStock` 自己檢查，不靠呼叫端。
- **建造的生命週期**（HW5 SDS 決定，呼叫端依實作更新）：呼叫端（之後的使用者介面，目前只有測試）呼叫 `requestBuild()` 後，`Station` 先檢查位置，再預留建造成本並自己保管這筆預留（不交給 `TaskDispatcher`）；預留成功後，`Station` 立即在該格建立 `built = false` 的設施，佔住該格，並把它回傳給呼叫端，由呼叫端以 `TaskDispatcher.submitPlayerTask()` 建立 BUILD 工作（附錄 A 第 2 條）；`TaskDispatcher` 自己不呼叫 `requestBuild()`；建造完成時 `TaskDispatcher` 呼叫 `completeBuild()`，由 `Station` 以它保管的預留 `consume()` 並設 `built = true`；取消時呼叫 `cancelBuild()`，由 `Station` 以同一筆預留 `release()` 並移除該設施。建造預留只經這兩個方法結算，`TaskDispatcher` 不另外呼叫 `consumeSupply()`。完整度、`neighbors()`、自動化設施數都只看已建成設施。位置超出地圖、該格已有設施或物資不足時，`requestBuild()` 回傳 `null`，不預留物資，呼叫端也不建立工作。
- **`Station` 不依賴 `TaskDispatcher`**（HW5 SDS 附錄 A 第 2 條）：`Station` 不持有 `TaskDispatcher` 的參照。建造由 `requestBuild()` 回傳設施，呼叫端再請 `TaskDispatcher` 建立工作；設施受損時 `Station` 發出 `repair_needed(facility)` signal，開局時由 `TaskDispatcher` 連到 `requestRepair(facility)`。`TaskDispatcher` 回報結果、提出物資請求、指派操作者（`assignOperator()`／`releaseOperator()`），依賴只有 `TaskDispatcher` → `Station` 一個方向，所以 `dailyDecay()`、`damageFacilities()` 可以不靠 `TaskDispatcher` 單獨測試。
- **同一名殖民者的危機效果不疊加**（SRS 沒有規定，PR #7 決定）：殖民者在前一次「殖民者狀態惡化」的 30 秒還沒結束時又被選中，以新事件**覆蓋**舊事件：等級取兩次中較高者，持續時間從新事件開始重新計時 30 秒。理由是疊加會讓 D 在短時間內翻倍，可能一次致命，違背客戶「不會因為單一事件而直接失敗」（訪談 #1 A-Q7）。`Colonist.receiveCrisis()` 依此處理。
- **完整度的公式**（`Station.computeIntegrity()`，`FR-STN-12`、`13` 規定在設計階段決定）：

  > 完整度 = max(0, 100 − 0.2 × 所有設施損壞程度的總和)

  - **為什麼用加總，不用平均**：SRS 3.2 要求「多蓋設施本身不能讓完整度上升」。用平均時，多蓋幾座沒受損的便宜設施就會把平均拉低，玩家可以靠灌設施數避免輸；用加總，損壞的嚴重程度不受設施數量影響，只能靠維修來救，符合客戶要的「連鎖崩壞」（訪談 #1 A-Q7）。取捨是：完整度量的是「總共壞了多少」，不是「還剩幾成是好的」，大太空站和小太空站都是壞到相同程度就輸。
  - **數值檢查**：1 座設施全毀扣 20 個百分點；約 4 座全毀（損壞總和 ≥ 376）時完整度低於 25%，觸發失敗（`FR-CORE-08`），和 SRS 3.1 說明「至少要 4 次事件」一致。係數 0.2 放在設定檔，依試玩調整（`NFR-07`）。
  - **對危機的限制**：`FR-STN-18` 規定單一事件直接造成的完整度下降不超過 20 個百分點，換算後，**一次事件對所有設施（含隕石波及的相鄰設施）造成的損壞加總，不能超過 100 個百分點**。由 `Station.damageFacilities()` 統一處理（2026-12-19 決定，HW5 SDS 附錄 A 第 8 條）：要求的總和超過上限（`maxDropPerEvent` ÷ 係數，預設 100）時，各設施依比例縮小並無條件捨去，少掉的點數依最大餘數各補 1，總和剛好等於上限；回傳實際增加的損壞。`dailyDecay()` 不是危機事件，不受這個上限限制。
- **連鎖損壞由 `Station.dailyDecay()` 處理**：每天換日時，對每個受損設施 +10 個百分點；損壞達 50% 以上的設施，再讓 `neighbors()` 各 +5 個百分點（`FR-STN-17`）。**判斷都用當天開始時的損壞程度 d₀**（HW5 SDS 決定），不用計算途中的值，所以結果不受處理順序影響，也符合 `FR-STN-17` 的驗收條件「損壞 40% 時相鄰設施不受影響」。同時鄰接多座 d₀ ≥ 50 的設施時 +5 疊加；`damage` 上限 100。**`FR-STN-17` 的「受損但未維修」指「還沒修好」（d₀ > 0）**，已經有人在修的設施，在修好前照樣每天 +10（PR #21 審查時兩人確認）。依據：STS `TC-STN-13` 步驟 2 是「已有維修工作時換日兩次，損壞照樣上升」；`FR-STN-23` 規定損壞連續上升時只有 1 項維修工作，表示維修期間損壞會繼續上升；而且 `Station` 不依賴 `TaskDispatcher`（下方「`Station` 不依賴 `TaskDispatcher`」一條），不知道設施有沒有人在修。
- **維修工作不重複**（HW5 SDS 附錄 A 第 3 條）：`Station.onFacilityDamaged()` 只發出 `repair_needed(facility)`；`TaskDispatcher.requestRepair()` 只在該設施還沒有有效（未完成且未取消）的 REPAIR 工作時才建立一項（`FR-STN-23`）。去重要看 `Task` 的狀態，所以放在管理 `Task` 的 `TaskDispatcher`。維修完成時 `TaskDispatcher` 呼叫 `Station.completeRepair()`，由 `Station` 呼叫 `facility.repair()` 並重算完整度。
- **危機經 `Station` 讓設施受損**（HW5 SDS 決定）：設施類危機先向 `Station` 取得候選設施（隕石撞擊用 `getBuiltFacilities()`、通訊干擾用 `getCommFacilities()`、設備故障用 `getOperatingFacilities()`），用 `CrisisContext.rng` 挑目標（`Crisis.pickFrom()`，`NFR-08`），再呼叫 `Station.damageFacilities()`；隕石撞擊的相鄰設施由目標的 `neighbors()` 取得：相鄰設施平分嚴重度的一半，其餘（含餘數）給目標；沒有相鄰設施時全部給目標。`damageFacilities()` 一次處理一個事件的所有損壞，只重算一次完整度，再為受損設施呼叫 `onFacilityDamaged()`。危機不直接呼叫 `Facility.takeDamage()`。
- **沒有目標時改抽其他危機**（HW5 SDS 決定）：設施類危機找不到符合條件的設施時（例如沒有運作中的設施），`apply()` 回傳 `false`，`Wave` 依 `CrisisManager.allCrisisTypes()` 的固定順序（隕石撞擊、通訊干擾、設備故障、殖民者狀態惡化）換成第一種有目標的危機，嚴重度沿用（換成殖民者狀態惡化時，等級限制在 1～3）。地圖上一定有已建成設施與通訊設施（`FR-STN-19`、`21`），所以每天至少 1 個事件（`FR-CRI-01`）一定做得到。沒有存活殖民者時遊戲已經失敗（`FR-CORE-10`），不會再觸發危機。
- **`Wave` 由 `CrisisManager` 擁有**：`GameClock` 只呼叫 `CrisisManager` 的 `onNewDay()`（排程當日波次）、`tick()`（到觸發秒數時呼叫 `wave.trigger()`）、`onDayEnd()`（先寫當天的除錯紀錄，再收集發展指標、更新隔天的係數），不直接操作 `Wave`，和 `seq-crisis.md` 一致。
- **失敗判定集中在 `GameClock.checkFailure()`**：每次 `tick()`、每個危機事件後與換日損壞後都檢查完整度 < 25%、通訊中斷累計 120 秒、殖民者全滅三個條件（`FR-CORE-08`～`10`）。同時成立時依這個順序取第一個當失敗原因。`commDownSeconds` 在任一座通訊設施修好時歸零。開局時 `GameClock` 把 `checkFailure` 交給 `CrisisManager.stopCheck`，`Wave.trigger()` 每個事件後呼叫，回傳 `true` 就停止，所以 `CrisisManager` 不用依賴 `GameClock`（HW5 SDS 附錄 A 第 10 條）。
- **危機的亂數由 `CrisisManager.seed` 決定**，同一個種子、同樣的操作會得到同樣的危機序列（`NFR-08`）。亂數都經過 `CrisisRandom`：Godot 不允許腳本覆寫原生 `RandomNumberGenerator` 的方法，所以包一層，讓測試可以換成固定值；`writeDebugLog()` 只寫到紀錄檔，不顯示在畫面上（`NFR-09`、`FR-CRI-14`）。
- **波次的組成**（2026-12-19 決定，數值依試玩調整，`NFR-10`）：基準強度第 1 天 20，每天線性增加，第 30 天 100；當天強度 = 基準強度 × 係數。`scheduleWave()` 依序抽危機，直到嚴重度總和達到當天強度，至少 1 個、最多 3 個，所以總和不一定剛好等於當天強度。設施類事件的嚴重度是它要求的損壞總量，等於剩餘強度無條件進位，限制在 1～100（`FR-STN-18`）；`ColonistDeterioration` 的嚴重度就是 `level`，隨機 1～3（`FR-CRI-09`）。
- **調整係數的公式**（`evaluateDevelopment()`，2026-12-19 決定）：4 項指標各換算成 0～1 分後取平均 s：物資 0→20、完整度 25→100、自動化設施 0→3、存活人數 1→3。目標係數 = 0.7 + 0.6 × s，再限制每天最多變 0.1（`FR-CRI-10`～`13`）。
- **殖民者狀態只用存活人數代表**（HW5 SDS 決定）：`DevelopmentMetrics` 只有 `aliveColonists`，由 `ColonistRoster.aliveCount()` 依各 `Colonist` 的 `isAlive` 計算（崩潰的殖民者也算存活），`GameClock`、`CrisisManager`、`ColonistDeterioration` 共用（PR #29 重構）；`FR-CRI-11`「至少考慮殖民者狀態」以存活人數滿足。代價是這項指標只在有人死亡時才變。
- **`GameClock` 不推進殖民者**（2026-12-19 決定）：`GameClock.tick()` 只處理時間、危機、換日與勝敗；`Colonist.updateVitals()` 和工作分派由主迴圈 `GameSession.step()` 呼叫（PR #36）：每一步先呼叫 `GameClock.tick()`，遊戲沒有結束才推進殖民者與工作，最後 `dispatch()`。殖民者名單由 `setColonists()` 指定，空名單不算全滅。
