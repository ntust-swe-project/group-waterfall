# Agent PR：TaskDispatcher 指令延遲、中斷、保留進度、指定殖民者、等待與死亡處理（AI_LOG_B #52、#53）

- 日期：2026-12-20
- 工具：Claude Code，模型：Claude Opus 5.5
- 分支：test/task-dispatcher-2（PR B4b）
- agent 寫的測試：`1ad40cd`（TC-CTL-04、05、06、09、11 與 TC-COL-23 分派部分，session 1）
- agent 實作：待 commit（session 2，全新 session）
- PR：待開啟

範圍調整：TC-CTL-01 是 UI 測試，移到 B6；TC-CTL-05 情境四、五與 TC-CTL-11 的缺食部分需要進食，移到 B5；TC-CTL-11 的介面部分移到 B6。

設計決定（SDS 待補）：工作目標 `targetId` 用設施位置字串 `"x,y"`（`Facility` 沒有 id）；`tick()` 不自動分派，由主迴圈在 `tick()` 後呼叫 `dispatch()`；被中斷的工作為 `PAUSED`、保留進度，和排隊的工作一起依優先度排序；指定殖民者時在建立工作當下呼叫 `Station.assignOperator()`；死亡的殖民者手上的工作退回排隊。

## Session 1：起草測試

### Prompt

