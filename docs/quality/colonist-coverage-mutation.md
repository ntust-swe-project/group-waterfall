# 核心模組 Colonist 的 coverage 與 mutation score

期末要求對核心模組量 coverage 和 mutation score，人寫與 agent 寫的測試分開算。兩人在 2026-12-18 決定核心模組是 Colonist（`src/colonist/colonist.gd`）。

- 量測日期：2026-12-22，main `a24ba2c`（PR #31 合併後），整個 `tests/` 107 個測試全過。
- 測試分組：人寫 `tests/human`（15 個檔案、36 個測試）、agent `tests/agent`（27 個檔案、71 個測試）、全部 `tests`。
- 工具：`tools/mini_coverage.py`（行 coverage）、`tools/mini_mutate.py`（mutation）、`tools/merge_mutation.py`（合併平行執行的結果）。三支都是 Claude Code（agent）寫的，經施家瑋審查後放進 repo（`AI_LOG_A #81`）。PIT、mutmut、Stryker 都不支援 GDScript；Godot 4 的 coverage 工具要改過的引擎或還在 alpha，所以自己寫。
- 原始結果：[`2026-12-22/`](2026-12-22/)（每個 mutant 的位置、運算子與人寫／agent 各自的結果都在 `mutation.json`）。

## Coverage（行 coverage）

| 檔案 | 可執行行 | 人寫 | agent | 全部 |
| --- | --- | --- | --- | --- |
| `colonist.gd`（核心模組） | 122 | 112（**91.8%**） | 114（**93.4%**） | 120（**98.4%**） |
| `colonist_factory.gd` | 9 | 100% | 0% | 100% |
| `colonist_roster.gd` | 2 | 100% | 100% | 100% |
| `src/colonist/` 合計 | 133 | 92.5% | 87.2% | 98.5% |

**可執行行**：函式與屬性 getter／setter 內的敘述。宣告、註解、`else`／`elif`、match 的分支標籤、多行敘述的續行都不算，所以 `elif` 的條件沒有量到。這是行 coverage，不是分支 coverage。

全部測試都沒跑到的 2 行：
- L206：`receiveCrisis()` 的持續時間 ≤ 0 時，馬上呼叫 `endCrisisEffect()`。
- L344：危機扣血把殖民者扣死後，同一個 tick 不再加壓力的 `return`。

## Mutation score

運算子：比較（`<`↔`<=`、`>`↔`>=`、`==`↔`!=`）、`and`↔`or`、四則運算互換、`+=`↔`-=`、`true`↔`false`、`maxf`↔`minf`、數字常數加一點、刪除敘述。共 186 個 mutant，沒有編譯失敗的。

每個 mutant 只跑一次整個 `tests/`，再看失敗的測試檔在 `tests/human` 還是 `tests/agent` 底下，分別記到那一組。整次逾時的 mutant，會用各組的資料夾分開重跑。

| 測試 | killed | timeout | survived | **mutation score** | 扣掉 12 個等價 mutant |
| --- | --- | --- | --- | --- | --- |
| 人寫 `tests/human` | 122 | 13 | 51 | **72.6%** | 77.6%（135／174） |
| agent `tests/agent` | 76 | 8 | 102 | **45.2%** | 48.3%（84／174） |
| 全部 `tests` | 140 | 13 | 33 | **82.3%** | 87.9%（153／174） |

- mutation score =（killed + timeout）÷（killed + timeout + survived）。13 個 timeout 都逐一確認是無限迴圈（例如危機永遠不結束，`_secondsToNextTick()` 一直回傳 0），也就是測試有發現改動，所以算被抓到。
- 只有人寫測試抓到的有 69 個，只有 agent 測試抓到的有 18 個。B2、B3 的生命數值、崩潰與死亡（`updateVitals()` 的各種計時器）主要由人寫測試負責；agent 測試多半在測分派與進食，只是順便呼叫到 Colonist。
- 工具不會自動判斷等價 mutant，下面的分類是人工判斷的。

### 存活的 33 個 mutant

**等價 mutant（12 個，測試不可能抓到）**

