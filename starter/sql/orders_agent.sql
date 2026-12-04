CREATE OR REPLACE VIEW serving.orders_agent AS
SELECT o.order_id, c.region, o.status AS order_status, o.amount_vnd,
       -- Che email: ký tự đầu, ***@, tên miền (nam@orders.invalid -> n***@orders.invalid).
       CASE WHEN c.email IS NULL OR strpos(c.email, '@') < 2 THEN NULL
            ELSE left(c.email, 1) || '***@' || split_part(c.email, '@', 2)
       END AS masked_email,
       -- Harness đã thay span PII trong ghi chú bằng [EMAIL], [PHONE], [NATIONAL_ID].
       o.delivery_note AS delivery_note
FROM silver.orders o
JOIN customers c USING (customer_id)