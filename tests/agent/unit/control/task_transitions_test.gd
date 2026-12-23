# Agent-written tests (Claude Code) for the Task status methods (SDS 4.1.1).
# 由審查人施家瑋在 PR #38 審查中提供（AI 起草、施家瑋確認），張晏碩照抄收入，未修改斷言。
extends GdUnitTestSuite

const ALL_STATUSES: Array[int] = [TaskStatus.PENDING_DELAY, TaskStatus.QUEUED,
	TaskStatus.MOVING, TaskStatus.RUNNING, TaskStatus.PAUSED, TaskStatus.WAITING,
	TaskStatus.COMPLETED, TaskStatus.CANCELED]


# 每個方法只處理合法的來源狀態，其他狀態維持不變。
func test_transitions_only_from_legal_statuses() -> void:
	var rules := {
		"activate": [[TaskStatus.PENDING_DELAY], TaskStatus.QUEUED],
		"start": [[TaskStatus.QUEUED, TaskStatus.WAITING], TaskStatus.RUNNING],
		"requeue": [[TaskStatus.PAUSED], TaskStatus.QUEUED],
		"stopWaiting": [[TaskStatus.WAITING], TaskStatus.QUEUED],
	}
	for method: String in rules:
		for from in ALL_STATUSES:
			var task := Task.new(TaskKind.BUILD, from)
			task.call(method)
			var expected: int = rules[method][1] if from in rules[method][0] else from
			assert_int(task.status).override_failure_message(
				"%s() from status %d" % [method, from]).is_equal(expected)


# 離開 WAITING 時清空等待原因（FR-CTL-12），畫面才不會顯示舊的原因。
func test_leaving_waiting_clears_reason() -> void:
	for method: String in ["start", "stopWaiting"]:
		var task := Task.new()
		task.markWaiting("no facility")
		task.call(method)
		assert_str(task.waitingReason).is_empty()
