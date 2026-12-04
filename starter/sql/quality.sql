-- Q01
SELECT e.unit_id FROM scope e
LEFT JOIN ledger l USING (order_id, source_seq)
-- Lỗi khi ledger không có dòng cùng (order_id, source_seq), hoặc số tiền khác ledger.
WHERE l.order_id IS NULL
   OR l.amount_vnd IS DISTINCT FROM e.amount_vnd
-- Q02
SELECT e.unit_id FROM scope e
LEFT JOIN status_snapshot s USING (order_id, cutoff_utc)
-- Lỗi khi snapshot không có dòng cùng (order_id, cutoff_utc), hoặc status khác snapshot.
WHERE s.order_id IS NULL
   OR s.status IS DISTINCT FROM e.status
-- Q03
SELECT unit_id FROM scope
-- customer_id NULL hoặc chỉ gồm ký tự trắng (dấu cách, tab, xuống dòng); trim() chỉ bỏ dấu cách.
WHERE customer_id IS NULL
   OR regexp_matches(customer_id, '^\s*$')
-- Q04
SELECT unit_id FROM scope
-- Kiểu gốc không phải số nguyên, amount NULL hoặc âm, status NULL hoặc ngoài miền hợp đồng.
WHERE amount_is_integer IS NOT TRUE
   OR amount_vnd IS NULL
   OR amount_vnd < 0
   OR status IS NULL
   OR status NOT IN ('pending', 'paid', 'cancelled', 'refunded')
-- Q05
SELECT unit_id FROM scope
GROUP BY order_id, source_seq, unit_id
-- Khóa nguồn xuất hiện nhiều hơn một hàng; GROUP BY trả mỗi khóa một lần.
HAVING count(*) > 1
-- Q06
SELECT unit_id FROM scope
-- Lỗi khi nhận trước lúc phát sinh (< 0 s) hoặc trễ hơn 300 s; đúng 300 s vẫn đạt.
WHERE event_at IS NULL
   OR ingest_ts IS NULL
   OR epoch(ingest_ts) - epoch(event_at) < 0
   OR epoch(ingest_ts) - epoch(event_at) > 300