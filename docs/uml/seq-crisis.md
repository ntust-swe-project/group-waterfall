# 危機觸發循序圖

- **負責人**：施家瑋（A）
- **依據**：SRS v1.0 `FR-CRI-01`～`04`、`06`～`14`、`FR-STN-13`、`16`、`17`、`23`、`FR-CORE-05`、`06`、`08`～`10`、`IF-03`、`IF-07`、`IF-08`、`UI-11`、`NFR-08`、`NFR-09`
- 類別見 `class-station-crisis.md`。`TaskDispatcher`、`Colonist`、使用者介面由張晏碩負責，本圖只畫訊息。
- **版本**：uml-v1.2（2026-12-23），依期末實作更新（PR #22、#25、#26、#29、#36）。`UI-11` 的提醒要等畫面，尚未實作。
- 情境：一個遊戲天之內，從排程危機波次、觸發事件，到換日時評估發展狀況。

```mermaid
sequenceDiagram
    autonumber
    participant GC as GameClock
    participant CM as CrisisManager
    participant W as Wave
    participant CR as Crisis
    participant ST as Station
    participant F as Facility
    participant TD as TaskDispatcher
    participant C as Colonist
    participant UI as 使用者介面

    Note over GC,CM: 第 d 天開始
    GC->>CM: onNewDay(d)
    CM->>CM: 強度 = baseIntensity(d) × coefficient
    CM->>CM: scheduleWave(d)：用 CrisisRandom 決定事件與觸發秒數
    CM-->>W: 建立並初始化當日 Wave（含危機事件）
    Note over CM,UI: 觸發前不通知介面（FR-CRI-03 無預警）

    loop 每一幀
        GC->>GC: tick(delta)
        GC->>ST: isCommDown()：累計或歸零通訊中斷秒數
        GC->>CM: tick(secondsInDay)
        opt 到達觸發秒數，且當日波次尚未觸發
            CM->>W: trigger(ctx, stopCheck)
            loop 波次中的每個危機事件
                W->>CR: apply(ctx)
                alt 隕石撞擊
                    CR->>ST: getBuiltFacilities()，選 1 個
                    CR->>ST: damageFacilities(目標和相鄰設施)
                else 通訊干擾
                    CR->>ST: getCommFacilities()，選 1 座
                    CR->>ST: damageFacilities(目標)
                else 設備故障
                    CR->>ST: getOperatingFacilities()，選 1 個
                    CR->>ST: damageFacilities(目標)
                else 殖民者狀態惡化（IF-07）
                    CR->>C: receiveCrisis(等級 L, 30 秒)
                    Note right of C: D = max(0, L − 耐受性)<br/>效果依 FR-COL-19、20<br/>前一次未結束時覆蓋，不疊加
                else 沒有可選的目標
                    CR-->>W: false
                    W->>W: 換成第一種有目標的危機，再 apply(ctx)
                end
                opt 本次危機要求設施受損
                    ST->>ST: 總和超過上限時依比例縮小（FR-STN-18）
                    ST->>F: takeDamage(損壞量)
                    ST->>ST: computeIntegrity()
                    loop 每個本次損壞程度增加的設施
                        ST->>ST: onFacilityDamaged(facility)
                        ST-)TD: repair_needed(facility)（signal，IF-03）
                        TD->>TD: requestRepair(facility)
                        opt 此設施尚無有效維修工作
                            TD->>TD: 建立維修工作
                        end
                    end
                end
                W-->>UI: 危機發生的提醒（UI-11，尚未實作）
                W->>GC: stopCheck()，即 checkFailure()
                GC->>ST: computeIntegrity()（IF-08）
                GC->>C: 讀取存活人數（IF-08）
                break 完整度 < 25%、通訊中斷滿 120 秒或全員死亡
                    GC->>GC: endGame(LOST, 失敗條件)
                    GC->>CM: writeDebugLog(d)（NFR-09）
                    GC-->>W: true
                    Note over GC: 當場結束，不再處理本波後續事件
                end
            end
        end
        GC->>GC: checkFailure()
        GC->>ST: computeIntegrity()（IF-08）
        GC->>C: 讀取存活人數（IF-08）
        break 完整度 < 25%、通訊中斷滿 120 秒或全員死亡
            GC->>GC: endGame(LOST, 失敗條件)
            GC->>CM: writeDebugLog(d)（NFR-09）
            Note over GC: 當場結束，不再執行後面的流程
        end
    end

    Note over GC,CM: 第 d 天結束
    GC->>ST: collectProduction()：當天產出加進物資
    GC->>ST: dailyDecay()：每日受損 +10、達門檻波及相鄰 +5
    opt dailyDecay() 造成任一設施的損壞程度增加
        ST->>F: takeDamage(損壞量)
        ST->>ST: computeIntegrity()
        loop 每個本次損壞程度增加的設施
            ST->>ST: onFacilityDamaged(facility)
            ST-)TD: repair_needed(facility)（signal，IF-03）
            TD->>TD: requestRepair(facility)
            opt 此設施尚無有效維修工作
                TD->>TD: 建立維修工作
            end
        end
    end
    GC->>GC: checkFailure()
    GC->>ST: computeIntegrity()（IF-08）
    GC->>C: 讀取存活人數（IF-08）
    alt 換日損壞後觸發任一失敗條件
        GC->>GC: endGame(LOST, 失敗條件)
        GC->>CM: writeDebugLog(d)（NFR-09）
        Note over GC: 當場失敗，不再評估隔天係數或開始下一日
    else 尚未觸發失敗
        GC->>CM: onDayEnd(d)
        CM->>CM: writeDebugLog(d)：只寫進紀錄檔（NFR-09）
        CM->>ST: 取得物資、完整度、自動化設施數（IF-08）
        CM->>C: 取得存活人數（IF-08）
        CM->>CM: evaluateDevelopment()：係數限制在 0.7～1.3、比前一天最多變 0.1
        alt d = 30（第 30 天結束）
            GC->>GC: endGame(WON)
            Note over GC: 完成結算，不會排程第 31 天
        else d < 30
            GC->>CM: onNewDay(d + 1)：採用新的調整係數
        end
    end
```