| # | 位置 | 改動 | 為什麼等價 |
| --- | --- | --- | --- |
| 31 | L73 | `MIN_EFFICIENCY` 0.0 → 0.1 | 照現在的數值，效率最低只到 20%，碰不到下限（PR #18 已說明 TC-COL-20 的下限不測） |
| 23、61、164、182 | L53、L182、L346、L368 | `_TIME_EPSILON` 1e-6 → 1.1e-6；比較時多算或少算百萬分之一秒 | 只差 1e-6 秒，所有時間都遠大於這個值 |
| 58、59 | L179 | `elapsedSeconds <= 0.0` → `< 0.0`；`or` → `and` | 時間是 0 或殖民者已死時，下面的 `while` 本來就一次都不會跑 |
| 82～85 | L214～215 | `endCrisisEffect()` 不歸零 `_crisisRemainingSeconds`、`_crisisTickSeconds` | 危機結束後這兩個值只在 `_crisisActive()` 時才會被讀，下一次 `receiveCrisis()` 也會重設 |
| 185 | L373 | `_consume()` 的 `maxf` → `minf` | 到期時剩下的時間只有 0 或負的極小值，兩種寫法結果相同 |

**缺少測試的地方（12 個，可以補測試）**

| # | 位置 | 缺的測試 | 需求 |
| --- | --- | --- | --- |
| 67、73 | L199、L203 | 危機進行中又收到危機：保留較高的等級，扣血計時從頭算 | FR-COL-19、SDS（PR #7 的決定） |
| 70、77、78、79 | L202、L205～206 | 持續時間 ≤ 0 的危機要立刻結束 | FR-COL-19 |
| 120、122 | L298 | 危機影響 D = 0（耐受性 ≥ 危機等級）時，休息仍可回血 | FR-COL-12、18 |
| 144、145 | L324 | 飽食度從 0 回升後，餓死的倒數重新計算 | FR-COL-06 |
| 93 | L244 | `pauseCurrentTask()` 之後 `currentTask` 為 null（分派器的測試都會馬上指派新工作，蓋過這個值） | FR-CTL-05、07 |
| 186 | L373 | `_consume()` 的下限改成 0.1 時，每個 tick 多算 0.1 秒，時間一長會漂移 | — |

**只影響計算步長（9 個：#124、128、129、130、132、133、134、136、138）**：`_secondsToNextTick()` 只決定一次往前推進幾秒。算錯時，只有在單次 `updateVitals()` 跨過兩個以上週期時結果才會不同，而現有測試的單次呼叫都沒那麼長。補一個「一次呼叫 60 秒和分 60 次各 1 秒，結果相同」的測試就能抓到。

## 重現方法

工具會直接修改目標檔，所以要在專案的**暫存複本**上跑（例如 `git worktree add`）。

```powershell
# coverage：三組各跑一次
python -I tools/mini_coverage.py <複本> <Godot_console.exe> res://tests/human res://src/colonist --json coverage-human.json
python -I tools/mini_coverage.py <複本> <Godot_console.exe> res://tests/agent res://src/colonist --json coverage-agent.json
python -I tools/mini_coverage.py <複本> <Godot_console.exe> res://tests res://src/colonist --json coverage-all.json

# mutation：一次跑完，人寫、agent 分開算
python -I tools/mini_mutate.py <複本> res://src/colonist/colonist.gd res://tests <Godot_console.exe> --split res://tests/human,res://tests/agent --json mutation.json
```

- 單一程序要跑 186 次測試（每次約 9 秒），大約半小時。這次用 `--shard 1/4`～`4/4` 在 4 份複本上平行跑，約 10 分鐘，再用 `tools/merge_mutation.py` 合併。
- 平行執行時，每份複本的 `project.godot` 要設不同的 `application/config/custom_user_dir_name`（並開啟 `use_custom_user_dir`）。否則 `config_test`、`nfr_test` 會寫到同一個 `user://` 檔案而互相干擾，讓 mutant 看起來像被抓到。這只改暫存複本，不改 repo。
- 本機 Godot 4.7.2、gdUnit4（`addons/gdUnit4`）、Python 3。測試指令和 gdUnit4 的 `runtest.cmd` 一樣，加上 `--remote-debug tcp://127.0.0.1:0`，避免執行錯誤時停在除錯器裡。
