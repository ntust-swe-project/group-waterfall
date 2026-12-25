# 殖民者與間接控制類別圖（Colonist & Indirect Control Class Diagram）

- **負責人**：張晏碩
- **需求依據**：[`SRS v1.0`](../req/SRS.md)（Git tag：`srs-v1.0`）
- **對應需求**：`FR-COL-01～28`、`FR-CTL-01～14`、`FR-STN-05～07`、`FR-STN-22～24`、`FR-CRI-09`、`IF-01～03`、`IF-07～08`
- **圖表範圍**：本圖詳細定義 `Colonist`、`TaskDispatcher`、`Task` 及其列舉型別；其他組員負責的類別只顯示名稱與關聯。

## 類別圖

```mermaid
classDiagram
    direction LR

    class Colonist {
        +string id
        +int hp
        +int satiety
        +int stress
        +int buildSkill
        +int repairSkill
        +int productionSkill
        +int tolerance
        +bool isAlive
        +bool isCollapsed
        +int currentCrisisImpact
        +Task currentTask
        +updateVitals(elapsedSeconds) void
        +receiveCrisis(level, durationSeconds) void
        +endCrisisEffect() void
        +calculateEfficiency(taskKind) float
        +canAcceptNormalWork() bool
        +startTask(task) void
        +pauseCurrentTask() void
    }

    class ColonistFactory {
        <<static>>
        +createStartingColonists()$ List~Colonist~
    }

    class GameSession {
        +GameClock clock
        +List~Colonist~ colonists
        +Dictionary names
        +TaskDispatcher dispatcher
        +startNewGame(seed, config) void
        +step(delta) void
    }

    class TaskDispatcher {
        +float instructionDelaySeconds
        +Station station
        +List~Colonist~ colonists
        +new(station, colonists)
        +getTasks() List~Task~
        +tick(delta) void
        +submitPlayerTask(kind, targetId, priority, colonistId) Task
        +activateAfterDelay(taskId) void
        +checkSelfCare(colonistId) void
        +dispatch() void
        +requestRepair(facility) void
        +interruptAndSaveProgress(taskId) void
        +resumeTask(taskId) void
        +cancelTask(taskId) void
        +settleReservation(taskId, outcome) bool
    }

    class ReservationOutcome {
        <<enumeration>>
        CONSUME
        RELEASE
    }

    class Task {
        +string id
        +TaskKind kind
        +TaskStatus status
        +int priority
        +string targetId
        +string assignedColonistId
        +int creationOrder
        +float progress
        +string waitingReason
        +int reservedSupply
        +new(kind, status)
        +isSelfCare() bool
        +activate() void
        +start() void
        +pause() void
        +resume() void
        +requeue() void
        +markWaiting(reason) void
        +stopWaiting() void
        +complete() void
        +cancel() void
    }

    class TaskKind {
        <<enumeration>>
        BUILD
        REPAIR
        OPERATE
        EAT
        REST
    }

    class TaskStatus {
        <<enumeration>>
        PENDING_DELAY
        QUEUED
        WAITING
        MOVING
        RUNNING
        PAUSED
        COMPLETED
        CANCELED
    }

    class Station
    class Facility
    class CrisisManager
    class GameClock
    class ColonistRoster

    GameSession --> GameClock : startNewGame()、step() 先 tick()
    GameSession --> TaskDispatcher : step() 依序 tick()、checkSelfCare()、dispatch()
    GameSession --> Colonist : step() 呼叫 updateVitals()
    ColonistFactory ..> Colonist : 開局建立 A、B、C
    TaskDispatcher "1" o-- "0..*" Task : manages
    TaskDispatcher "1" --> "0..*" Colonist : assigns IF-01 IF-02
    TaskDispatcher ..> ReservationOutcome
    Colonist "0..1" --> "0..1" Task : current task
    Task "0..*" --> "0..1" Facility : target facility（targetId 為位置 "x,y"）
    Task --> TaskKind : kind
    Task --> TaskStatus : status

    TaskDispatcher ..> Station : IF-03 設施、物資預留、建造與維修完成、操作者
    Station ..> TaskDispatcher : repair_needed（signal）→ requestRepair()
    CrisisManager ..> Colonist : IF-07 crisis effect
    GameClock ..> ColonistRoster : IF-08 存活人數
    ColonistRoster ..> Colonist : isAlive
```

## 設計說明

以下為**設計階段的類別與資料結構決定**；生命值、飽食度、壓力、危機、排程優先度及資源消耗的**實際規則與數值均以 SRS v1.0 為準**，不在此新增功能需求。

