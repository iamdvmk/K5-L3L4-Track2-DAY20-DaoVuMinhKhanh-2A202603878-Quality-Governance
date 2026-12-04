# Báo cáo công bố orders

Trả lời năm câu R7 bằng kết quả của chính lần chạy đã nộp. Mỗi câu 3–6 câu văn, toàn báo cáo tối đa 2 trang. Nêu số đo hoặc ID, đường dẫn và cơ chế tạo kết quả.

Giữ các tiêu đề và viết câu trả lời ngay dưới dòng nguồn số liệu.

## R1 · Chất lượng và đối soát

Trên dữ liệu tích hợp, từng chiều có bao nhiêu đơn vị lỗi và action nào được áp dụng? Rule nào dùng `WARN` thay cho `HOLD`, và điều gì xảy ra nếu đổi mức? Vì sao Gold so theo nhóm? Dẫn chênh lệch O-1042.

Nguồn số liệu: `results/quality.json` (khóa `integration`), `results/integration.json`, `results/gate.json` (`hold.order_diffs`).

Trên lô tích hợp (4.262 envelope, 2.000 đơn), `results/quality.json` ghi: Q01 lỗi 32/4.054 khóa (HOLD), Q02 lỗi 8/2.000 đơn (HOLD), Q03 lỗi 9/4.252 lần nhận (QUARANTINE), Q04 lỗi 27/4.252 (QUARANTINE), Q05 lỗi 162/4.090 khóa (WARN), Q06 trễ 60/4.252 (98,6 % ≥ 95 % nên PASS, `late_receipt_notice` = WARN), nên `intake_action` của lô là mức nặng nhất, HOLD. Sau khi cách ly 107 bản ghi theo `(rule_id, run_id)` (10 BRONZE_ENVELOPE, 24 SILVER_CONFLICT, 9 Q03, 27 Q04, 20 Q01, 17 Q02), Silver còn 1.992 đơn; lượt phục hồi đối soát khớp 42 nhóm và công bố 1.630 hàng, tổng 358.429.000 VND (`results/integration.json`). Q05 và Q06 dùng WARN thay HOLD vì 150 replay cùng payload đã được dedup xử lý và nhận muộn không làm sai số tiền. Nếu nâng hai rule này lên HOLD, mọi lô có replay at-least-once đều bị giữ dù dữ liệu đúng, tức là chặn nhầm thường xuyên. Gold so theo nhóm `(cutoff, ngày, region, currency)` chứ không theo tổng lô, vì lệch ở hai nhóm có thể triệt tiêu nhau trong tổng. Ở ca hold (`results/gate.json`), nhóm NORTH lệch 460.000 so với 700.000 VND, `order_diffs` chỉ ra O-1042 có Silver 240.000 nhưng ứng viên 480.000, nên con trỏ giữ `gold-prev`.


## R2 · Nguồn đối chứng

Chỉ ra một đơn cụ thể bị Q01 bắt nhưng qua Q04. Vì sao validity chưa đủ để bảo đảm accuracy và hệ thật cần nguồn đối chứng gì?

Nguồn số liệu: `results/quarantine.jsonl` (dòng `rule_id` = `Q01`), `data/integration/order_events.jsonl` (đọc dòng theo `raw_ref`), `data/integration/payments_ledger.csv`.

Dòng Q01 có `ingest_id` = `orders:0:816` trong `results/quarantine.jsonl` mang mã `ACCURACY_MISMATCH` và `raw_ref` = `order_events.jsonl#L817`, tức đơn O-00141, `source_seq` 2, `status` = `paid`, `amount_vnd` = 261.500. Đây là số nguyên không âm và trạng thái nằm trong miền hợp đồng, nên lần nhận này không có trong `bad_ids` của Q04. Nhưng `payments_ledger.csv` ghi O-00141/2 là 261.000 VND, nên Q01 bắt được khoản lệch 500 VND. Validity chỉ kiểm giá trị có đúng hình dạng hay không, còn accuracy cần một nguồn độc lập cho biết giá trị đúng là bao nhiêu. Hệ thật cần đối chứng với sổ thanh toán hoặc settlement của cổng thanh toán và với snapshot trạng thái của hệ nguồn tại cùng cutoff, ghép đúng khóa `(order_id, source_seq)` và tính cả trường hợp thiếu dòng đối chứng là vi phạm.


## R3 · Hợp đồng và RACI

Giải thích ba kết quả bằng reason trong JUnit. Đề xuất version, thời gian giữ song song hai cột và người duyệt khi đổi `status` sang `order_status`. Ghi một dòng RACI từ ownership, có đúng một A. Nếu làm S2, đối chiếu với datacontract-cli.

Nguồn số liệu: `results/ci/results.xml`, `results/ci/summary.json`, `contracts/ownership.yaml`.

