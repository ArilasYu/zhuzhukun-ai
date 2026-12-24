-- SQLite 只读示例。提交前另行拦截重复并校验主分类。历史集合含已解除分类。
SELECT s.category, s.attribute AS next_attribute, '新增' AS event
FROM submitted AS s
WHERE s.supplier = :supplier AND s.request = :request
  AND NOT EXISTS (SELECT 1 FROM original AS o
                  WHERE o.supplier = s.supplier AND o.category = s.category)
ORDER BY s.category;