1. **用一個 `Task` 類別表示所有任務。** 一般工作使用 `BUILD`（建造）、`REPAIR`（維修）、`OPERATE`（操作設施）；特殊自我照顧使用 `EAT`（進食）、`REST`（休息）。特殊任務身分不另存布林欄位；改由 `Task.isSelfCare()` 依 `kind` 是否為 `EAT`／`REST` 即時計算，避免出現 `kind=EAT` 但標記為一般工作的矛盾。特殊任務雖顯示優先度 5，仍高於任何一般工作（含一般優先度 5），特殊任務之間按建立順序處理。`creationOrder` 用來穩定排序同級任務（`FR-CTL-02～06`、`FR-COL-14`）。
2. **`TaskStatus` 是內部管理狀態，不是新的遊戲功能。** `PENDING_DELAY` 表示玩家指令尚未經過預設 1 秒延遲；`QUEUED`、`WAITING`、`MOVING`、`RUNNING`、`PAUSED`、`COMPLETED`、`CANCELED` 用來區分待分派、等待原因、移動、執行、中斷、完成與取消。`instructionDelaySeconds` 應讀取設定值，初值依 SRS 為 1 秒；特殊自我照顧任務不套用玩家指令延遲（`FR-CTL-04`、`FR-CTL-12`、`FR-CTL-14`、`NFR-07`）。
3. **`Task.progress` 採 0.0～1.0 的完成比例。** 因 SRS 僅要求被中斷的工作保留原進度、未指定進度資料型別，此處用比例避免將各種工作的進度綁定成同一個秒數。`TaskDispatcher` 中斷任務時不清除 `progress`；恢復時沿用該值。相同優先度的一般任務不能主動搶占；特殊自我照顧任務也不互相主動搶占（`FR-CTL-05～07`、`FR-CTL-13`）。
4. **殖民者狀態及效率由 `Colonist` 負責。** `updateVitals(elapsedSeconds)` 累積經過時間，套用 SRS 已規定的飽食度、壓力、飢餓傷害、休息與恢復週期；`calculateEfficiency(taskKind)` 依三項固定專長、飽食度、壓力及危機影響計算效率。`isCollapsed` 與 `isAlive` 分開保存：心理崩潰禁止一般工作但仍會休息；死亡後不能再執行任務（`FR-COL-01～09`、`FR-COL-11～12`、`FR-COL-15～25`）。
5. **自我照顧任務由分派器統一建立與去重。** `checkSelfCare()` 根據殖民者當下狀態及可用物資，確認是否需要進食或休息，並避免同一人存在多個同類型有效自動任務。無法預留物資的未開始進食任務應取消，而不是放入 `WAITING`；正在進食、已預留物資者不因可用量降為 0 而被取消。壓力達 50 時立即標記 `isCollapsed=true` 並停止一般工作；若此刻已在進食，依 `FR-CTL-06` 先完成既有進食，再轉入崩潰休息，期間不得恢復一般工作；休息任務仍依壓力降至 20 的門檻完成（`FR-COL-13～14`、`FR-COL-22～28`）。
6. **資源的唯一管理來源仍在 `Station`，本圖不重複定義 `SupplyStock`。** `TaskDispatcher` 透過 `IF-03` 向太空站請求預留、完成扣除及取消釋放；`Task.reservedSupply` 只記錄該任務持有的預留數量，不代表第二份庫存。進食固定預留 1 單位物資，建造依建造成本預留；同一筆預留只允許結算一次，並維持 `0 ≤ R ≤ F`（`FR-COL-10`、`FR-COL-26～27`、`FR-STN-22～24`）。
7. **目前任務的關聯基數為可選。** `Colonist "0..1" --> "0..1" Task` 表示殖民者同一時間最多執行一項目前任務，而一項任務也最多由一名殖民者當前執行；待命殖民者和仍在佇列、尚未指派的任務都允許沒有這項關聯。分派器仍可管理多項待處理任務；被暫停的任務由 `Task` 的狀態及已指派識別保存，而不是另一項「目前執行」關聯（`FR-CTL-03`、`FR-CTL-07`、`FR-CTL-11～13`）。
8. **跨組類別只保留關聯。** `Facility` 是 `Task` 的可選設施目標（進食、休息任務可沒有設施目標）；`Station` 經 `IF-03` 提供設施可用性與資源結果；`CrisisManager` 經 `IF-07` 向 `Colonist` 傳遞危機等級與持續時間；`GameClock` 經 `IF-08` 取得殖民者存活狀態以判斷全員死亡。這些類別的內部屬性與方法交由施家瑋負責的類別圖定義。

