# 追溯表（需求 ↔ UML）

- **負責人**：施家瑋（A）；張晏碩負責的需求（`FR-COL`、`FR-CTL`、`UI`、`IF-01`、`02`、`04`）由施家瑋依張晏碩各圖開頭的「對應需求」整理，**待張晏碩在 PR #7 檢查**
- **依據**：SRS v1.0（tag `srs-v1.0`）
- **版本**：uml-v1.2（2026-12-23），A 負責的列依期末實作更新；B 負責的列未變動
- 用途：確認每條需求都有對應的設計，也確認設計裡沒有 SRS 沒要求的東西。

## A 負責的需求

| 需求 | 對應的 UML 元素 | 圖 |
| --- | --- | --- |
| `FR-CORE-01` | GameClock.startNewGame()、day、tick() | [`class-station-crisis`](class-station-crisis.md) |
| `FR-CORE-02` | GameClock.secondsInDay、tick()；GameConfig.dayLengthSeconds | [`class-station-crisis`](class-station-crisis.md) |
| `FR-CORE-03` | GameClock.day → 使用者介面（IF-06） | [`class-station-crisis`](class-station-crisis.md) |
| `FR-CORE-04` | IF-06 不提供剩餘時間 | [`class-station-crisis`](class-station-crisis.md) |
| `FR-CORE-05` | GameClock.endGame(WON) | [`class-station-crisis`](class-station-crisis.md) |
| `FR-CORE-06` | GameClock.checkFailure()：每一幀、每個危機事件後（CrisisManager.stopCheck）與換日損壞後執行 | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |
| `FR-CORE-07` | FailReason（只有 3 個值） | [`class-station-crisis`](class-station-crisis.md) |
| `FR-CORE-08` | GameClock.checkFailure() ← Station.integrity | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |
| `FR-CORE-09` | GameClock.commDownSeconds ← Station.isCommDown() | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |
| `FR-CORE-10` | GameClock.checkFailure()、aliveCount() ← ColonistRoster.aliveCount()（IF-08） | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |
| `FR-CORE-11` | GameClock.endGame() ..> Settlement.fromGame() | [`class-station-crisis`](class-station-crisis.md) |
| `FR-CORE-12` | Settlement.dayReached、GameClock.failReason | [`class-station-crisis`](class-station-crisis.md) |
| `FR-CORE-13` | Settlement 的 4 項指標 | [`class-station-crisis`](class-station-crisis.md) |
| `FR-CORE-14` | Settlement.computeScore()、daysSurvived | [`class-station-crisis`](class-station-crisis.md) |
| `FR-CORE-15` | use case「從結算畫面開始新局」（`UC_RESTART`）；GameClock.startNewGame()：從第 1 天、開局狀態（`FR-STN-21`）重新開始 | [`usecase`](usecase.md)、[`class-station-crisis`](class-station-crisis.md) |
| `FR-CORE-16` | GameClock.tick(delta) 收到乘上倍速的時間；倍速由 `src/ui/main_screen.gd` 保存，不在類別圖中 | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-01` | Station（單一 8×8 地圖）、getFacilityAt()；Facility.position | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-02` | Station.requestBuild() 回傳設施，呼叫端以 TaskDispatcher.submitPlayerTask() 建立 BUILD 工作（IF-03）；Station.completeBuild()、cancelBuild() | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-03` | Station.canBuild()、FacilitySpec.buildCost | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-04` | FacilitySpec.category（為準）→ Facility 子類別；FacilityCategory | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-05` | ManualFacility.operator（0..1）、isAssignable()；Station.assignOperator()、releaseOperator() | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-06` | ManualFacility.produce()：沒有操作者時為 0 | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-07` | AutoFacility（沿用 Facility.produce()，不需要操作者） | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-08` | FacilityCatalog.all()（人工農田、自動化農田、通訊設施、回收站） | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-09` | Facility.produce()、Station.collectProduction() → SupplyStock.add() | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-10` | FacilitySpec.buildCost、outputPerDay；GameConfig.paybackDays | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-11` | FacilitySpec.buildCost ← FacilityCatalog、GameConfig | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-12` | Station.integrity | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-13` | Station.computeIntegrity()（公式見類別圖設計說明） | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |
| `FR-STN-14` | Station.getDamagedFacilities() → 使用者介面（IF-05） | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-15` | Facility.isOperating()（damage < 100） | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-16` | Station.onFacilityDamaged() 發出 repair_needed → TaskDispatcher.requestRepair()；Station.completeRepair() → Facility.repair() | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |
| `FR-STN-17` | Station.dailyDecay()、Facility.neighbors() | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |
| `FR-STN-18` | Station.damageFacilities() 依比例縮小到上限；GameConfig.maxDropPerEvent | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-19` | GameClock.startNewGame() → Station.placeBuilt()（通訊設施） | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-20` | Station.isCommDown() | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-21` | GameConfig.startSupply → SupplyStock.total 初值；GameClock.startNewGame() → Station.placeBuilt() | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-22` | Station.requestBuild()、completeBuild()、cancelBuild() → SupplyStock.reserve()、consume()、release()；SupplyReservation | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-23` | TaskDispatcher.requestRepair()（不重複建立）；Station.onFacilityDamaged() 發出 repair_needed | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |
| `FR-STN-24` | Station *-- SupplyStock（唯一一份）；外部只經 Station 的物資方法存取 | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-25` | Station.collectProduction()、getWaste()；GameConfig.wastePerFacility | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-26` | FacilityCatalog 的回收站（FunctionFacility）；Station.collectProduction()；GameConfig.recyclePerDay | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-27` | Station.wasteHits()、applyWasteDamage() → damageFacilities()；GameClock 換日時呼叫 | [`class-station-crisis`](class-station-crisis.md) |
| `FR-CRI-01` | CrisisManager.scheduleWave()、Wave *-- 1..* Crisis | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |
| `FR-CRI-02` | Wave.triggerSecond ← CrisisRandom.nextFloat() | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |
| `FR-CRI-03` | 觸發前不通知使用者介面 | [`seq-crisis`](seq-crisis.md) |
| `FR-CRI-04` | CrisisManager.baseIntensity(day) | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |
| `FR-CRI-05` | Crisis 的 5 個子類別、CrisisCategory；CrisisManager.pickCrisis() | [`class-station-crisis`](class-station-crisis.md) |
| `FR-CRI-06` | MeteorStrike ..> Station：getBuiltFacilities()、Facility.neighbors()、damageFacilities() | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |
| `FR-CRI-07` | CommInterference ..> Station：getCommFacilities()、damageFacilities() | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |
| `FR-CRI-08` | EquipmentFailure ..> Station：getOperatingFacilities()、damageFacilities() | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |
| `FR-CRI-09` | ColonistDeterioration.level、durationSeconds ..> Colonist（IF-07） | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |
| `FR-CRI-10` | CrisisManager.coefficient、evaluateDevelopment() | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |
| `FR-CRI-11` | DevelopmentMetrics、CrisisManager.currentMetrics() | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |
| `FR-CRI-12` | evaluateDevelopment()：限制在 0.7～1.3 | [`seq-crisis`](seq-crisis.md) |
| `FR-CRI-13` | evaluateDevelopment()：每天最多變 0.1 | [`seq-crisis`](seq-crisis.md) |
| `FR-CRI-14` | writeDebugLog() 只寫檔；UI-11 不含係數 | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |
| `FR-CRI-15` | SolarStorm ..> Station：getOperatingFacilities()、damageFacilities() | [`class-station-crisis`](class-station-crisis.md) |
| `IF-03` | TaskDispatcher ..> Station（建造請求、進食物資、建造／維修完成、取消建造、指派操作者）；Station 的 repair_needed signal 連到 TaskDispatcher.requestRepair() | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |
| `IF-05` | Station → 使用者介面 | [`class-station-crisis`](class-station-crisis.md) |
| `IF-06` | GameClock、Settlement → 使用者介面 | [`class-station-crisis`](class-station-crisis.md) |
| `IF-07` | ColonistDeterioration ..> Colonist | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |
| `IF-08` | GameClock、CrisisManager 讀取 Station、ColonistRoster | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |
| `NFR-07` | GameConfig（設定檔 config/game_config.json）：天數與計分、設施成本與回本天數、開局物資、完整度係數、危機強度與係數上下限；TaskDispatcher.instructionDelaySeconds 與 Colonist 數值目前仍是類別常數（見張晏碩類別圖設計說明第 2 點） | [`class-station-crisis`](class-station-crisis.md)、[`class-colonist-control`](class-colonist-control.md) |
| `NFR-08` | CrisisManager.seed → CrisisRandom；CrisisContext.rng | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |
| `NFR-09` | CrisisManager.writeDebugLog() | [`class-station-crisis`](class-station-crisis.md)、[`seq-crisis`](seq-crisis.md) |

## B 負責的需求

依張晏碩各圖開頭的「對應需求」整理，**待張晏碩檢查**。

| 需求 | 對應的 UML 元素 | 圖 |
| --- | --- | --- |
| `FR-COL-01`～`03`、`FR-COL-15`～`17` | Colonist 的屬性（hp、satiety、stress、三項專長、tolerance、isAlive；setter 限制範圍）；ColonistFactory.createStartingColonists()（FR-COL-17） | [`class-colonist-control`](class-colonist-control.md) |
| `FR-COL-04`～`09`、`FR-COL-11`～`12`、`FR-COL-21` | Colonist.updateVitals()（由 GameSession.step() 每幀呼叫）、calculateEfficiency() | [`class-colonist-control`](class-colonist-control.md)、[`state-colonist`](state-colonist.md) |
| `FR-COL-10`、`FR-COL-13`～`14`、`FR-COL-26`～`28` | TaskDispatcher.checkSelfCare()、settleReservation() → bool（ReservationOutcome）、tick()（進食 8 秒）；Task（EAT、REST）、Task.reservedSupply；Eating、Resting 狀態 | [`class-colonist-control`](class-colonist-control.md)、[`seq-command`](seq-command.md)、[`state-colonist`](state-colonist.md) |
| `FR-COL-18`～`20` | Colonist.receiveCrisis()、currentCrisisImpact、endCrisisEffect() | [`class-colonist-control`](class-colonist-control.md)、[`state-colonist`](state-colonist.md) |
| `FR-COL-22`～`25` | Colonist.isCollapsed、isAlive（stress、hp setter 判定）、canAcceptNormalWork()；Task.complete()（休息完成）；CollapsedResting、RecoveryResting、Dead 狀態 | [`class-colonist-control`](class-colonist-control.md)、[`state-colonist`](state-colonist.md) |
| `FR-CTL-01`～`04`、`FR-CTL-14` | TaskDispatcher.submitPlayerTask()、instructionDelaySeconds、tick()；Task.activate()；TaskStatus.PENDING_DELAY；循序圖的 par 區塊（延遲與移動期間仍可操作） | [`class-colonist-control`](class-colonist-control.md)、[`seq-command`](seq-command.md) |
| `FR-CTL-05`～`07`、`FR-CTL-13` | TaskDispatcher.interruptAndSaveProgress()、dispatch()；Task.pause()、resume()、requeue()；Colonist.pauseCurrentTask()；Task.progress、creationOrder | [`class-colonist-control`](class-colonist-control.md)、[`seq-command`](seq-command.md)、[`state-colonist`](state-colonist.md) |
| `FR-CTL-08`～`12` | TaskDispatcher.dispatch()（效率最高的閒置者）、cancelTask()、getTasks()；TaskKind；Task → Facility；Task.markWaiting()、stopWaiting() | [`class-colonist-control`](class-colonist-control.md)、[`seq-command`](seq-command.md)、[`usecase`](usecase.md) |
| `UI-01`、`UI-03` | use case「查看天數及太空站完整度」（主畫面常駐顯示） | [`usecase`](usecase.md) |
| `UI-02`、`UI-04` | use case「查看殖民者個體資訊」 | [`usecase`](usecase.md) |
| `UI-05` | use case 設計說明第 5 點：個體面板不顯示目前工作與工作優先度，優先度在工作指派介面設定 | [`usecase`](usecase.md) |
| `UI-06` | use case「下達建造／維修／操作設施工作指令」；指令循序圖第 1 步（選目標與優先度，預設 3） | [`usecase`](usecase.md)、[`seq-command`](seq-command.md) |
| `UI-07` | use case「查看勝敗結算、指標與總分」 | [`usecase`](usecase.md) |
| `UI-08` | use case「查看物資總量、預留量與可用量」 | [`usecase`](usecase.md) |
| `UI-12` | 主畫面 Hud：Station.getWaste()、wasteHits() | [`class-station-crisis`](class-station-crisis.md) |
| `UI-13` | GameSession.names（由 ColonistNames.pick() 抽出） | [`class-station-crisis`](class-station-crisis.md) |
| `FR-STN-28`、`UI-14` | Station.quarters、Station.requestBuild()；畫面上的位置由 `src/ui/colonist_layer.gd` 處理，不在類別圖中 | [`class-station-crisis`](class-station-crisis.md) |
| `UI-15` | 暫停時 `src/ui/main_screen.gd` 不呼叫 GameSession.step()，選單在 `src/ui/pause_menu.gd`；重來一局用 GameClock.startNewGame() | [`class-station-crisis`](class-station-crisis.md) |
| `UI-16` | `src/ui/game_settings.gd`、`src/ui/settings_page.gd`，只影響視窗與開局速度，不在類別圖中 | [`class-station-crisis`](class-station-crisis.md) |
| `UI-17` | `src/ui/hover_tip.gd`，只讀取太空站與殖民者的狀態，不在類別圖中 | [`class-station-crisis`](class-station-crisis.md) |
| `UI-18` | `src/audio/game_audio.gd`（autoload `GameAudio`），由 `src/ui/title_screen.gd`、`main_screen.gd` 呼叫；音量在 `GameSettings.volume` 與 `src/ui/settings_page.gd`，不在類別圖中 | [`class-station-crisis`](class-station-crisis.md) |
| `UI-19` | `src/ui/settlement_screen.gd`：showResult() 另外收殖民者名單與 `GameSession.names`；「回主選單」和暫停選單共用 `MainScreen.openTitle`，不在類別圖中 | [`class-colonist-control`](class-colonist-control.md) |
| `FR-STN-29` | GameClock.startNewGame()、GameConfig.randomStart；Station.quarters | [`class-station-crisis`](class-station-crisis.md) |
| `UI-09`、`UI-11` | use case「查看殖民者及當前危機提醒」 | [`usecase`](usecase.md) |
| `UI-10` | use case「查看一般工作等待原因」；指令循序圖的 WAITING 分支 | [`usecase`](usecase.md)、[`seq-command`](seq-command.md) |
| `IF-01`、`IF-02` | TaskDispatcher --> Colonist（assigns） | [`class-colonist-control`](class-colonist-control.md)、[`seq-command`](seq-command.md) |
| `IF-04` | Colonist 的屬性（hp、satiety、stress、三項專長、tolerance、isCollapsed、isAlive）提供給介面；use case「查看殖民者個體資訊」 | [`class-colonist-control`](class-colonist-control.md)、[`usecase`](usecase.md) |

## 不在 UML 範圍的需求

| 需求 | 原因 |
| --- | --- |
| `NFR-01`～`NFR-06`、`NFR-10` | 效能、可用性、可攜性與試玩驗證，屬於實作與測試階段，類別圖和循序圖無法表達 |

## 檢查結果

- A 負責的 `FR-CORE`、`FR-STN`、`FR-CRI` 共 60 條需求（SRS v1.1 草稿加入 7 條），都至少對應到一個 UML 元素。
- B 負責的 `FR-COL` 28 條、`FR-CTL` 14 條、`UI` 19 條（`UI-12`～`UI-19` 為 SRS v1.1 草稿加入），依上表都對應到 B 的圖（待張晏碩確認）。
- A 的兩張圖沒有出現 SRS 沒要求的功能；圖上的設計決定（例如設施分類用繼承、換日時先算連鎖損壞）都寫在各圖的「設計說明」。
