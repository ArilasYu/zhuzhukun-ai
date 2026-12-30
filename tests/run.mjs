import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { DatabaseSync } from 'node:sqlite'
import { mergeCategories, cycleStatus, invoiceChanged, factoryProcesses, readyDate, canRelease } from '../examples/rules.mjs'

const read = name => readFileSync(new URL('../examples/' + name, import.meta.url), 'utf8')
const layout = JSON.parse(read('layout.json'))
const flow = JSON.parse(read('actionflow.json'))
assert.equal(layout.editable, false)
assert.equal(layout.columns.length, 5)
const primary = '主要分类', other = '其他分类'
const row = (category, attribute) => ({ category, attribute })
const original = [row('A', primary), row('B', other)]
assert.deepEqual(mergeCategories(original, []), { rows: original, changes: [] })
assert.throws(() => mergeCategories(original, [row('B', primary)]), /重复/)
assert.throws(() => mergeCategories(original, [row('C', primary)]), /恰好/)
assert.throws(() => mergeCategories([], [row('C', other)]), /恰好/)
assert.throws(() => mergeCategories(original, [row('C',other),row('C',other)]), /重复/)
assert.throws(() => mergeCategories(original, [row('C', '')]), /不完整/)
const released = [{...row('Z',primary), released:true}]
assert.throws(() => mergeCategories(released, [row('Z', primary)]), /重复/)
assert.equal(mergeCategories(released, [row('C',primary)]).changes.length, 1)
const extra = mergeCategories(original,[row('C',other)]).changes
assert.deepEqual(extra,[{path:'C',after:other,event:'新增'}])
assert.deepEqual(Object.keys(extra[0]), flow.detailFields)
assert.deepEqual(flow.events, ['新增'])
const dev = { date:'2026-07-01', department:'开发中心' }
const supply = { date:'2026-12-31', department:'供应链中心' }
assert.equal(cycleStatus([],dev.date),'待首次评分')
assert.equal(cycleStatus([{...dev,date:'2026-06-30'}],dev.date),'待周期重新评分')
assert.equal(cycleStatus([dev,dev],dev.date),'待供应链中心评分')
assert.equal(cycleStatus([supply],supply.date),'待开发中心评分')
assert.equal(cycleStatus([dev,supply],supply.date),'已完成评分')
assert.equal(cycleStatus([dev,supply],'2027-01-01'),'待周期重新评分')
assert.equal(cycleStatus([dev,supply],supply.date,true),'评分异常')
const tax = {rate:'13',points:8}
assert.deepEqual(invoiceChanged('无',tax),{rate:'0',points:0})
assert.deepEqual(invoiceChanged('增值税普通票',tax),tax)
assert.deepEqual(factoryProcesses(['A'],['A','C','C']),['A','C'])
assert.deepEqual(factoryProcesses(['A'],[]),['A'])
const line = { fabricDate:'05-01', accessoryDate:'05-09' }
assert.deepEqual(['面料','辅料','未知'].map(kind => readyDate({...line,kind})), ['05-01','05-09','—'])
assert.equal(readyDate({kind:'辅料',fabricDate:'05-01'}),'—')
const asset = { request:'R', status:'借用审核中' }
assert(canRelease(asset,'R'))
assert(!canRelease(asset,'S'))
assert(!canRelease({...asset,status:'借用'},'R'))
assert(!canRelease({...asset,request:''},''))

const db = new DatabaseSync(':memory:')
db.exec(`CREATE TABLE original(supplier TEXT,category TEXT,attribute TEXT,PRIMARY KEY(supplier,category));
CREATE TABLE submitted(supplier TEXT,request TEXT,category TEXT,attribute TEXT,PRIMARY KEY(supplier,request,category));
INSERT INTO original VALUES ('X','A','主要分类'),('X','B','其他分类'),('Y','C','其他分类');
INSERT INTO submitted VALUES ('X','R','A','主要分类'),('Y','R','Z','其他分类'),('X','S','U','其他分类');`)
const q = db.prepare(read('delta.sql'))
const run = () => q.all({supplier:'X',request:'R'}).map(r => [r.category,r.next_attribute,r.event])
assert.deepEqual(run(), [])
db.exec("INSERT INTO submitted VALUES ('X','R','C','其他分类')")
assert.deepEqual(run(), [['C',other,'新增']])
db.exec("UPDATE submitted SET attribute='其他分类' WHERE category='A'; INSERT INTO submitted VALUES ('X','R','B','主要分类')")
assert.deepEqual(run(), [['C',other,'新增']])
db.exec("DELETE FROM submitted WHERE supplier='X' AND request='R'")
assert.deepEqual(run(), [])
db.close()
console.log('通过：布局、动作流字段、只追加分类、半年评分、无票归零、工艺去重、日期选择、释放条件、SQLite 差异与隔离')

// 仅验证去重口径，页面筛选与穿透仍需在 E10 验收。
{
  const sample = new DatabaseSync(':memory:')
  sample.exec(`
    CREATE TABLE rating(category TEXT, vendor TEXT, grade TEXT, removed INTEGER);
    INSERT INTO rating VALUES
      ('X','A','C',0), ('X',' A ','C',0), ('Y','A','C',0),
      ('Z','A','B',0), ('Z','B',NULL,0), ('Z','C','B',1), ('X',' ','C',0);
  `)
  const counts = sample.prepare(`
    SELECT count(DISTINCT CASE WHEN grade='C' THEN trim(vendor) END),
           count(DISTINCT CASE WHEN grade='B' THEN trim(vendor) END),
           count(DISTINCT CASE WHEN grade IS NULL THEN trim(vendor) END),
           count(DISTINCT trim(vendor))
    FROM rating WHERE removed=0 AND trim(vendor)<>''
      AND (? IS NULL OR category=?)
  `)
  const totals = category => Object.values(counts.get(category, category))
  assert.deepEqual(totals(null), [1, 1, 1, 2])
  assert.deepEqual(totals('X'), [1, 0, 0, 1])
  assert.deepEqual(totals('Z'), [0, 1, 1, 2])
  assert.deepEqual(totals('empty'), [0, 0, 0, 0])
  sample.close()
  console.log('通过：分级去重、跨等级总数、分类筛选、未定级、已解除和空分类')
}