```text
你在 Godot 4.7.2（GDScript、gdUnit4 6.2.2）專案 group-waterfall 中工作（Windows），目前分支 test/task-dispatcher-2。這是軟體工程課的 Waterfall + AI 期末專題。這次你只負責「寫測試」，不寫實作。

## 任務
在 tests/agent/unit/control/task_dispatcher_test.gd 最後新增下列測試函式（檔案裡已有 TC-CTL-02、03、08、10 的測試，不要改它們）。這些功能還沒實作，所以新測試應該失敗（紅燈）。

## 規格（STS 摘要，以此為準）
TC-CTL-04（FR-CTL-04）指令延遲 1 秒後生效 → test_instruction_delay
- 1 名可工作的殖民者。送出一項工作後 tick(0.9)、dispatch() → status 仍是 PENDING_DELAY，沒有被分派。
- 再 tick(0.1)、dispatch() → 被分派給殖民者（RUNNING）。

TC-CTL-05（FR-CTL-05、06）中斷規則 → test_interrupt_rules（每個情境用新的 station、殖民者、dispatcher）
- 情境一：殖民者正在執行優先度 2 的工作，之後一項優先度 5 的工作生效並 dispatch() → 改執行優先度 5；原工作狀態 PAUSED。
- 情境二：正在執行優先度 5，另一項優先度 5 生效並 dispatch() → 繼續原工作；新工作仍排隊（QUEUED）。
- 情境三：正在執行優先度 5，壓力設 38 後 checkSelfCare()、dispatch() → 改執行自動休息；原工作 PAUSED。
- （情境四、五牽涉進食，之後的 PR 才測，這次不寫。）

TC-CTL-06（FR-CTL-07、13）被中斷的工作保留進度 → test_progress_is_kept
- 殖民者執行一般工作，測試直接設 task.progress = 0.6。
- 壓力設 38、checkSelfCare()、dispatch() → 休息中斷工作；原工作 progress = 0.6、狀態 PAUSED。
- 休息任務 complete()、壓力設 20、dispatch() → 原工作再次被分派給殖民者（RUNNING），progress 仍是 0.6。

TC-CTL-09（FR-CTL-10）指定特定殖民者使用特定設施 → test_assign_specific_colonist
- 1 座可用的人工農田（FacilityCatalog.MANUAL_FARM，用 station.placeBuilt 放在 (0,0)）；1 座損壞 100% 的人工農田（放在 (2,0)，用 station.damageFacilities({facility: 100})）；殖民者甲存活、乙已死亡（hp = 0）。
- 指定甲操作可用農田：submitPlayerTask(TaskKind.OPERATE, "0,0", 3, "A") → 回傳 Task；農田的 operator 是甲（ManualFacility.operator）。
- 指定乙操作可用農田 → 回傳 null。
- 指定甲操作損壞 100% 的農田（"2,0"）→ 回傳 null。
- 另外檢查：指定給甲的工作，在甲和另一名閒置的殖民者都可工作時，dispatch() 後由甲執行。

TC-CTL-11（FR-CTL-12）無法執行的工作標記等待並提供原因，不阻塞其他工作 → test_waiting_does_not_block
- 2 名可工作的殖民者；一般工作甲是 OPERATE，目標是損壞 100% 的設施；一般工作乙是 OPERATE，目標是可用的設施；甲先建立、優先度相同。
- dispatch() → 甲的 status 為 WAITING、waitingReason 不是空字串；乙被分派。
- 把甲的目標設施修好（station.completeRepair(facility)）後 dispatch() → 甲被分派。
- （缺食與介面部分之後的 PR 才測。）

TC-COL-23（FR-COL-24）死亡的殖民者不再被分派或自行行動（分派部分）→ test_dead_colonist_is_not_dispatched
- 殖民者 HP 1、飽食度 0，物資足夠（Station 有 10），有一項待分派的一般工作（已 tick(1.0)）。
- updateVitals(3.0) → HP 0、isAlive false。
- dispatch() → 工作沒有分派給他（仍 QUEUED、assignedColonistId 為空）。
- 壓力設 38 後 checkSelfCare() → 沒有任何 EAT、REST 任務。
- 另一情境：殖民者正在執行一般工作時死亡（測試直接設 hp = 0），dispatch() 後該工作退回排隊（QUEUED），progress 保留，可以分派給另一名存活的殖民者。

## 已確認的設計決定（測試要照這些寫）
1. targetId 是設施位置的字串 "x,y"，例如 Vector2i(2, 3) 是 "2,3"；分派器用 station.getFacilityAt() 找設施。
2. tick() 不自動分派；呼叫端在 tick() 之後呼叫 dispatch()。
3. 被中斷的工作狀態變 PAUSED，progress 不變；之後和 QUEUED 的工作一起依優先度、creationOrder 排隊，可分派給任何可工作的殖民者。一般工作只有在新工作優先度「嚴格大於」正在執行的工作時才中斷；殖民者自己的自我照顧 REST 可以中斷任何一般工作。
4. submitPlayerTask 帶 colonistId 時：殖民者不存在或已死亡、或目標設施不存在或不能運作（isOperating() 為 false）→ 回傳 null；成功時呼叫 station.assignOperator(facility, colonist) 記錄使用關係，而且這項工作只分派給該殖民者。
5. OPERATE 工作的目標設施不能運作時，dispatch() 把它標記為 WAITING 並寫入 waitingReason（Task.markWaiting），不分派；之後設施能運作時，下一次 dispatch() 把它當成排隊中的工作處理。
6. 正在執行工作的殖民者死亡時，下一次 dispatch() 把那項工作退回 QUEUED、清空 assignedColonistId，progress 保留。

## 參考
- 檔案裡既有的輔助函式（_make_colonist、_find_task、_all_present、_assert_running 等）可以沿用
- src/control/、src/colonist/colonist.gd、src/station/station.gd、facility.gd、manual_facility.gd、facility_catalog.gd
- docs/req/SRS.md FR-CTL-04～07、10、12、13、FR-COL-24

## 限制
- 只修改 tests/agent/unit/control/task_dispatcher_test.gd（只能新增，不改既有的測試），不得修改 src/ 或其他測試。
- 每個情境用獨立的變數，不要在情境之間共用 dispatcher、station 或殖民者。
- 檔案換行用 LF。不要 commit。

## 執行測試
& .\addons\gdUnit4\runtest.cmd --godot_binary "C:\Users\onnom\OneDrive\文件\Software Engineering\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" -a res://tests -c

## 完成後回報
1. 測試結果；確認新測試失敗、原有測試仍全過
2. 每個測試失敗的原因（應是「規則未實作」，不是語法錯誤或當掉）；如果有新測試在現在的實作上就會通過，說明為什麼
3. 你對規格有疑問或做了假設的地方
```

### Agent 回報（摘要）