## 設計說明

只寫 SRS 沒有規定、畫圖時才決定的事：

- **危機在換日時就排好**：`onNewDay()` 通知 `CrisisManager`，由它自己的 `scheduleWave(day)` 方法依亂數種子建立並初始化當日 `Wave`（含事件與觸發秒數），與 `class-station-crisis.md` 的方法歸屬一致。同一個種子、同樣的操作會得到同樣的序列（`NFR-08`）；排好之後到觸發前都不通知介面，所以沒有任何預兆（`FR-CRI-03`）。
- **受損設施逐一處理**：隕石撞擊可能同時波及目標設施和多個相鄰設施（`FR-CRI-06`），因此一次危機造成損壞後，先統一重算完整度，再逐一對本次損壞程度增加的設施呼叫 `onFacilityDamaged(facility)`，`onFacilityDamaged()` 發出 `repair_needed(facility)` signal，由 `TaskDispatcher.requestRepair()` 去重（自動建立的維修工作優先度 4，PR #36），每座設施僅在不存在有效維修工作時才建立新任務（`FR-STN-16`、`FR-STN-23`；HW5 SDS 附錄 A 第 2、3 條）。這與換日時處理多座設施損壞的流程一致。
- **每個危機事件後及每一幀都檢查失敗**：每個波次可能有多個危機事件，因此一次事件造成設施損壞、更新完整度與通知介面後，就立即由 `Wave` 呼叫 `stopCheck`（開局時 `GameClock` 設成自己的 `checkFailure()`）檢查失敗；若條件成立，使用 `break` 中止後續危機事件與遊戲流程。非危機造成的通訊超時、殖民者死亡等，也在每次 `tick` 後檢查，符合 `FR-CORE-06`。遊戲結束當天仍需留下 `NFR-09` 的除錯紀錄，但封存紀錄不代表繼續推進遊戲。
- **換日的順序**：先執行 `collectProduction()` 收當天產出（2026-12-20 補），再執行 `dailyDecay()`，其中包含既有受損設施每天 +10 個百分點，以及達 50% 後對相鄰設施的 +5 個百分點（`FR-STN-17`）；**只要任一設施損壞程度有增加**，就重新計算完整度，逐一發出 `repair_needed`，由 `TaskDispatcher` 檢查該設施是否需要建立唯一的維修任務（`FR-STN-16`、`23`）。其後立即檢查三項失敗條件；如果失敗，直接結束，不執行隔日難度評估。如果沒有失敗，才先寫當天的除錯紀錄（用當天的係數），再計算隔天係數（2026-12-19 決定）。這是張晏碩在 PR #7 指出並補強的處理順序。
- **失敗後不再往下執行**：單個危機事件及每一幀的失敗判定均使用 `break`；換日用 `alt` 分成「失敗」與「尚未失敗」兩條路，不會在失敗後繼續危機處理、隔天係數評估或推進遊戲（`FR-CORE-06`）。在結束時寫入的 `NFR-09` 除錯紀錄僅供驗證，不屬於遊戲流程。
- **第 30 天的勝利判定（設計階段順序選擇，施家瑋已於 PR #7 確認）**：第 30 天結束先處理當天的每日損壞並檢查失敗條件；若沒有失敗，仍完成當日的開發指標評估和除錯紀錄，再由 `GameClock.endGame(WON)` 結算勝利（`FR-CORE-05`、`NFR-09`）。日結計算出的係數不會用於第 31 天，也不會啟動新一天。這個先後順序不是 SRS 明文規定的唯一實作順序，須由組員在 Gate 2 核准。
- **一次推進很長的時間**（2026-12-19 決定）：`tick(delta)` 跨過換日點時，會在每個換日點切開，每天各自處理危機、換日損壞與評估；遊戲結束後剩下的時間丟掉。通訊中斷秒數以每一段開頭的狀態計整段。
- **圖上的「讀取存活人數」**都經過 `ColonistRoster.aliveCount()`（PR #29），圖上省略這個類別。
- **危機提醒在事件之後才送出**：`UI-11` 的提醒只在 `trigger()` 之後出現，提醒的內容不包含調整係數（`FR-CRI-14`）。
