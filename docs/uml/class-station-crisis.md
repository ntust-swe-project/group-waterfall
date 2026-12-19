# 太空站與危機類別圖

- **負責人**：施家瑋（A）
- **依據**：SRS v1.0 §3.1 `FR-CORE-01`～`15`、§3.2 `FR-STN-01`～`24`、D-STN-1～4、§3.3 `FR-CRI-01`～`14`、§4.2 `IF-03`、`IF-05`～`IF-08`、`NFR-08`、`NFR-09`
- `Colonist`、`TaskDispatcher`、`Task` 由張晏碩負責（`class-colonist-control.md`），本圖只畫名稱與關聯。

```mermaid
classDiagram
    direction TB

    class GameClock {
        -int day
        -float secondsInDay
        -GameState state
        -FailReason failReason
        -float commDownSeconds
        +tick(delta)
        +checkFailure()
        +endGame(state, reason)
        +startNewGame()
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
        +computeScore() int
    }

    class Station {
        -float integrity
        +computeIntegrity() float
        +getDamagedFacilities() List~Facility~
        +isCommDown() bool
        +requestBuild(spec, position) Facility
        +completeBuild(facility)
        +cancelBuild(facility)
        +completeRepair(facility)
        +assignOperator(facility, colonist)
        +releaseOperator(facility)
        +reserveSupply(amount) SupplyReservation
        +releaseSupply(reservation) bool
        +consumeSupply(reservation) bool
        +getSupply()
        +getAutoCount() int
        +getBuiltFacilities() List~Facility~
        +getOperatingFacilities() List~Facility~
        +getCommFacilities() List~Facility~
        +damageFacilities(damages)
        +onFacilityDamaged(facility)
        +dailyDecay()
        +signal repair_needed(facility)
    }
    class SupplyStock {
        -int total
        -int reserved
        +available() int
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
    }
    class ManualFacility {
        -Colonist operator
        +isAssignable() bool
        +produce() int
    }
    class AutoFacility {
        +produce() int
    }
    class FunctionFacility

    class CrisisManager {
        -int seed
        -float coefficient
        +baseIntensity(day) float
        +onNewDay(day)
        +tick(secondsInDay)
        +onDayEnd(day)
        +scheduleWave(day) Wave
        +evaluateDevelopment(metrics)
        +writeDebugLog(day)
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
        +trigger()
    }
    class Crisis {
        <<abstract>>
        -int severity
        +apply()
    }
    class MeteorStrike
    class CommInterference
    class EquipmentFailure
    class ColonistDeterioration {
        -int level
        -float durationSeconds
    }

    class Colonist
    class TaskDispatcher
    class Task

    GameClock --> GameState
    GameClock --> FailReason
    GameClock ..> Settlement : 遊戲結束時建立
    GameClock --> Station : 換日時 dailyDecay()；讀取完整度、通訊中斷（IF-08）
    GameClock --> CrisisManager : onNewDay()、tick()、onDayEnd()
    GameClock ..> Colonist : 讀取存活人數（IF-08）

    Station "1" *-- "1" SupplyStock
    SupplyStock ..> SupplyReservation : 建立、每筆只結算一次
    Station "1" --> "*" SupplyReservation : 保管未建成設施的建造預留
    Station "1" *-- "*" Facility
    Facility --> FacilitySpec
    FacilitySpec --> FacilityCategory
    Facility <|-- ManualFacility
    Facility <|-- AutoFacility
    Facility <|-- FunctionFacility
    ManualFacility "0..1" --> "0..1" Colonist : 操作者
    TaskDispatcher ..> Station : 建造請求、進食物資、建造／維修完成、取消建造、指派操作者；連接 repair_needed（IF-03）
    TaskDispatcher ..> Task

    CrisisManager "1" *-- "*" Wave
    CrisisManager ..> DevelopmentMetrics : 每天結束時評估（IF-08）
    CrisisManager ..> Station : 讀取物資、完整度、自動化設施數（IF-08）
    CrisisManager ..> Colonist : 讀取存活人數（IF-08）
    Wave "1" *-- "1..*" Crisis
    Crisis <|-- MeteorStrike
    Crisis <|-- CommInterference
    Crisis <|-- EquipmentFailure
    Crisis <|-- ColonistDeterioration
    MeteorStrike ..> Station : 1 個已建成設施和相鄰設施受損
    CommInterference ..> Station : 1 座通訊設施受損
    EquipmentFailure ..> Station : 1 個運作中的設施受損
    ColonistDeterioration ..> Colonist : 等級 L、30 秒（IF-07）
```

## 設計說明

只寫 SRS 沒有規定、畫圖時才決定的事：

