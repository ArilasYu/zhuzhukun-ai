-- SQLite 本地只读示例。上下文由调用者传入，先验证重复项和合并后的主要分类数量。
-- 输入约定为有效原分类与本次提交行，各自按供应商和分类唯一。
SELECT s.category, o.attribute AS previous_attribute,
       s.attribute AS next_attribute,
       CASE WHEN o.category IS NULL THEN '新增' ELSE '调整' END AS event
FROM submitted AS s
LEFT JOIN original AS o
  ON o.supplier = s.supplier AND o.category = s.category
WHERE s.supplier = :supplier AND s.request = :request
  AND (o.category IS NULL OR o.attribute <> s.attribute)
ORDER BY s.category;