**跨組設計對齊（PR #7，張晏碩已於 PR #7 approve 確認）**：SRS v1.0 未規定同一殖民者連續遭遇「殖民者狀態惡化」事件的重疊處理。依施家瑋在 `class-station-crisis.md` 提出的設計決定：**不疊加效果**；前一次 30 秒危機尚未結束又收到新事件時，採兩次事件中較高的等級 `L=max(舊等級, 新等級)`，並從新事件開始重新計時 30 秒。`Colonist.receiveCrisis(level, durationSeconds)` 依此更新單一有效危機，`currentCrisisImpact` 記錄依目前等級與耐受性計算的 `D=max(0,L−tolerance)`；不重複套用已被取代的危機效果。這是設計階段對齊方案，不是新增 SRS 需求；由張晏碩在 Gate 2 親自確認。

## 期末實作同步（uml-v1.2，2026-12-23）

以下依 B1～B6 與重構 PR（#18、#23、#24、#27、#28、#30、#31、#35、#36 與 Task 狀態轉換重構）的實作更新本圖；新增的是實作時決定的介面，不是新需求。

1. **新增類別**：`ColonistFactory.createStartingColonists()` 回傳開局的 A、B、C（`FR-COL-17`）；`GameSession` 是主迴圈，`startNewGame()` 建立 `GameClock`、殖民者與分派器並接好，`step(delta)` 依序呼叫 `clock.tick()` → 每名殖民者 `updateVitals()` → `dispatcher.tick()` → 每名殖民者 `checkSelfCare()` → `dispatch()`；`clock.tick()` 途中遊戲結束就不再推進。`ColonistRoster`（施家瑋，PR #29）統一計算存活人數。
2. **`TaskDispatcher` 新增**：建構時傳入 `station` 與 `colonists`；`getTasks()`；`tick(delta)` 推進指令延遲、進食 8 秒與建造／維修進度（基本工作量 10 秒，每秒增加效率 ÷ 10），但不自動分派；`requestRepair(facility)` 接 `Station.repair_needed`，同一設施只有 1 項未結束的 REPAIR，優先度固定 4（高於玩家工作預設 3，避免通訊設施壞了被預設工作擋住）；`settleReservation()` 改回傳 `bool`，結果用 `ReservationOutcome`。`activateAfterDelay()`、`resumeTask()` 保留但未使用（延遲與恢復都在 `tick()`／`dispatch()` 中處理）。
3. **`Task` 的狀態只由自己的方法轉換**：`activate()`（PENDING_DELAY → QUEUED）、`start()`（QUEUED／WAITING → RUNNING）、`pause()`、`resume()`、`requeue()`（PAUSED → QUEUED）、`markWaiting()`、`stopWaiting()`（WAITING → QUEUED）、`complete()`、`cancel()`；`Task.new(kind, status)`。`status` 仍是公開欄位（測試會直接設定），只靠慣例遵守。
4. **`Colonist`**：新增 `currentTask`；`pauseCurrentTask()` 暫停並清除目前任務；設計時的 `resumeTask(task)` 未實作，改由分派器重新 `startTask()`。崩潰、解除、死亡都在 `stress`、`hp` 的 setter 判定，直接賦值也會觸發。
5. **分派規則（SDS 4.1.2 對應）**：自我照顧任務（忙碌與閒置的擁有者一起）依建立先後處理，EAT 先預留，失敗即取消；一般工作依優先度、建立先後，交給效率最高的閒置者，同分取 `colonists` 中較前面的人；一般工作只中斷嚴格較低優先度的工作，先給閒置的人；被中斷為 PAUSED 並保留進度；自我照顧彼此不中斷，崩潰也不中斷進食。
6. **目標與操作者**：`targetId` 是設施位置字串 `"x,y"`（`Facility` 沒有 id）。OPERATE 只交給可指派的人工設施（沒人操作，或操作者就是自己）；目標停止運作或不能指派時標記 WAITING 並寫原因。指定殖民者時只有 OPERATE 在建立工作當下記錄操作者；操作者被取消、死亡或改做其他一般工作時解除，被休息或進食中斷時保留。指定的殖民者死亡時，工作變 WAITING（「指定的殖民者已死亡」）。
7. **殖民者的名字（`UI-13`，PR #47，2026-12-25）**：`GameSession` 新增 `names`（殖民者 id → 名字），`startNewGame()` 時由 `ColonistNames.pick(count, seed)` 抽出；名字只用於顯示，`Colonist` 沒有改變。
8. **已知限制**：休息或進食中被指定第二座農田時，兩座會同時產出到他吃完或休息完；同一工地可以下兩項 BUILD（主畫面會擋下已有設施的格子，只有直接呼叫 `submitPlayerTask()` 才會發生）；取消 REPAIR 後，損壞 100% 的設施不會再自動建立維修；尚未實作移動（`MOVING` 不使用）；規則常數尚未搬進 `GameConfig`（`NFR-07`）。
