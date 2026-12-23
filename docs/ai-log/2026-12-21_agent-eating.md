# Agent PR：進食與食物預留（AI_LOG_B #54～#56）

- 日期：2026-12-21
- 工具：Claude Code，模型：Claude Opus 5.5
- 分支：test/eating（PR B5a）
- 人寫測試與骨架：`ea8bd07`（TC-IF-01；`ReservationOutcome` 與 `settleReservation()` 改回傳 bool 的骨架由 Claude 提供）
- agent 寫的測試：session 1，commit 見 PR
- agent 實作：session 2（全新 session），commit 見 PR
- PR：#31（已合併）

範圍：TC-COL-10、14、25，TC-CTL-05 情境四、五，TC-CTL-11 缺食部分，AC-B-01～07、09，TC-IF-01（步驟 1、2）。AC-B-10 為 UI，移到 B6；TC-IF-01 步驟 3（中斷再恢復）與 TC-CTL-06 重複，之後補。PR #30 審查意見（選效率最高的人、指定殖民者死亡改 WAITING、施家瑋提供的 3 個測試、農田操作者解除）留到 B5b。

設計決定（SDS 待補）：`settleReservation()` 回傳 bool（UML 為 void）；進食時間由 `TaskDispatcher.tick()` 推進（seq-command.md 畫的是 Colonist 回報完成）；預留失敗的 EAT 取消，不等待；自我照顧任務彼此不中斷，崩潰也不中斷進食。

## Session 1：起草測試

### Prompt

