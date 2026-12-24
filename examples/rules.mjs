// 仅针对单个供应商、同一范围的历史分类，含已解除记录。本地演示，不连接 E10。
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
    if (rows.has(category)) throw Error('历史分类重复')
    changes.push({ path: row.path || category, after: row.attribute, event: '新增' })
    rows.set(category, { ...row })
  }
  if ([...rows.values()].filter(r => !r.released && r.attribute === '主要分类').length !== 1)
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

// 输入为同一档案的有效评分审批归档记录，日期使用本地 YYYY-MM-DD。
export function cycleStatus(records, today, abnormal = false) {
  if (abnormal) return '评分异常'
  const start = today.slice(0, 4) + (today.slice(5, 7) < '07' ? '-01-01' : '-07-01')
  const history = records.filter(r => r.date <= today && ['开发中心', '供应链中心'].includes(r.department))
  const seen = new Set(history.filter(r => r.date >= start).map(r => r.department))
  if (seen.size === 2) return '已完成评分'
  if (seen.has('开发中心')) return '待供应链中心评分'
  if (seen.has('供应链中心')) return '待开发中心评分'
  return history.length ? '待周期重新评分' : '待首次评分'
}

export function invoiceChanged(invoice, current) {
  return invoice === '无' ? { rate: '0', points: 0 } : { ...current }
}

// 每次都从原有工艺重算，改选或删行不会留下先前追加的值。
export function factoryProcesses(original, added) {
  return [...new Set([...original, ...added.filter(Boolean)])]
}
