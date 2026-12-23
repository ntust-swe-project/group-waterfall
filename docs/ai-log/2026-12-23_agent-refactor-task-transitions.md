# Agent 重構：Task 狀態轉換封裝與函式改名（AI_LOG_B #103）

- 日期：2026-12-23
- 工具：Claude Code，模型：Claude Opus 5.5（張晏碩以 /model 確認）
- 分支：refactor/task-transitions
- 性質：期末要求的「交給 agent 的重構」；IDE 手動重構由施家瑋完成（PR #29，ColonistRoster，重複程式碼）

## Code smell

1. 封裝被破壞（Inappropriate Intimacy）：SDS 4.1.1 規定 Task 的狀態只由 Task 自己的方法轉換，但 `task_dispatcher.gd` 有 5 處直接寫 `task.status`（施家瑋在 PR #30 審查指出）。
2. 名稱與行為不符：`_assignSelfCareToIdleOwners()` 自 PR #35 審查後也處理忙碌的擁有者（施家瑋在 PR #36 審查指出）。

## Prompt 重點

行為不變、不得修改 tests/；先跑一次全部測試記錄結果；在 Task 補狀態轉換方法，只處理合法的來源狀態，把直接寫入改成呼叫方法；改名並更新所有呼叫與註解；每改一類就跑一次測試；回報前後結果、每一處的改法、新增方法、為避免改變行為而保留的地方。

## Agent 回報（摘要）

| 位置（重構前） | 原本 | 改成 |
| --- | --- | --- |
| `tick()` | 延遲結束設 QUEUED | `task.activate()`（PENDING_DELAY → QUEUED） |
| `_addTask()` | 建立後設初始狀態 | `Task.new(kind, status)`（`_init` 新增選填參數，預設 QUEUED） |
| `_assign()` | 設 RUNNING、清空等待原因 | `task.start()`（QUEUED／WAITING → RUNNING） |
| `_releaseTasksOfDeadColonists()` | 退回 QUEUED | `task.requeue()`（PAUSED → QUEUED，保留進度） |
| `_isTargetReady()` | WAITING 改回 QUEUED、清空原因 | `task.stopWaiting()`（WAITING → QUEUED） |

- `colonist.gd` 本來就透過 `pause()`、`complete()` 轉換，沒有改。
- 為了不改變行為而保留：`requeue()` 與 `stopWaiting()` 不合併（只有後者清空等待原因）；`complete()`、`cancel()` 不加來源狀態檢查；`status` 仍是公開變數（測試會直接設定）。
- 重構前、改完封裝、改名後三次都是 146 個測試全過。

## 審查結果

審查人：張晏碩（Claude 協助）。

- `git diff` 確認只改 `task.gd`、`task_dispatcher.gd`，測試未修改。
- Claude 在最新 main（`e0421ae`）上獨立重跑：146 個測試全過；搜尋 `src/` 已無外部 `.status =` 寫入。
- 結果：**接受**。新增的 4 個方法與 `Task.new(kind, status)` 寫入 SDS 4.1.1 與 UML。
- 同一分支另有一個人工 commit：更新 `station_dispatch_test.gd` 開頭與兩處「目前 main 會失敗」的過時註解（施家瑋 PR #36 審查建議），只改註解。

## 審查後補充（PR #38）

- 施家瑋審查指出 `activate()`、`start()`、`requeue()`、`stopWaiting()` 沒有直接的測試，並提供 `tests/agent/unit/control/task_transitions_test.gd`（AI 起草、施家瑋確認）。張晏碩照抄收入，未修改斷言。
- 收入後全套 148 個測試全過。Claude 另做 3 個人工突變（`start()` 不檢查來源狀態、`stopWaiting()` 不清空等待原因、`requeue()` 接受 RUNNING），新測試都會失敗。
- `complete()`、`cancel()` 仍未檢查來源狀態，記入 SDS 附錄 A 第 14 條。