- 94 個測試、25 個斷言失敗，全部在新測試，0 errors。
- 現在就會通過：`test_instruction_delay`（延遲在 B4a 已做好）、TC-CTL-05 情境二（目前根本不中斷）、TC-COL-23 情境一（B4a 已跳過死亡的殖民者）。
- 假設：TC-CTL-09 被拒時也檢查任務清單是空的、農田 operator 仍是 null；「指定給甲」的情境把丙排在甲前面，讓「先輪到就給誰」的錯誤實作會失敗；TC-COL-23 情境二讓乙先崩潰，分開檢查「退回排隊」與「別人接手」；一般工作沿用 BUILD 與 `"F1"` 目標（目前只有 OPERATE 檢查目標）。

### 審查（張晏碩，Claude 協助）

- 期望值符合 STS 與設計決定，假設全部接受。
- `test_instruction_delay` 補上了 B4a 審查時發現的缺口（當時拿掉延遲沒有測試失敗）。

## Session 2：實作

### Prompt

```text
你在 Godot 4.7.2（GDScript、gdUnit4 6.2.2）專案 group-waterfall 中工作（Windows），目前分支 test/task-dispatcher-2。這是軟體工程課的 Waterfall + AI 期末專題：測試已經先寫好，你的任務是實作程式讓測試通過。

## 任務
擴充 src/control/task_dispatcher.gd 與 src/control/task.gd，讓 tests/agent/unit/control/task_dispatcher_test.gd 的全部測試通過（新的是 test_interrupt_rules、test_progress_is_kept、test_assign_specific_colonist、test_waiting_does_not_block、test_dead_colonist_is_not_dispatched），其他既有測試維持通過。

## 規格來源（以這些為準）
- docs/req/SRS.md：FR-CTL-04～07、10、12、13，FR-COL-14（自我照顧可中斷任何一般工作）、FR-COL-24
- docs/uml/class-colonist-control.md（Task、TaskDispatcher、Colonist.pauseCurrentTask）

## 已確認的設計決定
1. targetId 是設施位置的字串 "x,y"（例如 Vector2i(2, 3) 是 "2,3"）；用 station.getFacilityAt() 找設施。無法解析或沒有 station 時視為找不到設施。
2. tick() 不自動分派；呼叫端在 tick() 之後呼叫 dispatch()。
3. 中斷：
   - 殖民者自己的 QUEUED REST 可以中斷他正在做的任何一般工作。
   - 一般工作只有在優先度「嚴格大於」殖民者正在做的一般工作時才中斷它；同優先度不中斷（FR-CTL-06）。有閒置的可工作殖民者時，先給閒置的人，不要中斷別人。
   - 被中斷的工作呼叫 Task.pause()：狀態變 PAUSED，progress 不變（FR-CTL-07）。
   - PAUSED 的工作和 QUEUED 的工作一起依優先度、creationOrder 排隊，可分派給任何可工作的殖民者；再次分派時呼叫 Task.resume()，從原 progress 繼續（FR-CTL-13）。
4. 指定殖民者：submitPlayerTask(kind, targetId, priority, colonistId) 帶 colonistId 時，殖民者不存在或已死亡、或目標設施不存在或不能運作（isOperating() 為 false）→ 回傳 null 且不建立任務。成功時呼叫 station.assignOperator(facility, colonist) 記錄使用關係（FR-CTL-10），這項工作只分派給該殖民者。
5. 等待：OPERATE 工作的目標設施不存在或不能運作時，dispatch() 呼叫 Task.markWaiting(reason)：狀態變 WAITING、waitingReason 寫入原因（中文、非空），不分派，也不能阻塞其他工作（FR-CTL-12）。之後設施能運作時，下一次 dispatch() 把 WAITING 的工作當成排隊中的工作處理（清空 waitingReason）。BUILD、REPAIR 這次不檢查目標。
6. 死亡：正在執行工作的殖民者死亡時，下一次 dispatch() 把那項工作退回 QUEUED、清空 assignedColonistId，progress 保留（FR-COL-24）。
7. Colonist.pauseCurrentTask()（UML 已有）：暫停並清除殖民者目前的任務（currentTask 設為 null）。中斷時用它；cancelTask() 取消執行中的任務時也用它清除殖民者的 currentTask（B4a 審查留下的待辦）。
8. 這次不做：進食的預留與開始進食（EAT 仍維持 QUEUED 不分派）、移動、工作進度的推進（progress 只由測試設定）、BUILD／REPAIR 的目標檢查。

## 限制
- 不可以修改 tests/ 底下任何檔案。如果你認為測試有錯，停下來說明原因，不要改測試，也不要為了特定測試輸入寫特例。
- 只改 src/control/task.gd、src/control/task_dispatcher.gd，以及在 src/colonist/colonist.gd 新增 pauseCurrentTask()。
- 不要新增 UML 沒有的公開方法或欄位；輔助用的請用底線開頭的私有名稱。
- 新的規則數值寫成具名常數並附 FR 編號。等待原因的文字也寫成常數。
- 檔案換行保持 LF。不要 commit 或 push。

## 執行測試
& .\addons\gdUnit4\runtest.cmd --godot_binary "C:\Users\onnom\OneDrive\文件\Software Engineering\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" -a res://tests -c

## 完成後回報
1. 測試結果（Overall Summary 那行）
2. 改了哪些檔案、每段邏輯對應哪條 FR
3. 你在規格中發現的不清楚之處，以及你自己做的決定（特別標出沒有測試覆蓋的行為）
```