```text
你在 Godot 4.7.2（GDScript、gdUnit4 6.2.2）專案 group-waterfall 中工作（Windows），目前分支 test/eating。這是軟體工程課的 Waterfall + AI 期末專題。這次你只負責「寫測試」，不寫實作。

## 任務
依下面的 STS 摘要撰寫 gdUnit4 測試。進食與食物預留還沒實作，所以新測試應該失敗（紅燈）。
- tests/agent/unit/colonist/eating_test.gd：test_eating_takes_8_seconds（TC-COL-10）
- tests/agent/unit/colonist/food_reservation_test.gd：test_reservation_settlement（TC-COL-25）
- tests/agent/unit/control/self_care_test.gd：test_self_care_priority_and_cancel（TC-COL-14）
- tests/agent/unit/control/task_dispatcher_test.gd：在既有的 test_interrupt_rules 加情境四、五（TC-CTL-05）；在既有的 test_waiting_does_not_block 加缺食情境（TC-CTL-11）。既有情境不要改。
- tests/agent/integration/ac_b_scenarios_test.gd：test_ac_b_01～07、test_ac_b_09（AC-B-08、10 不寫）

## 規格（STS 摘要，以此為準；F = 物資總量、R = 已預留、A = F − R，用 station.getSupply() 的 "total"、"reserved"、"available" 讀）
TC-COL-10（FR-COL-10）進食 8 秒完成才增加飽食度
- F = 2、R = 0，飽食度 8：開始進食 → F = 2、R = 1；tick 7 秒 → 飽食度 8、F = 2；再 tick 1 秒 → F = 1、R = 0、飽食度 20。
- 飽食度 25 的殖民者完成進食 → 30（上限）。
- 可用物資 0 時嘗試開始進食 → 無法開始；飽食度、F、R 不變。

TC-COL-25（FR-COL-27）完成進食才扣除，未完成則釋放預留（F = 2，殖民者已預留 1 單位並在進食，飽食度 8）
- 情境一 完成 → F = 1、R = 0、A = 1；飽食度 20。
- 情境二 進食中死亡（hp = 0 後 dispatch()）→ F = 2、R = 0、A = 2；飽食度不增加。
- 情境三 進食中被取消（cancelTask）→ F = 2、R = 0、A = 2。
- 每個情境最後再對同一項任務呼叫 settleReservation 一次 → 回傳 false，F、R 不變。

TC-COL-14（FR-COL-14）自我照顧任務優先，缺食時取消未預留的進食任務
- 情境一：殖民者正在執行優先度 5 的一般工作；飽食度設 8、checkSelfCare()、dispatch() → 改執行 EAT；一般工作 PAUSED；EAT 的 priority = 5。
- 情境二：F = 1；甲已預留並在進食（R = 1、A = 0）；乙飽食度 8 且有尚未預留的 EAT（在甲開始進食前，可用量還是 1 時建立）；dispatch() → 乙的 EAT 為 CANCELED，不是 WAITING；甲繼續進食；甲完成後 F = 0、R = 0。

TC-CTL-05 情境四、五（FR-CTL-05、06）
- 情境四：殖民者正在進食；壓力設 38、checkSelfCare()、dispatch() → 繼續進食，REST 不中斷進食（仍 QUEUED）；進食完成後 dispatch() → 改做 REST。
- 情境五：殖民者正在執行優先度 5；他有一項 EAT，但可用物資已變成 0（被別人的預留占用）；dispatch() → 繼續原工作，沒有開始進食；該 EAT 被取消。

TC-CTL-11 缺食情境（FR-CTL-12）
- F = 1、R = 1（另一人預留中），有一項未預留的 EAT；dispatch() → 該 EAT 為 CANCELED，不是 WAITING，waitingReason 為空。

TC-ACB-01～07、09：照 docs/req/SRS.md 的 AC-B-01～07、AC-B-09 驗收情境寫（前提、操作、預期結果都在表格裡）。
- AC-B-05 的「F = 0 補充為 F = 1」：Station 沒有直接增加物資的公開方法，請用「先 reserveSupply 占住唯一一份、之後 releaseSupply 釋放」來模擬可用量由 0 變 1。
- AC-B-07 的壓力變化用 updateVitals() 推進休息時間，崩潰用直接設 stress = 50。
- 如果某個 AC-B 測試在現在的實作上就會通過（例如 AC-B-07 只用到既有的崩潰與中斷），照寫，並在回報中說明。

## 已確認的設計決定（測試要照這些寫）
1. 「開始進食」：dispatch() 把 EAT 交給殖民者時，先 station.reserveSupply(1)；成功則任務 RUNNING、task.reservedSupply = 1；失敗則把這項 EAT 設為 CANCELED（不是 WAITING）。
2. 進食時間由 TaskDispatcher.tick(delta) 推進：RUNNING 的 EAT 累計滿 8 秒時結算：消耗預留（F −1、R −1）、殖民者飽食度 +12（上限 30）、任務 COMPLETED。未滿 8 秒飽食度不變。tick() 不呼叫 updateVitals()。
3. settleReservation(taskId, outcome) 回傳 bool；outcome 用 TaskDispatcher.ReservationOutcome.CONSUME 或 RELEASE。沒有可結算的預留（已結算過、或從未預留）時回傳 false，F、R 不變。
4. 進食中的殖民者被取消（cancelTask）或死亡（下一次 dispatch()）時，釋放預留（R −1，F 不變），飽食度不變。
5. 進食不會被休息或崩潰中斷（FR-CTL-06）；進食可以中斷一般工作（FR-COL-14），被中斷的工作為 PAUSED。
6. 自我照顧任務由 checkSelfCare() 建立（飽食度 ≤ 8 且可用 ≥ 1 才建 EAT；壓力 ≥ 38 建 REST）；測試要開始進食時，先 checkSelfCare() 再 dispatch()。

## 參考
- 既有測試：tests/agent/unit/control/task_dispatcher_test.gd（輔助函式風格）、tests/human/integration/interfaces_test.gd
- src/control/、src/colonist/colonist.gd、src/station/station.gd、supply_stock.gd、supply_reservation.gd
- docs/req/SRS.md FR-COL-10、13、14、24、26、27、FR-CTL-05、06、12、AC-B-01～09

## 限制
- 只新增上面列的測試檔與函式，不改既有測試的情境，不得修改 src/。
- 每個情境用獨立的變數，不要在情境之間共用 dispatcher、station 或殖民者。
- 檔案換行用 LF。不要 commit。

## 執行測試
& .\addons\gdUnit4\runtest.cmd --godot_binary "C:\Users\onnom\OneDrive\文件\Software Engineering\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" -a res://tests -c

## 完成後回報
1. 測試結果；確認新測試失敗、原有測試除了 tests/human/integration/interfaces_test.gd（本來就紅）之外仍全過
2. 每個測試失敗的原因（應是「規則未實作」，不是語法錯誤或當掉）；現在就會通過的測試或情境，說明為什麼
3. 你對規格有疑問或做了假設的地方
```

