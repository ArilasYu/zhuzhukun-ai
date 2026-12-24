// 仅针对单个供应商、同一范围的有效原分类。本地演示，不连接 E10。
export function mergeCategories(original, submitted) {
  function index(rows) {
    const result = new Map()
    for (const row of rows) {
      if (!row.category?.trim() || result.has(row.category)) throw Error('分类为空或重复')
      if (!['主要分类', '其他分类'].includes(row.attribute)) throw Error('供货属性不完整')
      result.set(row.category, { ...row })
    }
    return result
  }
  if (!submitted.length) return { rows: original.map(r => ({ ...r })), changes: [] }
  const rows = index(original)
  const changes = []
  for (const [category, row] of index(submitted)) {
    const previous = rows.get(category)
    if (previous?.attribute === row.attribute) continue
    changes.push({ path: row.path || category, before: previous?.attribute ?? '',
      after: row.attribute, event: previous ? '调整' : '新增' })
    rows.set(category, { ...previous, ...row })
  }
  if ([...rows.values()].filter(r => r.attribute === '主要分类').length !== 1)
    throw Error('合并后必须恰好有一个主要分类')
  return { rows: [...rows.values()], changes }
}

export function readyDate(line) {
  const date = line.kind === '面料' ? line.fabricDate :
    line.kind === '辅料' ? line.accessoryDate : null
  return date || '—'
}

export function canRelease(asset, request) {
  return typeof request === 'string' && request.trim().length > 0 &&
    asset.request === request && asset.status === '借用审核中'
}
