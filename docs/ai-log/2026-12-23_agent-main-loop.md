# Agent PR：主迴圈 GameSession、維修與建造完成、操作者規則（AI_LOG_B #59、#100）

- 日期：2026-12-23
- 工具：Claude Code，模型：Claude Opus 5.5
- 分支：feat/main-loop（PR B6，接在 B5b 與施家瑋 PR #34 的 TC-IF-02 測試之上）
- 測試：session 1（agent 起草，兩輪審查後追加）
- 實作：session 2（全新 session，兩輪）
- PR：#36

## 範圍

- 新類別 `GameSession`（`src/core/game_session.gd`）：開新局時建立 `GameClock`、3 名殖民者、分派器並接好；`step(delta)` 依序呼叫 `clock.tick()` → 每名殖民者 `updateVitals()` → `dispatcher.tick()` → 每名殖民者 `checkSelfCare()` → `dispatch()`，遊戲在 `clock.tick()` 途中結束就返回（SDS 4.1 主迴圈、4.3.1）。
- 讓施家瑋 PR #34 的 TC-IF-02 步驟 2、3 變綠：OPERATE 只交給可指派的人工設施；分派器接 `Station.repair_needed` 建立 REPAIR，同一設施只有 1 項（FR-STN-16、23）。
- 審查後追加：BUILD、REPAIR 的工作進度（基本工作量 10 秒，每秒增加效率 ÷ 10，完成時呼叫 `completeRepair()`／`completeBuild()`，SDS 決定的初值）；目標農田已有操作者時只交給那位操作者；操作者被取消、死亡或被一般工作中斷時釋放，被休息或進食中斷時保留（FR-STN-06）；指定殖民者時只有 OPERATE 記錄操作者，BUILD／REPAIR 不要求設施能運作；取消 BUILD 呼叫 `cancelBuild()`（FR-STN-22）；玩家不能對已有維修工作的設施再下 REPAIR（FR-STN-23）。
- 不做：畫面與 UI 測試（TC-CTL-01、07、TC-UI-01～04、TC-ACB-10 標為未執行）、移動。

## 測試（session 1）

- 第 1 輪：`game_session_test.gd` 5 個測試（開局接線、主迴圈推進生命數值、餓了會去吃、受損會去修、結束後不動）；`station_dispatch_test.gd` 追加 REPAIR 去重、OPERATE 記錄操作者。agent 先在暫存副本寫臨時實作，確認測試可通過，並指出 5 個設計缺口（維修不會完成、自動分派的操作者不釋放、被中斷的 OPERATE 可能卡住、取消 REPAIR 後不重建、遊戲途中結束仍推進）。
- 第 2 輪（依審查決定）：維修完成、建造完成、被中斷的 OPERATE 回到原操作者、遊戲途中結束不推進。
- 第 3 輪（實作 agent 指出 4 個缺口後）：被一般工作中斷時釋放操作者、指定殖民者維修不設操作者、取消建造釋放預留、不能重複下 REPAIR。

## 實作（session 2）

- 第 1 輪：實作 `GameSession`、`requestRepair()`（UML 的 class-station-crisis、seq-crisis 已指定此名稱）、工作進度、OPERATE 檢查與等待原因（「目標設施不需要人工操作」「目標設施已有其他操作者」）、取消與死亡時釋放操作者。agent 主動以暫存腳本找出 4 個超出決定的缺口（見第 3 輪測試）。
- 第 2 輪：修正那 4 項。agent 自行決定（沒有測試）：先休息再被派去其他一般工作也會釋放操作者；被同一農田的另一項 OPERATE 中斷時保留；目標不存在的 REPAIR 不算重複；取消已完成的 BUILD 不拆設施。

## 審查結果

審查人：張晏碩（Claude 協助）。

- 測試與實作分開 session；實作未修改測試。
- Claude 將檔案放到最新 main（含 PR #34）上獨立重跑：136 個測試全過。
- 手動 mutation：拿掉「clock.tick() 後已結束就返回」→ test_step_stops_when_game_ends_mid_tick 失敗 ✅；拿掉 `cancelBuild()` → test_cancel_build_releases_reservation 失敗 ✅；維修工作量 10 秒改 9 秒 → test_repair_completes 失敗 ✅。
- PR #35 審查後（AI_LOG_B #101）：收入施家瑋提供的 2 個測試（一忙一閒搶最後一份食物、甲死後改派的乙不被踢掉），`_assignSelfCareToIdleOwners()` 改成忙碌與閒置的擁有者一起依建立先後處理（FR-CTL-06），142 個測試全過。
- 結果：**接受**。已知限制：同一工地可以下兩項 BUILD（SRS 未規定，agent 建議比照 REPAIR 擋掉，時間不足未做）；指定的操作者被叫走後可能被別人接手；取消 REPAIR 後損壞 100% 的設施不會再自動建立維修；沒有移動與畫面。
