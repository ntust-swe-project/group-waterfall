# Agent PR：PR #30、#31 審查後續（AI_LOG_B #57、#58）

- 日期：2026-12-23
- 工具：Claude Code，模型：Claude Opus 5.5
- 分支：test/dispatch-followups（PR B5b）
- 測試：session 1（agent 起草，其中 5 個測試照抄審查人施家瑋在 PR #30、#31 的留言，檔案中已註明；這 5 個由施家瑋的 Claude 起草、施家瑋確認，算 agent 測試）
- 實作：session 2（全新 session）
- PR：#35

## 範圍

施家瑋在 PR #30、#31 審查時找出的缺口：
- 改程式：閒置的人裡選效率最高的（SDS 4.1.2 步驟 4、FR-CTL-11），同分取 colonists 陣列中較前面的人；不同殖民者的自我照顧依建立先後（FR-CTL-06）；指定的殖民者死亡時工作變 WAITING（原因「指定的殖民者已死亡」，SDS 4.1.2 第 8 點），包括延遲中、排隊中；指定工作取消或指定者死亡時解除農田操作者（FR-STN-06）。
- 只補測試（現在的實作已正確）：只高 1 級也中斷、崩潰的人不因中斷拿到工作、一次中斷兩個人（PR #30）；死亡後 dispatch() 前的 tick() 不能吃完、暫停的 EAT 保留預留（PR #31）；結算後 reservedSupply 歸零、不合法的 outcome 回傳 false；暫停的 REST 會再分派。
- PR #30 提供的「死者被指定的工作由別人接」測試沒有收入，與 SDS 4.1.2 第 8 點相反。

## Session 1：起草測試

Prompt 重點：照抄審查人的 5 段測試並註明來源；補 food_reservation_test 的斷言；新增 test_paused_rest_is_resumed、test_most_efficient_idle_colonist_is_chosen、test_self_care_across_colonists_by_creation_order、test_requested_colonist_dead_task_waits、test_operator_released_on_cancel；不得改 src/、不改既有情境、LF、不 commit。

回報：117 個測試、4 個失敗（新規則的 4 個測試）；審查人的 5 個測試、補斷言與暫停 REST 測試現在就通過（行為已正確、只是沒有測試）。agent 主動在死亡情境連續 dispatch() 兩次，確認 WAITING 不會因農田可用又退回排隊；取消情境分「分派前」與「操作中」兩種。審查後追加「延遲中死亡」情境（失敗：工作延遲後變 QUEUED 但仍指定給死者，永遠沒人接）。

## Session 2：實作

Prompt 重點：只改 task_dispatcher.gd；閒置分派改成照任務順序逐項挑人；指定者死亡（任何未結束狀態）變 WAITING 並解除操作者；取消時解除操作者，被休息或進食中斷時保留；不改測試、不加 UML 以外的公開方法、LF、不 commit。

回報：117 個測試全過。新增常數 WAITING_REASON_REQUESTED_COLONIST_DEAD；移除不再需要的 _nextNormalTaskFor()、_hasTaskInProgress()。自行決定（都沒有測試）：只在農田操作者仍是被指定的那個人時才解除（避免甲的舊工作把後來改派的乙踢掉）；指定者死亡的工作保留進度並一直 WAITING 直到玩家取消；BUILD、REPAIR 有指定時同樣處理；設施不能用的 OPERATE 維持「有人可接時才標 WAITING」。agent 指出仍未處理：兩名忙碌者被各自的 EAT 中斷時，搶最後一份食物仍依 colonists 順序，不是建立先後（FR-CTL-06 落差）；指定工作完成後不解除操作者。

## 審查結果

審查人：張晏碩（Claude 協助）。

- `git diff` 確認只改 task_dispatcher.gd，測試未修改。
- Claude 將檔案放到最新 main 上獨立重跑：117 個測試全過。
- 手動 mutation：拿掉解除操作者 → test_requested_colonist_dead_task_waits、test_operator_released_on_cancel 失敗 ✅；效率改成固定 1.0 → test_most_efficient_idle_colonist_is_chosen 失敗 ✅。
- 結果：**接受**（程式碼未修改）。「忙碌者之間的自我照顧仍依陣列順序」與「中斷時保留操作者沒有測試」記入 SDS 待決與報告的已知限制。SDS 4.1.2 步驟 4 的「編號小」改寫成「colonists 中較前面的人」。
