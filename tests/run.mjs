import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { DatabaseSync } from 'node:sqlite'
import { mergeCategories, readyDate, canRelease } from '../examples/rules.mjs'

const read = name => readFileSync(new URL('../examples/' + name, import.meta.url), 'utf8')
const layout = JSON.parse(read('layout.json'))
const flow = JSON.parse(read('actionflow.json'))
assert.equal(layout.editable, false)
assert.equal(layout.columns.length, 6)
const primary = '主要分类', other = '其他分类'
const row = (category, attribute) => ({ category, attribute })
const original = [row('A', primary), row('B', other)]
for (const items of [[], [original[0]], [original[1]]]) {
  assert.deepEqual(mergeCategories(original, items), { rows: original, changes: [] })
}
assert.throws(() => mergeCategories(original, [row('B', primary)]), /恰好/)
assert.throws(() => mergeCategories(original, [row('A', other)]), /恰好/)
assert.throws(() => mergeCategories(original, [original[1],original[1]]), /重复/)
assert.throws(() => mergeCategories(original, [row('A', '')]), /不完整/)
assert.deepEqual(mergeCategories(original,[row('A', other),row('B', primary)]).changes,
  [{path:'A',before:primary,after:other,event:'调整'}, {path:'B',before:other,after:primary,event:'调整'}])
const extra = mergeCategories(original,[row('C',other)]).changes
assert.deepEqual(extra,[{path:'C',before:'',after:other,event:'新增'}])
assert.deepEqual(Object.keys(extra[0]), flow.detailFields)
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
const run = () => q.all({supplier:'X',request:'R'}).map(r => [r.category,r.previous_attribute,r.next_attribute,r.event])
assert.deepEqual(run(), [])
db.exec("INSERT INTO submitted VALUES ('X','R','C','其他分类')")
assert.deepEqual(run(), [['C',null,other,'新增']])
db.exec("UPDATE submitted SET attribute='其他分类' WHERE category='A'; INSERT INTO submitted VALUES ('X','R','B','主要分类')")
assert.deepEqual(run(), [['A',primary,other,'调整'],['B',other,primary,'调整'],['C',null,other,'新增']])
db.exec("DELETE FROM submitted WHERE supplier='X' AND request='R'")
assert.deepEqual(run(), [])
db.close()
console.log('通过：布局、动作流字段、分类合并、日期选择、释放条件、SQLite 差异与隔离')