### Agent 回報（摘要）

- 107 個測試、12 個失敗，全部是新測試與本來就紅的 TC-IF-01，0 errors。`test_ac_b_07` 現在就通過（只用到 B3、B4b 的崩潰、休息與中斷）。
- 寫法：`test_waiting_does_not_block` 把原內容搬進輔助函式，再加缺食情境；「甲已在進食、乙的 EAT 未預留」用「兩人先建立 EAT、甲開始進食時暫時只放甲進分派」做出（同一次分派兩人搶食由 AC-B-02 涵蓋）；可用量 0 用別人的 `reserveSupply(1)` 模擬；飽食度 25 的情境先用 8 開始進食再改成 25（EAT 只在 ≤ 8 建立）。
- 超出 STS 的斷言：死亡後 EAT 為 CANCELED；結算或取消後再 tick 8 秒，確認數值不再變。

### 審查（張晏碩，Claude 協助）

- 期望值符合 STS 與 AC-B 驗收表，寫法與假設全部接受。

## Session 2：實作

### Prompt

```text
你在 Godot 4.7.2（GDScript、gdUnit4 6.2.2）專案 group-waterfall 中工作（Windows），目前分支 test/eating。這是軟體工程課的 Waterfall + AI 期末專題：測試已經先寫好，你的任務是實作程式讓測試通過。

## 任務
實作進食與食物預留，讓全部測試通過（目前紅燈的是 tests/human/integration/interfaces_test.gd、tests/agent/unit/colonist/eating_test.gd、food_reservation_test.gd、tests/agent/unit/control/self_care_test.gd、task_dispatcher_test.gd 的新情境、tests/agent/integration/ac_b_scenarios_test.gd）。

## 規格來源（以這些為準）
- docs/req/SRS.md：FR-COL-10、13、14、24、26、27，FR-CTL-05、06、12，AC-B-01～09
- docs/uml/class-colonist-control.md、state-colonist.md（Eating 狀態與 PR #7 對齊方案）、seq-command.md

## 已確認的設計決定
1. 開始進食：dispatch() 把 EAT 交給它的殖民者時，先 station.reserveSupply(1)。成功 → 任務 RUNNING、task.reservedSupply = 1，預留物件記在分派器的私有欄位（依 task id）。失敗 → 這項 EAT 設為 CANCELED，不是 WAITING（FR-COL-14、FR-CTL-12），也不中斷任何工作。
2. 進食時間：TaskDispatcher.tick(delta) 推進 RUNNING 中 EAT 的時間（progress 用 0～1 的比例，8 秒 = 1.0）。滿 8 秒時呼叫 settleReservation(taskId, CONSUME)：消耗預留（F −1、R −1）、殖民者飽食度 +12（上限 30，由 Colonist 的 setter 限制）、任務 COMPLETED。未滿 8 秒飽食度不變。tick() 仍不呼叫 dispatch() 或 updateVitals()。
3. settleReservation(taskId, outcome) 回傳 bool：CONSUME 呼叫 station.consumeSupply，RELEASE 呼叫 station.releaseSupply；沒有可結算的預留（已結算過、或從未預留）時回傳 false，F、R 不變。結算後 task.reservedSupply = 0。
4. 釋放預留：進食中的 EAT 被 cancelTask() 取消，或殖民者死亡（下一次 dispatch() 的死亡處理取消他的 EAT）時，呼叫 settleReservation(taskId, RELEASE)；飽食度不變。
5. 中斷：
   - 殖民者自己的 QUEUED EAT 可以中斷他正在做的任何一般工作（和 REST 一樣，FR-COL-14），但要先預留成功；預留失敗就取消 EAT、不中斷。
   - 自我照顧任務彼此不互相中斷（FR-CTL-06）：進食中產生的 REST 要等進食完成；休息中產生的 EAT 也要等休息完成。崩潰也不中斷進食（state-colonist.md PR #7 對齊方案）。
   - 殖民者同時有 QUEUED 的 EAT 和 REST 時，依建立先後（creationOrder）。
6. 這次不做：選效率最高的人、指定殖民者死亡改 WAITING、移動、一般工作的進度推進、農田操作者的解除。

## 限制
- 不可以修改 tests/ 底下任何檔案。如果你認為測試有錯，停下來說明原因，不要改測試，也不要為了特定測試輸入寫特例。
- 只改 src/control/ 與 src/colonist/ 底下的檔案；Station 的預留 API（reserveSupply、consumeSupply、releaseSupply、getSupply）照現有的用，不要改 src/station/。
- 不要新增 UML 沒有的公開方法或欄位（settleReservation 改回傳 bool 已確認）；輔助用的請用底線開頭的私有名稱。
- 規則數值（8 秒、+12、預留 1 單位）寫成具名常數並附 FR 編號。
- 檔案換行保持 LF。不要 commit 或 push。

## 執行測試
& .\addons\gdUnit4\runtest.cmd --godot_binary "C:\Users\onnom\OneDrive\文件\Software Engineering\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" -a res://tests -c

## 完成後回報
1. 測試結果（Overall Summary 那行）
2. 改了哪些檔案、每段邏輯和常數對應哪條 FR
3. 你在規格中發現的不清楚之處，以及你自己做的決定（特別標出沒有測試覆蓋的行為）
```

