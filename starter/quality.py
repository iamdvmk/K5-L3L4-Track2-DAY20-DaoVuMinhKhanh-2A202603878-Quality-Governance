from lib.types import BatchAction, RuleResult, RuleSpec

# Thứ hạng action của lô, từ nhẹ đến nặng.
_ACTION_RANK: dict[str, int] = {"PASS": 0, "WARN": 1, "QUARANTINE": 2, "HOLD": 3}


def summarize_rule(rule: RuleSpec, eligible_count: int, bad_ids: list[str]) -> RuleResult:
    """Nhận đặc tả rule, số đơn vị đủ điều kiện và danh sách ID lỗi có thể lặp.
    Trả RuleResult có ID chuẩn hóa, tỷ lệ đạt, outcome, severity và action.
    Mẫu số 0 cho NO_DATA và tỷ lệ None. Báo lỗi nếu số ID lỗi phân biệt vượt mẫu số.
    Q01 có 2/3 đơn vị lỗi, tỷ lệ đạt là 1/3. Q06 có 1/20 đơn vị lỗi vẫn đạt 0,95.

    Khi bị kẹt, xem docs/PSEUDOCODE.md và Ch2 s9–s19 và Ch3 s20–s31.
    """
    unique_bad = sorted(set(bad_ids))
    bad = len(unique_bad)
    if eligible_count < 0 or bad > eligible_count:
        raise ValueError(
            f"{rule.rule_id}: {bad} đơn vị lỗi vượt mẫu số {eligible_count}")

    # Mẫu số rỗng: không đo được, không được coi là PASS.
    if eligible_count == 0:
        action = "WARN" if rule.severity == "WARN" else "HOLD"
        return RuleResult(rule.rule_id, 0, unique_bad, None, "NO_DATA", rule.severity, action)

    good = eligible_count - bad
    pass_rate = good / eligible_count
    # So tại biên bằng nhân chéo số nguyên, tránh sai số dấu phẩy động.
    passed = good * 100 >= rule.threshold * eligible_count
    outcome = "PASS" if passed else "FAIL"
    action = "PASS" if passed else rule.action
    return RuleResult(rule.rule_id, eligible_count, unique_bad, pass_rate, outcome,
                      rule.severity, action)


def decide_action(results: list[RuleResult]) -> BatchAction:
    """Nhận danh sách RuleResult của cùng lô.
    Trả BatchAction nghiêm trọng nhất theo thứ tự của rule.
    Danh sách rỗng trả PASS.
    Một kết quả WARN và một kết quả QUARANTINE cho action QUARANTINE.

    Khi bị kẹt, xem docs/PSEUDOCODE.md và Ch2 s9–s19 và Ch3 s20–s31.
    """
    worst = "PASS"
    for result in results:
        if _ACTION_RANK[result.action] > _ACTION_RANK[worst]:
            worst = result.action
    return worst