- **設施的分類用繼承表示**：`ManualFacility`、`AutoFacility`、`FunctionFacility` 對應 D-STN-1 的人工生產、自動化生產、功能設施。只有 `ManualFacility` 有 `operator` 和 `isAssignable()`，對應 `IF-03` 的「可指派狀態只有人工生產設施有」。人工農田和自動化農田是同一種產出、不同類別的兩個 `FacilitySpec`。**類別以 `spec.category` 為準**（HW5 SDS 決定）：`Station.requestBuild()` 依 `spec.category` 建立對應的子類別，只在建立時判斷一次，所以兩者一定一致；設定檔因此可以新增設施並指定類別（`NFR-07`）。
- **設施規格與設施分開**：`FacilitySpec` 記名稱、類別、建造成本、每天產出，對應 `NFR-07` 數值要集中在設定檔、不改程式碼就能調整。
- **物資庫存只有一份**：`SupplyStock` 屬於 `Station`。建造和進食的預留、釋放、扣除都經過 `Station`，再由 `Station` 轉給 `SupplyStock` 的 `reserve()`、`release()`、`consume()`：進食由 `TaskDispatcher` 透過 `IF-03` 呼叫 `reserveSupply()`、`consumeSupply()`、`releaseSupply()`；建造的預留由 `requestBuild()` 在 `Station` 內部處理（見下一條）；其他類別不直接呼叫 `SupplyStock`（資訊隱藏）。`Station` 是物資的唯一管理邊界，和張晏碩的 `seq-command.md` 一致（`FR-STN-22`、`FR-STN-24`、`FR-COL-26`、`FR-COL-27`）。`getSupply()` 回傳總量 F、已預留 R、可用 A；`available()` 回傳 `total - reserved`。**預留用 `SupplyReservation` 物件表示**（HW5 SDS 附錄 A 第 1 條，已實作，PR #10）：`reserve()` 回傳一筆預留（不足時回傳 `null`），`consume()`／`release()` 收這筆預留，收到 `null` 或已結算的預留時不更動庫存並回傳 `false`；「每筆只結算一次」由 `SupplyStock` 自己檢查，不靠呼叫端。
- **建造的生命週期**（HW5 SDS 決定）：`TaskDispatcher` 呼叫 `requestBuild()` 後，`Station` 先檢查位置，再預留建造成本並自己保管這筆預留（不交給 `TaskDispatcher`）；預留成功後，`Station` 立即在該格建立 `built = false` 的設施，佔住該格，並把它回傳給 `TaskDispatcher`，由 `TaskDispatcher` 建立 BUILD 工作（附錄 A 第 2 條）；建造完成時 `TaskDispatcher` 呼叫 `completeBuild()`，由 `Station` 以它保管的預留 `consume()` 並設 `built = true`；取消時呼叫 `cancelBuild()`，由 `Station` 以同一筆預留 `release()` 並移除該設施。建造預留只經這兩個方法結算，`TaskDispatcher` 不另外呼叫 `consumeSupply()`。完整度、`neighbors()`、自動化設施數都只看已建成設施。位置超出地圖、該格已有設施或物資不足時，`requestBuild()` 回傳 `null`，不預留物資，`TaskDispatcher` 也不建立工作。
- **`Station` 不依賴 `TaskDispatcher`**（HW5 SDS 附錄 A 第 2 條）：`Station` 不持有 `TaskDispatcher` 的參照。建造由 `requestBuild()` 回傳設施、`TaskDispatcher` 自己建工作；設施受損時 `Station` 發出 `repair_needed(facility)` signal，開局時由 `TaskDispatcher` 連到 `requestRepair(facility)`。`TaskDispatcher` 回報結果、提出物資請求、指派操作者（`assignOperator()`／`releaseOperator()`），依賴只有 `TaskDispatcher` → `Station` 一個方向，所以 `dailyDecay()`、`damageFacilities()` 可以不靠 `TaskDispatcher` 單獨測試。
- **同一名殖民者的危機效果不疊加**（SRS 沒有規定，PR #7 決定）：殖民者在前一次「殖民者狀態惡化」的 30 秒還沒結束時又被選中，以新事件**覆蓋**舊事件：等級取兩次中較高者，持續時間從新事件開始重新計時 30 秒。理由是疊加會讓 D 在短時間內翻倍，可能一次致命，違背客戶「不會因為單一事件而直接失敗」（訪談 #1 A-Q7）。`Colonist.receiveCrisis()` 依此處理。
- **完整度的公式**（`Station.computeIntegrity()`，`FR-STN-12`、`13` 規定在設計階段決定）：

  > 完整度 = max(0, 100 − 0.2 × 所有設施損壞程度的總和)

  - **為什麼用加總，不用平均**：SRS 3.2 要求「多蓋設施本身不能讓完整度上升」。用平均時，多蓋幾座沒受損的便宜設施就會把平均拉低，玩家可以靠灌設施數避免輸；用加總，損壞的嚴重程度不受設施數量影響，只能靠維修來救，符合客戶要的「連鎖崩壞」（訪談 #1 A-Q7）。取捨是：完整度量的是「總共壞了多少」，不是「還剩幾成是好的」，大太空站和小太空站都是壞到相同程度就輸。
  - **數值檢查**：1 座設施全毀扣 20 個百分點；約 4 座全毀（損壞總和 ≥ 376）時完整度低於 25%，觸發失敗（`FR-CORE-08`），和 SRS 3.1 說明「至少要 4 次事件」一致。係數 0.2 放在設定檔，依試玩調整（`NFR-07`）。
  - **對危機的限制**：`FR-STN-18` 規定單一事件直接造成的完整度下降不超過 20 個百分點，換算後，**一次事件對所有設施（含隕石波及的相鄰設施）造成的損壞加總，不能超過 100 個百分點**。實作 `Crisis.severity` 的換算時要遵守。