### Agent 回報（摘要）

- 107 個測試全過；只改 `src/control/task_dispatcher.gd`。新增常數 `EAT_RESERVED_FOOD` 1（FR-COL-10、26）、`EAT_DURATION_SECONDS` 8.0（FR-COL-10）、`EAT_SATIETY_GAIN` 12（FR-COL-10，上限由 Colonist setter 限制）；私有欄位 `_foodReservations`。
- `settleReservation()` 只結算預留，不改飽食度與任務狀態；`tick()` 滿 8 秒且 CONSUME 成功才 +12 並完成；`cancelTask()` 與死亡處理會 RELEASE。
- 自我照顧依建立先後選擇；EAT 開始前預留，失敗就取消再試下一項；閒置分派與中斷判斷共用同一組輔助函式；中斷只檢查做一般工作的人，所以進食不會被休息或崩潰打斷。
- 自行決定（⚠️ 為沒有測試）：⚠️ 可用量 0 時，忙碌中殖民者排隊的 EAT 要輪到時才取消；⚠️ PAUSED 的 EAT／REST 也會再分派（修好 PR #30 審查指出的「REST 暫停後卡住」），EAT 恢復時沿用原預留；⚠️ 死者在下一次 dispatch() 前 tick 不推進進食；⚠️ 外部提早 CONSUME 會扣食物但不加飽食度，第 8 秒時任務改 CANCELED；⚠️ 不合法的 outcome 回傳 false；⚠️ 崩潰中閒置的殖民者若 EAT 比 REST 早建立，會先吃再休息。與 seq-command.md 不一致（完成由分派器計時）；FR-COL-13 補充後的自動重新評估由呼叫端再呼叫 checkSelfCare()。

## 審查結果

審查人：張晏碩（Claude 協助）。

- `git diff` 確認只改 `task_dispatcher.gd`，測試與 `src/station/` 未修改。
- Claude 把檔案放到最新 main 上獨立重跑：107 個測試全過。
- 手動 mutation：
  - 進食時間 8 秒改 7 秒 → TC-COL-10、AC-B-01、06 失敗 ✅
  - 飽食度 +12 改 +11 → TC-IF-01（人寫）、TC-COL-10、14、25、AC-B-01、03 失敗 ✅
  - 釋放預留改成消耗 → TC-COL-25、AC-B-04、09 失敗 ✅
  - 自我照顧也能中斷自我照顧 → 測試卡在無限迴圈直到逾時（和 B4b「同優先度也中斷」同樣的現象）
- 結果：**接受**（程式碼未修改）。PAUSED 的自我照顧可以再分派，順帶修好 PR #30 審查指出的 REST 卡住問題，但沒有測試，B5b 補。主迴圈每次 `tick()` 後先 `checkSelfCare()` 再 `dispatch()`，即可滿足 FR-COL-13 的重新評估（SDS 4.1 寫明）。