`results/ci/results.xml` có 3 testcase và 2 failure, và hai ca bị chặn đều có `fixture_check` = SKIPPED (`results/ci/summary.json`). `minor_rename` bị `BREAKING_REQUIRES_MAJOR` vì đổi tên tạo hai thay đổi BREAKING (REMOVE `status`, ADD `order_status` bắt buộc) mà version chỉ lên 1.5.0; `major_unapproved` lên 2.0.0 nhưng registry phê duyệt ở base rỗng nên bị `MISSING_CONSUMER_APPROVAL`. `major_approved` có đủ ba phê duyệt gắn `to_version` 2.0.0 và SHA-256 `b48517a4…` của đúng tệp candidate, migration khớp alias `status → order_status`, fixture đạt, nên ra `MIGRATION_VERIFIED`. Tôi đề xuất phát hành 2.0.0 và giữ song song `status` cùng `order_status` ít nhất 30 ngày (hai chu kỳ báo cáo tháng) trước khi bỏ cột cũ. Người duyệt là ba consumer có `approval_required: true`: `revenue_dashboard`, `cancel_training_set` và `orders_agent`. Dòng RACI từ `contracts/ownership.yaml` cho thay đổi hợp đồng: A = `orders_owner`, R = `orders_steward` và `platform_custodian`, C = `privacy_officer` và ba consumer.


## R4 · Lineage và độ phủ

Nêu run ID thật của `normalize_orders` và đường tới `serving.orders_agent/order_status`. Coverage 2/3 cho phép kết luận gì về view và cần sự kiện nào để xác nhận?

Nguồn số liệu: `results/lineage/deck/events.jsonl`, `results/lineage/deck/impact.json`, `results/lineage/full/impact.json`.

Trong `results/lineage/deck/events.jsonl`, `normalize_orders` có runId `7924f02e-8cad-5692-bb04-7b3993fccb16` (START rồi COMPLETE), input `bronze.order_events` mang facet version `delta:14` từ manifest Day 19, và cũng runId này là `_ol_run_id` trên các hàng Silver ở `results/lineage/deck/silver.jsonl`. Đường tới view là `source.orders.status → bronze.order_events.after.status → silver.orders.status → serving.orders_agent.order_status`. Ca deck chỉ quan sát 2/3 cạnh kỳ vọng vì thiếu run `ingest_orders`, nên đi từ Bronze thì view là `CONFIRMED_IMPACT`, còn đi từ `source.orders` chỉ là `POSSIBLE_IMPACT`. Tức là ta biết chắc thay đổi ở Bronze lan tới view, nhưng chưa có bằng chứng sự kiện cho đoạn từ nguồn vào Bronze. Để xác nhận cần cặp START/COMPLETE của `ingest_orders` có facet `columnLineage` ánh xạ `source.orders.status → after.status`; ca full có cặp đó nên đạt 3/3 và `CONFIRMED_IMPACT` (`results/lineage/full/impact.json`). Ở ca hold, `publish_gold` ghi FAIL không có output, nên không có cạnh tới một Gold chưa được ghi.


## R5 · Quyền đọc và lưu giữ

Đối chiếu một allow và một deny theo request ID. Nêu một ca detector báo nhầm hoặc bỏ sót, hoặc ghi rõ kết quả quan sát nếu không có lỗi. Nhãn hợp đồng bảo vệ gì khi detector bỏ sót? Dựa trên Luật 91/2025/QH15 và Nghị định 356/2025/NĐ-CP, trường nào cần bảo vệ, view đáp ứng đến đâu và đề xuất giữ quarantine bao lâu? Dẫn điều khoản theo [LEGAL_NOTES](../docs/LEGAL_NOTES.md).

Nguồn số liệu: `results/audit.jsonl`, `results/access.json`, `results/pii.json` (`errors`), `docs/LEGAL_NOTES.md`.

`req-01` (`agent_north`, đọc `orders_agent`, NORTH) được `ALLOW_REGION`, chạy 1 truy vấn và nhận 1 hàng O-1042 với `masked_email` = `n***@orders.invalid` và ghi chú `Gọi [PHONE] trước khi giao.`, còn `req-03` của cùng principal nhưng tự khai vùng SOUTH bị `REGION_DENIED` với 0 hàng và 0 lượt SQL (`results/access.json`, `results/audit.jsonl`). Trên bộ 120 câu công khai, `results/pii.json` ghi tp 78, fp 0, fn 0, `errors` rỗng, nên tôi không quan sát thấy ca báo nhầm hay bỏ sót; tuy vậy, detector theo regex không nhận ra họ tên hay số nước ngoài như `+1 415 555 0134`. Vì thế nhãn hợp đồng là lớp bảo vệ chính: `full_name`, `email`, `phone`, `national_id` là `restricted` và view không chiếu các cột này, bất kể detector có nhận ra giá trị hay không. Theo Nghị định 356/2025/NĐ-CP Điều 3 khoản 1, 7 và 11, họ tên, số điện thoại, số định danh và thông tin liên kết được với một người là dữ liệu cá nhân cơ bản. View đáp ứng nguyên tắc đúng mục đích và phạm vi (Luật 91/2025/QH15 Điều 3 khoản 2–4) bằng cách chỉ trả 6 cột, lọc theo vùng của principal và che email; nhưng email đã che cùng `order_id` vẫn có thể giúp liên kết, nên chưa phải khử nhận dạng theo Điều 2 khoản 11. Tôi đề xuất giữ quarantine tối đa 30 ngày để đối soát và phát lại rồi xóa an toàn (Luật 91 Điều 14 khoản 1, 3; Nghị định 356 Điều 9 khoản 2 điểm b–c), trừ hồ sơ sự cố phải lưu tối thiểu 5 năm theo Điều 29 khoản 1; cách đếm ngày cần hỏi pháp chế.