- **連鎖損壞由 `Station.dailyDecay()` 處理**：每天換日時，對每個受損設施 +10 個百分點；損壞達 50% 以上的設施，再讓 `neighbors()` 各 +5 個百分點（`FR-STN-17`）。**判斷都用當天開始時的損壞程度 d₀**（HW5 SDS 決定），不用計算途中的值，所以結果不受處理順序影響，也符合 `FR-STN-17` 的驗收條件「損壞 40% 時相鄰設施不受影響」。同時鄰接多座 d₀ ≥ 50 的設施時 +5 疊加；`damage` 上限 100。**`FR-STN-17` 的「受損但未維修」指「還沒修好」（d₀ > 0）**，已經有人在修的設施，在修好前照樣每天 +10（PR #21 審查時兩人確認）。依據：STS `TC-STN-13` 步驟 2 是「已有維修工作時換日兩次，損壞照樣上升」；`FR-STN-23` 規定損壞連續上升時只有 1 項維修工作，表示維修期間損壞會繼續上升；而且 `Station` 不依賴 `TaskDispatcher`（下方「`Station` 不依賴 `TaskDispatcher`」一條），不知道設施有沒有人在修。
- **維修工作不重複**（HW5 SDS 附錄 A 第 3 條）：`Station.onFacilityDamaged()` 只發出 `repair_needed(facility)`；`TaskDispatcher.requestRepair()` 只在該設施還沒有有效（未完成且未取消）的 REPAIR 工作時才建立一項（`FR-STN-23`）。去重要看 `Task` 的狀態，所以放在管理 `Task` 的 `TaskDispatcher`。維修完成時 `TaskDispatcher` 呼叫 `Station.completeRepair()`，由 `Station` 呼叫 `facility.repair()` 並重算完整度。
- **危機經 `Station` 讓設施受損**（HW5 SDS 決定）：設施類危機先向 `Station` 取得候選設施（隕石撞擊用 `getBuiltFacilities()`、通訊干擾用 `getCommFacilities()`、設備故障用 `getOperatingFacilities()`），用 `CrisisManager` 以 `seed` 建立的亂數挑目標（`NFR-08`），再呼叫 `Station.damageFacilities()`；隕石撞擊的相鄰設施由目標的 `neighbors()` 取得。`damageFacilities()` 一次處理一個事件的所有損壞，只重算一次完整度，再為受損設施呼叫 `onFacilityDamaged()`。危機不直接呼叫 `Facility.takeDamage()`。
- **沒有目標時改抽其他危機**（HW5 SDS 決定）：設施類危機找不到符合條件的設施時（例如沒有運作中的設施），改抽另一種有目標的危機。地圖上一定有已建成設施與通訊設施（`FR-STN-19`、`21`），所以每天至少 1 個事件（`FR-CRI-01`）一定做得到。沒有存活殖民者時遊戲已經失敗（`FR-CORE-10`），不會再觸發危機。
- **`Wave` 由 `CrisisManager` 擁有**：`GameClock` 只呼叫 `CrisisManager` 的 `onNewDay()`（排程當日波次）、`tick()`（到觸發秒數時呼叫 `wave.trigger()`）、`onDayEnd()`（收集發展指標、更新係數、寫除錯紀錄），不直接操作 `Wave`，和 `seq-crisis.md` 一致。
- **失敗判定集中在 `GameClock.checkFailure()`**：每次 `tick()` 都檢查完整度 < 25%、通訊中斷累計 120 秒、殖民者全滅三個條件（`FR-CORE-08`～`10`）。`commDownSeconds` 在任一座通訊設施修好時歸零。
- **危機的亂數由 `CrisisManager.seed` 決定**，同一個種子、同樣的操作會得到同樣的危機序列（`NFR-08`）；`writeDebugLog()` 只寫到紀錄檔，不顯示在畫面上（`NFR-09`、`FR-CRI-14`）。
- **`Crisis.severity`**：嚴重度的換算留到實作，數值要靠試玩調整（`NFR-10`），但要遵守：一波的強度等於各事件嚴重度的總和（SRS 3.3）；設施類事件的嚴重度就是它造成的損壞總量，不超過 100（`FR-STN-18`）；`ColonistDeterioration` 的嚴重度就是 `level`（`FR-CRI-09`）。
- **殖民者狀態只用存活人數代表**（HW5 SDS 決定）：`DevelopmentMetrics` 只有 `aliveColonists`，由各 `Colonist` 的 `isAlive` 計算；`FR-CRI-11`「至少考慮殖民者狀態」以存活人數滿足。代價是這項指標只在有人死亡時才變。
