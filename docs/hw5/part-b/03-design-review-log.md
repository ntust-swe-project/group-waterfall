# 附錄 A 設計審查紀錄（草案，待組內確認）

> 決定與理由由 AI 協助起草，需組內確認或改寫；團隊擁有每個設計決定。
> 編號與 `02-agent-output.md` 的 issue 編號一致。草案：接受 10 條、拒絕 4 條；第 1、9 條已實作並跑過單元測試。
> 動到第 3 章 D1～D4 的條目，理由與第 3 章一致；需要回頭改第 3 章文字的，在最後一節列出。

| # | AI agent 建議 | 設計原則 | 決定 | 理由 | 證據 |
| --- | --- | --- | --- | --- | --- |
| 1 | 物資預留依「數量」結算，「每筆只結算一次」由 TaskDispatcher 在外面檢查；改成 reserveSupply() 回傳 SupplyReservation 物件，consume／release 收這個物件並拒絕已結算的預留 | 資訊隱藏、耦合（涉及 D1） | 接受（已實作） | 這條是在補強 D1，不是推翻 D1：D1 要保證「同一筆物資不會被重複占用」，但 4.2 寫 completeBuild() 會 consume，IF-03 又讓 TaskDispatcher 呼叫 consumeSupply()，兩條路都走時第二次 consume 只檢查 reserved ≥ amount，會吃掉別人的進食預留。把一次性檢查收進 SupplyStock，不變量才真的只在一處維護。 | branch feat/hw5-supply-reservation（待推上 repo）；測試 test_reservation_cannot_be_settled_twice 等 4 個；改回原設計時 2 個測試失敗，修正後 4/4 通過（Godot 4.7.2 + gdUnit4 6.2.2） |
| 2 | Station 與 TaskDispatcher 互相依賴；Station 改發 repair_needed signal，requestBuild() 回傳設施，由 TaskDispatcher 自己建 BUILD 工作，讓依賴變單向 | 耦合、DIP | 接受 | 4.2 已把這個雙向依賴列為「已知的耦合點」；改成 signal 後 D1 不變（外部仍只經 Station 改設施與物資），但 Station 可以不靠 TaskDispatcher 單獨測 dailyDecay() 與 damageFacilities()，開局建構順序也不會有一邊是 null。需與 Component 1 負責人確認 IF-03 的寫法。 | 待實作；建議測試 test_station_works_without_dispatcher_and_signals_repair |
| 3 | 「同一設施只有一項有效維修工作」需要 Task 的狀態，卻由 Station 判斷；改由 TaskDispatcher.requestRepair(facility) 負責去重 | 資訊隱藏、內聚 | 接受 | 「未完成且未取消」是 Task.status，Task 由 TaskDispatcher 管；若 Station 自己記旗標，維修被取消時旗標不會清掉，設施會一路壞到 100%。和第 2 條一起做。 | 待實作；建議測試 test_repair_request_is_idempotent_until_canceled |
| 4 | Station 有 20 個公開方法、四種呼叫端；改成注入 StationStatus、CrisisTargets、SupplyPort、ConstructionPort 等窄介面 | ISP、SRP、內聚（涉及 D1） | 拒絕 | 與第 3 章 D1 一致：Station 方法多、有 god class 風險是我們已知並接受的取捨，換到的是物資與損壞只有一個入口。兩人的課程專案加 4 個轉手的 view 類別，等於每個方法再包一層，成本大於好處；呼叫端只能用哪些方法，改由 4.2 的介面表與 code review 把關。 | 第 3 章 D1「取捨」欄 |
| 5 | produce()、isAssignable() 只存在部分子類別，呼叫端要判斷類別；改在 Facility 宣告預設實作（回傳 0／false）並加 countsAsAutomation()，由 Station.collectProduction() 統一加總 | LSP、OCP（涉及 D2） | 接受 | 不推翻 D2，繼續用繼承分三類；只是把 D2 自己列的缺點「呼叫端要先判斷設施類別」補掉，也符合 D2 理由裡寫的「三個子類別可以互相替換（LSP）」。AI 另外指出目前設計沒有任何方法呼叫 produce()，每日產出由誰收要補寫。 | 待實作；建議測試 test_every_facility_answers_produce_and_isAssignable；第 3 章 D2 取捨欄要更新 |
| 6 | Facility.neighbors() 需要地圖，會讓 Facility 反向依賴 Station；改成 Station.getNeighbors(facility) | 耦合、資訊隱藏（Law of Demeter，涉及 D1） | 接受 | 與 D1 一致：地圖與設施集合本來就只在 Station，鄰接計算放在 Station 才不用讓 Facility 持有 Station；隕石撞擊也不必自己走訪設施。順便補寫鄰接是 4 方向還是 8 方向。 | 待實作；建議測試 test_neighbors_come_from_station_and_skip_unbuilt |
| 7 | get*Facilities() 與 IF-05 直接回傳可修改的 Facility，呼叫端可以繞過 Station 呼叫 takeDamage()；改回傳唯讀 FacilityView，或把 mutator 改成底線開頭 | 資訊隱藏（涉及 D1） | 拒絕 | 與 D1 一致：「其他元件不直接呼叫 Facility.takeDamage()」在 D1 是設計規則，靠 code review 與 4.2 的介面說明把關；每次查詢都複製一份 FacilityView，危機挑目標後還要用 id 對回原物件，增加的轉換比它防的錯更容易出錯。 | 第 3 章 D1；4.2 元件介面 IF-05 |
| 8 | FR-STN-18 單一事件上限要用到係數 k（20 / k），卻由三種危機各自計算；改由 Station.damageFacilities() 依設定檔的單次下降上限自動削減並回傳實際損壞 | 資訊隱藏、內聚（涉及 D4） | 拒絕（交組內與客戶決定） | D4 是人類擁有的決定：超過上限時要怎麼削減（平均分攤、先削相鄰設施、或直接不讓危機抽到這麼大），會改變每次危機的手感，屬於遊戲手感與客戶需求的解讀，依第 3 章不交給 AI 決定。AI 指出「k 改了上限要跟著改」這點正確，先記為待組內與客戶討論的問題。 | 第 3 章 D4「不交給 AI agent 決定的原因」 |
| 9 | Crisis.apply() 沒有參數也沒有回傳值，拿不到種子亂數、也無法回報「沒有目標」；改成 apply(ctx) -> bool | DIP、耦合 | 接受（已實作） | 4.3 規定「沒有目標時改抽其他危機」與「所有隨機決策都用 seed 產生器」（NFR-08），但現在的簽名讓這兩條沒地方執行；改簽名成本小。 | branch feat/hw5-crisis-apply（待推上 repo）；repo 原本沒有 Crisis 類別，這條是建立最小骨架（skeleton），不是改既有程式：src/crisis/crisis.gd、src/crisis/crisis_context.gd、src/crisis/equipment_failure.gd；測試 tests/unit/crisis/crisis_apply_test.gd 的 test_equipment_failure_without_target_reports_false 與 test_equipment_failure_is_deterministic_for_same_seed，2/2 通過；把無目標時的 return false 改成 return true 時第一個測試失敗（1 失敗、1 通過），還原後 2/2 通過（Godot 4.7.2 + gdUnit4 6.2.2，輸出見 05-test-run-crisis.log）。AI 建議的單一測試依賴 TestFactory 與 Wave，repo 裡都沒有，故改寫成直接注入 CrisisContext，並拆成「無目標回傳 false」與「同 seed 結果相同」兩個測試。 |
| 10 | Wave.trigger() 要在每個事件後呼叫 GameClock.checkFailure() 並通知 UI，形成 GameClock → CrisisManager → Wave → GameClock 的循環；改傳 should_stop callback 並發 crisis_applied signal | 耦合、DIP | 接受 | 「GameClock 不直接操作 Wave」與「每個事件後立即 checkFailure 並 break」同時成立就需要這個 callback；循環依賴目前沒畫在類別圖上，改完類別圖要補。 | 待實作；建議測試 test_wave_stops_after_event_that_ends_game |
| 11 | GameClock 職責太多；抽出純函式 FailureRules.evaluate()，並把 startNewGame() 與結算組裝移到 GameSession | SRP、內聚、耦合 | 部分接受 | 接受 FailureRules：25% 剛好不觸發、119 秒不觸發這些邊界是 FR-CORE-08～10 的驗收重點，純函式才好測。不接受 GameSession：多一個組裝類別對單一場景的小遊戲沒有換到新的可測性。 | 待實作；建議測試 test_failure_rule_boundaries |
| 12 | CrisisManager 同時排程、算係數、收集指標、寫檔；抽出 CoefficientPolicy 與 DebugLogSink，onDayEnd(d, metrics) 由呼叫端傳指標 | SRP、DIP | 拒絕（實作時再評估） | 4.3 已決定 rawTarget 的具體公式留到實作時依試玩決定（NFR-10），現在先拆出 CoefficientPolicy 等於替還沒定的公式設計介面（YAGNI）。實作時若公式變複雜再拆。 | 4.3 工作流程第 2 點「具體公式留到實作時決定」 |
| 13 | Colonist 的 hp、isAlive、isCollapsed、currentCrisisImpact 都是公開可寫，存活人數在三個地方各算一次；改私有欄位加 getter，並由 ColonistRoster.aliveCount() 統一提供 | 資訊隱藏、內聚 | 接受（待 Component 1 負責人確認） | 存活人數同時用在 FR-CORE-10 失敗判定與 FR-CRI-11 發展評估，算法一旦分歧兩邊結果會不一致；改成單一來源成本小。屬 Component 1，4.1 仍在撰寫，由負責人確認後一起寫入。 | 待實作；建議測試 test_alive_state_only_changes_through_vitals |
| 14 | Colonist、TaskDispatcher、Task 三個類別都能改 Task 的狀態，沒有人負責合法的狀態轉換；Task 持有轉換表，只有 TaskDispatcher 呼叫 | 內聚、資訊隱藏 | 接受（待 Component 1 負責人確認） | 例如取消的 BUILD 之後又回報完成，會在 cancelBuild() 已釋放預留後再呼叫 completeBuild()（與第 1 條同一類問題）。順便決定 Task 要存 Facility 參照還是 targetId。屬 Component 1，由負責人確認。 | 待實作；建議測試 test_terminal_task_states_are_final |

## 需要回頭更新的地方（給 SDS 作者）

- **第 3 章 D1**：方法簽名改成 reserveSupply() 回傳 SupplyReservation（#1）；Station 改發 repair_needed signal（#2）。D1 的決定本身不變。
- **第 3 章 D2**：取捨欄「產出 produce() 與可指派 isAssignable() 只在部分子類別，呼叫端要先判斷設施類別」在 #5 接受後不再成立，要改寫。
- **第 3 章 D4**：#8 交組內與客戶決定，D4 不變。
- **4.2／4.3 與類別圖**：#1、#2、#3、#5、#6、#9、#10 會改到方法簽名與關聯；Component 1（#13、#14）請 4.1 負責人確認。