### Agent 回報（摘要）

- 94 個測試全過。`Task` 實作 `pause()`、`resume()`、`markWaiting()`；`Colonist` 新增 `pauseCurrentTask()`；`TaskDispatcher` 實作 `interruptAndSaveProgress()`，`dispatch()` 分三步：退回死者的工作 → 分派給閒置的人 → 中斷（重複到沒有可中斷為止）。等待原因寫成常數（「目標設施不存在」、「目標設施無法運作」）。
- 被既有測試限制的決定：WAITING 只在工作「輪到時」才標記，因為 B4a 的 TC-CTL-10 有一項 OPERATE 工作目標是不存在的 `"F3"`，測試要求它維持 QUEUED。和 FR-CTL-12「應標記為等待」的字面有落差。
- 沒有測試覆蓋的決定：`assignOperator()` 失敗也回傳 null；指定殖民者時的設施檢查不分工作種類（BUILD 未建好、REPAIR 損壞 100% 都會被拒）；死者的 EAT／REST 取消；指定給死者的工作改成任何人可接；**取消、完成或死亡時都不呼叫 `releaseOperator()`**；未指定殖民者的 OPERATE 不呼叫 `assignOperator()`；可中斷多人時中斷優先度最低者；執行中的 OPERATE 設施壞掉不轉 WAITING；targetId 解析嚴格；`resumeTask()` 仍為空方法。

## 審查結果

審查人：張晏碩（Claude 協助）。

- `git diff` 確認只改 `task.gd`、`task_dispatcher.gd`、`colonist.gd`，測試未修改。
- Claude 將檔案放到最新 main 上獨立重跑：94 個測試全過。
- 手動 mutation（7 個）：
  - 同優先度也中斷 → **測試卡住（無限迴圈）直到逾時**：兩項優先度 5 的工作互相中斷。mutation 工具通常把逾時算成被抓到，但也顯示 `dispatch()` 的迴圈能結束，完全靠「嚴格較高才中斷」這條規則。
  - 拿掉自我照顧中斷 → TC-CTL-05、06 失敗 ✅
  - `resume()` 把進度歸零 → TC-CTL-06 失敗 ✅
  - 忽略指定的殖民者 → TC-CTL-09 失敗 ✅
  - 拿掉設施能否運作的檢查 → TC-CTL-11 失敗 ✅
  - 不退回死者的工作 → TC-COL-23 失敗 ✅
  - **取消時不清除 `currentTask` → 沒有測試失敗**：既有測試只檢查任務已是 CANCELED。
- 結果：**接受**（程式碼未修改）。需後續處理：
  - **操作者不會被解除**：手動農田的產出只看有沒有 operator，指定的殖民者死亡或工作取消後，農田仍會一直產出；而且建立工作當下就設定 operator，殖民者還沒到也會產出。B5／B6 要補 `releaseOperator()` 並重新考慮設定時機。
  - WAITING 只在輪到時標記：B6 做工作清單介面（UI-10）時再確認是否需要改成每次分派都掃過全部工作；若要改，要一併修正 B4a TC-CTL-10 的 `"F3"` 目標。
  - 指定殖民者時 BUILD／REPAIR 的設施檢查要不要放寬，寫進 SDS 待決。
