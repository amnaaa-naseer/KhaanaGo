import { createServer } from 'node:http'
import { readFileSync, writeFileSync, mkdirSync, existsSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'

const root = dirname(fileURLToPath(import.meta.url))
const statePath = join(root, 'data', 'state.json')

const defaultRiderRatings = () => [
  { id: 'RAT-1', riderId: 'rider', orderId: 'KG-1039', customer: 'Ayesha Khan', rating: 5, comment: 'Arrived right on time and handled the cake carefully.', date: '2026-12-01' },
  { id: 'RAT-2', riderId: 'rider', orderId: 'KG-1035', customer: 'Bilal Ahmed', rating: 5, comment: 'Polite rider and clear delivery updates.', date: '2026-11-30' },
  { id: 'RAT-3', riderId: 'rider', orderId: 'KG-1031', customer: 'Sana Tariq', rating: 4, comment: 'Quick pickup from BakeCharm, smooth handover.', date: '2026-11-29' },
]

export function freshState() {
  return {
    vendors: [
      { id: 'bakecharm', name: 'BakeCharm', cuisine: 'Bakery', dietary: ['Vegetarian'], area: 'F-11 Markaz, Islamabad', rating: 4.7, open: true, intakePercent: 72, etaMin: 40, etaMax: 55, fragile: true },
      { id: 'lazeez', name: 'Lazeez Karahi', cuisine: 'Pakistani', dietary: ['Halal'], area: 'G-9, Islamabad', rating: 4.5, open: true, intakePercent: 40, etaMin: 25, etaMax: 35, fragile: false },
      { id: 'margalla', name: 'Margalla Grill', cuisine: 'BBQ', dietary: ['Halal'], area: 'F-10, Islamabad', rating: 4.2, open: false, opensAt: '12:00', intakePercent: 0, etaMin: 30, etaMax: 40, fragile: false },
    ],
    menu: [
      { id: 'cake', vendorId: 'bakecharm', name: 'Chocolate fudge cake', price: 1850, category: 'Cakes', available: true, customizable: true, fragile: true, allergens: 'Milk, egg, gluten', kcal: 420, prepMinutes: 50 },
      { id: 'brownie', vendorId: 'bakecharm', name: 'Walnut brownie', price: 450, category: 'Cakes', available: false, customizable: false, fragile: false, allergens: 'Nuts, gluten', kcal: 310, prepMinutes: 15 },
      { id: 'karahi', vendorId: 'lazeez', name: 'Chicken karahi', price: 1450, category: 'Mains', available: true, customizable: true, fragile: false, allergens: 'Dairy', kcal: 640, prepMinutes: 30 },
    ],
    slots: [
      { id: '1830', vendorId: 'bakecharm', label: '6:30 PM', booked: 4, limit: 10 },
      { id: '1900', vendorId: 'bakecharm', label: '7:00 PM', booked: 7, limit: 10 },
      { id: '1930', vendorId: 'bakecharm', label: '7:30 PM', booked: 9, limit: 10 },
      { id: '2030', vendorId: 'bakecharm', label: '8:30 PM', booked: 2, limit: 10 },
      { id: 'lz1900', vendorId: 'lazeez', label: '7:00 PM', booked: 3, limit: 10 },
      { id: 'lz1930', vendorId: 'lazeez', label: '7:30 PM', booked: 5, limit: 10 },
    ],
    stock: [
      { id: 'flour', name: 'Flour', unit: 'kg', quantity: 8, reorderAt: 5, storage: 'Dry' },
      { id: 'cream', name: 'Cream', unit: 'L', quantity: 2, reorderAt: 3, storage: 'Chilled' },
      { id: 'eggs', name: 'Eggs', unit: 'pcs', quantity: 24, reorderAt: 12, storage: 'Chilled' },
    ],
    recipes: {
      cake: [{ ingredientId: 'flour', quantity: 0.4, unit: 'kg' }, { ingredientId: 'cream', quantity: 0.2, unit: 'L' }, { ingredientId: 'eggs', quantity: 3, unit: 'pcs' }],
    },
    orders: [],
    holds: [],
    invoices: [],
    complaints: [{ id: 'C-12', subject: 'Late delivery', status: 'Open', vendorId: 'lazeez' }],
    offers: [{ id: 'weekday', name: 'Weekday cake', status: 'Active', detail: '10% off before 5 pm' }],
    buffers: [{ id: 'rain', name: 'Rain', area: 'Islamabad', percent: 15 }, { id: 'peak', name: 'Dinner peak', area: 'F-11', percent: 10 }],
    users: [
      { id: 'cust', role: 'customer', name: 'Ayesha Khan', identifier: '03001234567', password: 'password12' },
      { id: 'owner', role: 'vendor_owner', name: 'BakeCharm owner', identifier: 'owner@bakecharm.test', password: 'password12' },
      { id: 'staff', role: 'vendor_staff', name: 'Kitchen staff', identifier: 'staff@bakecharm.test', password: 'password12' },
      { id: 'rider', role: 'rider', name: 'Hamza Ali', identifier: '03007654321', password: 'password12', vehicle: 'Motorbike', approved: true },
      { id: 'admin', role: 'admin', name: 'Platform admin', identifier: 'admin@khaanago.test', password: 'password12' },
    ],
    submissions: {},
    audit: [],
    alerts: [],
    finance: { revenue: 0, commission: 0, expenses: 1200 },
    riderRatings: defaultRiderRatings(),
    movements: [],
    expenseLines: [{ id: 'exp-start', category: 'Starting costs', amount: 1200, date: '2026-12-01' }],
    payments: [],
    nextOrder: 1042,
    demo: true,
  }
}

let state = freshState()
const sessions = new Map()

function deliveryCode(orderNumber) {
  return String(100000 + (orderNumber * 7919) % 900000)
}

function actor(req) {
  const header = String(req.headers.authorization || '')
  const token = header.startsWith('Bearer ') ? header.slice(7) : ''
  return sessions.get(token) || null
}

export function loadState() {
  if (existsSync(statePath)) {
    state = JSON.parse(readFileSync(statePath, 'utf8'))
  } else {
    resetState()
  }
  return state
}

export function resetState() {
  state = freshState()
  persist()
  return state
}

function persist() {
  mkdirSync(dirname(statePath), { recursive: true })
  writeFileSync(statePath, JSON.stringify(state, null, 2))
}

function band(percent) {
  if (percent >= 85) return 'Full'
  if (percent >= 60) return 'Limited'
  return 'Available'
}

function slotView(slot) {
  const percent = Math.round((slot.booked / slot.limit) * 100)
  return { ...slot, percent, band: band(percent), bookable: percent < 85 }
}

function riderCard(user) {
  return { id: user.id, name: user.name, vehicle: user.vehicle || 'Motorbike' }
}

function availableRider() {
  const riders = state.users.filter((user) => user.role === 'rider' && user.approved !== false)
  const busy = new Set(state.orders.filter((order) => order.status === 'picked_up' && order.riderId).map((order) => order.riderId))
  return riders.find((user) => !busy.has(user.id)) || riders[0] || null
}

function assignRider(order) {
  const existing = order.riderId ? state.users.find((user) => user.id === order.riderId && user.role === 'rider') : null
  const rider = existing || availableRider()
  if (!rider) return null
  order.riderId = rider.id
  order.rider = riderCard(rider)
  return rider
}

function openPickupAlert(order, rider) {
  state.alerts = state.alerts || []
  const existing = state.alerts.find((alert) => alert.orderId === order.id && alert.type === 'pickup' && alert.status === 'open')
  if (existing) {
    existing.riderId = rider.id
    return existing
  }
  const alert = {
    id: `ALERT-${order.id}`,
    type: 'pickup',
    orderId: order.id,
    riderId: rider.id,
    status: 'open',
    vendorName: order.vendorName,
    slotLabel: order.slotLabel,
    createdAt: new Date().toISOString(),
  }
  state.alerts.push(alert)
  return alert
}

function closePickupAlert(order) {
  for (const alert of state.alerts || []) {
    if (alert.orderId === order.id && alert.type === 'pickup' && alert.status === 'open') alert.status = 'closed'
  }
}

function visibleOrders(user) {
  if (!user) return []
  if (user.role === 'customer') return state.orders.filter((order) => order.customerId === user.id)
  if (user.role === 'vendor_owner' || user.role === 'vendor_staff') return state.orders.filter((order) => order.vendorId === 'bakecharm')
  if (user.role === 'rider') return state.orders.filter((order) => order.riderId === user.id && ['ready', 'ready_for_pickup', 'picked_up', 'delivered'].includes(order.status))
  return state.orders
}

function publicState(user) {
  ensureBooks()
  const role = user?.role
  const hideRecipes = !user || role === 'vendor_staff' || role === 'customer' || role === 'rider'
  return {
    demo: true,
    simulation: 'Payments, maps, nutrition lookup, and the assistant are simulated.',
    vendors: state.vendors,
    menu: state.menu,
    slots: state.slots.map(slotView),
    orders: visibleOrders(user),
    stock: state.stock,
    recipes: hideRecipes ? null : state.recipes,
    invoices: state.invoices,
    complaints: state.complaints,
    buffers: state.buffers,
    finance: !user || role === 'vendor_staff' || role === 'customer' || role === 'rider' ? null : state.finance,
    movements: !user || role === 'vendor_staff' || role === 'customer' || role === 'rider' ? [] : (state.movements || []),
    expenseLines: !user || role === 'vendor_staff' || role === 'customer' || role === 'rider' ? null : (state.expenseLines || []),
    payments: !user || role === 'vendor_staff' || role === 'customer' || role === 'rider' ? null : (state.payments || []),
    riders: state.users.filter((user) => user.role === 'rider').map((user) => ({ name: user.name, vehicle: user.vehicle, approved: user.approved })),
    riderRatings: (state.riderRatings || []).filter((item) => !user || user.role !== 'rider' || item.riderId === user.id),
    offers: state.offers || [],
    alerts: role === 'rider' ? (state.alerts || []).filter((alert) => alert.riderId === user.id && alert.status === 'open') : [],
    team: state.users.filter((user) => user.role === 'vendor_owner' || user.role === 'vendor_staff').map((user) => ({ name: user.name, role: user.role === 'vendor_owner' ? 'Owner' : 'Kitchen' })),
    submissions: state.submissions,
    audit: state.audit.slice(-40),
    capacity: {
      ordersPerHour: 12,
      intakePercent: state.vendors[0].intakePercent,
      band: band(state.vendors[0].intakePercent),
      paused: state.vendors[0].intakePercent >= 85,
    },
  }
}

function json(res, code, body) {
  res.writeHead(code, {
    'content-type': 'application/json',
    'access-control-allow-origin': '*',
    'access-control-allow-headers': 'content-type, authorization, x-role',
    'access-control-allow-methods': 'GET,POST,PATCH,OPTIONS',
  })
  res.end(JSON.stringify(body))
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    const chunks = []
    req.on('data', (c) => chunks.push(c))
    req.on('end', () => {
      const raw = Buffer.concat(chunks).toString('utf8')
      if (!raw) return resolve({})
      try { resolve(JSON.parse(raw)) } catch (err) { reject(err) }
    })
  })
}

const OWNER_BOOKS = new Set([
  'E8-US1-UI1', 'E8-US1-UI2', 'E8-US2-UI1', 'E8-US4-UI1',
  'E9-US1-UI4', 'E9-US1-UI5',
  'E10-US1-UI2', 'E10-US1-UI3', 'E10-US2-UI1', 'E10-US3-UI2', 'E10-US4-UI1', 'E10-US4-UI2',
  'E12-US1-UI1', 'E12-US1-UI2', 'E12-US1-UI3', 'E12-US1-UI4', 'E12-US2-UI1', 'E12-US3-UI1',
])

function ensureBooks() {
  if (!Array.isArray(state.movements)) state.movements = []
  if (!Array.isArray(state.payments)) state.payments = []
  if (!Array.isArray(state.riderRatings)) {
    state.riderRatings = defaultRiderRatings()
  }
  if (!Array.isArray(state.expenseLines)) {
    state.expenseLines = [{ id: 'exp-start', category: 'Starting costs', amount: Number(state.finance?.expenses || 0), date: '2026-12-01' }]
  }
}

function stockByName(value) {
  const key = String(value || '').trim().toLowerCase()
  return state.stock.find((item) => item.id === key || item.name.toLowerCase() === key)
}

function asNumber(value) {
  if (value == null || String(value).trim() === '') return null
  const number = Number(value)
  return Number.isFinite(number) ? number : NaN
}

function applyBooks(id, fields, user) {
  ensureBooks()
  if (id === 'E8-US1-UI2') {
    const next = []
    for (const ingredientId of ['flour', 'cream', 'eggs']) {
      const quantity = asNumber(fields[ingredientId])
      const item = state.stock.find((row) => row.id === ingredientId)
      if (!item || quantity == null || Number.isNaN(quantity) || quantity < 0) {
        return { status: 400, error: 'Enter a quantity for flour, cream, and eggs.' }
      }
      next.push({ ingredientId, quantity, unit: item.unit })
    }
    state.recipes.cake = next
    return null
  }
  if (id === 'E9-US1-UI2') {
    const quantity = asNumber(fields.quantity)
    const reorderAt = asNumber(fields.reorderAt)
    const name = String(fields.name || '').trim()
    const unit = String(fields.unit || '').trim()
    if (!name || !unit || quantity == null || Number.isNaN(quantity) || quantity < 0) {
      return { status: 400, error: 'Enter a name, a unit, and a quantity.' }
    }
    const ingredientId = name.toLowerCase().replace(/\s+/g, '-')
    if (state.stock.some((item) => item.id === ingredientId)) return { status: 409, error: 'That ingredient is already in stock.' }
    state.stock.push({ id: ingredientId, name, unit, quantity, reorderAt: reorderAt == null || Number.isNaN(reorderAt) ? 0 : reorderAt, storage: 'Dry' })
    return null
  }
  if (id === 'E9-US1-UI3') {
    const item = stockByName(fields.ingredient)
    const quantity = asNumber(fields.quantity)
    if (!item || quantity == null || Number.isNaN(quantity) || quantity <= 0) return { status: 400, error: 'Choose an ingredient and a purchase quantity.' }
    item.quantity = +(item.quantity + quantity).toFixed(2)
    state.movements.push({ id: `mv-${state.movements.length + 1}`, type: 'intake', ingredientId: item.id, quantity, reason: 'Purchase', at: new Date().toISOString(), actor: user.name })
    return null
  }
  if (id === 'E9-US3-UI1') {
    const item = stockByName(fields.ingredient)
    const quantity = asNumber(fields.quantity)
    const reason = String(fields.reason || '').trim()
    if (!item || quantity == null || Number.isNaN(quantity) || quantity <= 0 || !reason) return { status: 400, error: 'Enter an ingredient, a quantity, and a reason.' }
    if (quantity > Number(item.quantity)) return { status: 400, error: 'That quantity is more than what is on hand.' }
    item.quantity = +(item.quantity - quantity).toFixed(2)
    state.movements.push({ id: `mv-${state.movements.length + 1}`, type: 'wastage', ingredientId: item.id, quantity, reason, at: new Date().toISOString(), actor: user.name })
    return null
  }
  if (id === 'E9-US1-UI4' || id === 'E9-US1-UI5') {
    const item = stockByName(fields.ingredient)
    const quantity = asNumber(fields.quantity)
    if (!item || quantity == null || Number.isNaN(quantity) || quantity < 0) return { status: 400, error: 'That ingredient is not in stock.' }
    const recipe = state.recipes.cake || []
    const existing = recipe.find((part) => part.ingredientId === item.id)
    if (existing) existing.quantity = quantity
    else recipe.push({ ingredientId: item.id, quantity, unit: item.unit })
    state.recipes.cake = recipe
    return null
  }
  if (id === 'E10-US2-UI1') {
    const invoice = state.invoices.find((row) => row.id === String(fields.invoice || '').trim())
    const amount = asNumber(fields.amount)
    const method = String(fields.method || '').trim()
    const reference = String(fields.reference || '').trim()
    if (!invoice || amount == null || Number.isNaN(amount) || amount <= 0 || !method || !reference) return { status: 400, error: 'Choose an invoice, a method, an amount, and a reference.' }
    if ((state.payments || []).some((payment) => payment.reference === reference)) return null
    state.payments.push({ id: `pay-${state.payments.length + 1}`, invoiceId: invoice.id, amount, method, reference, kind: 'payment', at: new Date().toISOString() })
    return null
  }
  if (id === 'E10-US3-UI2') {
    const invoice = state.invoices.find((row) => row.id === String(fields.invoice || '').trim())
    const amount = asNumber(fields.amount)
    if (!invoice || amount == null || Number.isNaN(amount) || amount <= 0) return { status: 400, error: 'Choose an invoice and a refund amount.' }
    state.payments.push({ id: `pay-${state.payments.length + 1}`, invoiceId: invoice.id, amount, method: 'Refund', reference: `refund-${state.payments.length + 1}`, kind: 'refund', at: new Date().toISOString() })
    invoice.refund = 'Refund recorded'
    return null
  }
  if (id === 'E10-US4-UI1') {
    const invoice = state.invoices.find((row) => row.id === String(fields.invoice || '').trim())
    const amount = asNumber(fields.amount)
    if (!invoice || amount == null || Number.isNaN(amount) || amount < 0) return { status: 400, error: 'Choose a cash invoice and the amount collected.' }
    if (amount === Number(invoice.total) && String(invoice.status).includes('COD')) invoice.status = 'Reconciled – COD'
    else invoice.difference = +(amount - Number(invoice.total)).toFixed(2)
    return null
  }
  if (id === 'E10-US4-UI2') {
    const invoice = state.invoices.find((row) => row.id === String(fields.invoice || '').trim())
    const note = String(fields.note || '').trim()
    if (!invoice || !note) return { status: 400, error: 'Choose an invoice and write the note.' }
    invoice.flag = note
    return null
  }
  if (id === 'E11-US1-UI2') {
    const name = String(fields.name || '').trim()
    const detail = String(fields.detail || '').trim()
    if (!name || !detail) return { status: 400, error: 'Enter the offer name and what it does.' }
    state.offers.push({ id: `offer-${state.offers.length + 1}`, name, status: 'Active', detail, uses: 0 })
    return null
  }
  if (id === 'E11-US2-UI1') {
    const name = String(fields.name || '').trim()
    const labels = String(fields.items || '').split(',').map((part) => part.trim().toLowerCase()).filter(Boolean)
    const price = asNumber(fields.price)
    if (!name || !labels.length || price == null || Number.isNaN(price) || price < 0) return { status: 400, error: 'Enter a name, the items, and a bundle price.' }
    const matched = labels.map((label) => state.menu.find((item) => item.name.toLowerCase() === label))
    if (matched.some((item) => !item)) return { status: 400, error: 'That item is not on the menu.' }
    if (matched.some((item) => item.available === false)) return { status: 409, error: 'That combo is not offered because an item is sold out.' }
    state.offers.push({ id: `combo-${state.offers.length + 1}`, name, status: 'Active', detail: `Combo Rs ${price}`, uses: 0, items: matched.map((item) => item.id) })
    return null
  }
  if (id === 'E12-US1-UI4') {
    const amount = asNumber(fields.amount)
    const category = String(fields.category || '').trim()
    const date = String(fields.date || '').trim()
    if (!category || !date || amount == null || Number.isNaN(amount)) return { status: 400, error: 'Enter a category, an amount, and a date.' }
    if (amount < 0) return { status: 400, error: 'An expense cannot be negative.' }
    state.expenseLines.push({ id: `exp-${state.expenseLines.length + 1}`, category, amount, date })
    state.finance.expenses = +state.expenseLines.reduce((sum, line) => sum + Number(line.amount), 0).toFixed(2)
    return null
  }
  return null
}

export function handle(req, res, body) {
  const url = new URL(req.url, 'http://127.0.0.1')
  const user = actor(req)
  if (req.method === 'OPTIONS') return json(res, 204, {})
  if (url.pathname === '/health') return json(res, 200, { ok: true })
  if (url.pathname === '/v1/demo/reset' && req.method === 'POST') return json(res, 200, resetState())
  if (url.pathname === '/v1/state' && req.method === 'GET') return json(res, 200, publicState(user))

  if (url.pathname === '/v1/auth/login' && req.method === 'POST') {
    const password = String(body.password || '')
    if (!body.identifier || !password) return json(res, 400, { error: 'Enter your mobile or email and a password.' })
    if (password.length < 8 || password.length > 128) return json(res, 400, { error: 'Password must be 8 to 128 characters. This check is provisional and awaiting review.' })
    const user = state.users.find((u) => u.identifier === body.identifier && (!body.role || u.role === body.role))
    if (!user || password !== (user.password || 'password12')) return json(res, 401, { error: 'Those details do not match an account.' })
    const token = `demo-${user.id}`
    sessions.set(token, user)
    const { password: _secret, ...safeUser } = user
    return json(res, 200, { user: safeUser, token, demo: true, note: 'Demo sign-in. Passwords are not hashed or stored. This is not production authentication.' })
  }

  const hold = url.pathname.match(/^\/v1\/slots\/([^/]+)\/hold$/)
  if (hold && req.method === 'POST') {
    if (!user) return json(res, 401, { error: 'Sign in before holding a slot.' })
    const slot = state.slots.find((item) => item.id === hold[1])
    if (!slot || !slotView(slot).bookable) return json(res, 409, { error: 'That slot is full. Choose another time.' })
    const expiresAt = new Date(Date.now() + 300000).toISOString()
    state.holds = state.holds.filter((item) => item.expiresAt > new Date().toISOString() && !(item.userId === user.id && item.slotId === slot.id))
    state.holds.push({ userId: user.id, slotId: slot.id, expiresAt })
    persist()
    return json(res, 200, { slotId: slot.id, expiresAt, holdSeconds: 300 })
  }

  if (url.pathname === '/v1/orders' && req.method === 'POST') {
    if (!user || user.role !== 'customer') return json(res, 401, { error: 'Sign in as a customer before placing an order.' })
    if (body.simulateFailure === true) return json(res, 402, { error: 'Payment did not go through. Your order has not been placed.' })
    const requested = body.lines || []
    if (!requested.length) return json(res, 400, { error: 'Your cart is empty.' })
    const lines = []
    let vendorId = null
    for (const line of requested) {
      const item = state.menu.find((entry) => entry.id === line.id)
      if (!item) return json(res, 400, { error: 'That item is not on the menu.' })
      if (!item.available) return json(res, 409, { error: 'That item is sold out.' })
      if (vendorId && item.vendorId !== vendorId) return json(res, 409, { error: 'A cart can only contain one kitchen.' })
      vendorId = item.vendorId
      const qty = Math.max(1, Math.min(20, Number(line.qty) || 1))
      lines.push({ id: item.id, name: item.name, price: item.price, qty, fragile: !!item.fragile, note: String(line.note || '').slice(0, 500) })
    }
    const vendor = state.vendors.find((v) => v.id === vendorId)
    if (!vendor || !vendor.open) return json(res, 409, { error: 'This kitchen is closed.' })
    const slot = state.slots.find((s) => s.id === body.slotId && s.vendorId === vendor.id)
    if (!slot || !slotView(slot).bookable) return json(res, 409, { error: 'That slot is full. Choose another time.' })
    const now = new Date().toISOString()
    const liveHold = state.holds.find((item) => item.userId === user.id && item.slotId === slot.id && item.expiresAt > now)
    if (!liveHold) return json(res, 409, { error: 'That slot hold expired. Pick another time.' })
    if (lines.some((line) => line.fragile) && body.delivery === 'pooled') {
      return json(res, 409, { error: 'A fragile item must use express delivery.' })
    }
    const food = lines.reduce((sum, line) => sum + line.price * line.qty, 0)
    const deliveryBase = body.delivery === 'pooled' ? 120 : 180
    const discount = body.delivery === 'pooled' ? Math.round(deliveryBase * 0.3) : 0
    const number = state.nextOrder++
    const id = `KG-${number}`
    const order = {
      id,
      vendorId: vendor.id,
      customerId: user.id,
      lines,
      slotId: slot.id,
      slotLabel: slot.label,
      delivery: body.delivery || 'express',
      payment: body.payment || 'Cash on delivery',
      status: 'new',
      food,
      deliveryFee: deliveryBase - discount,
      discount,
      total: food + deliveryBase - discount,
      code: deliveryCode(number),
      customer: user.name,
      vendorName: vendor.name,
      createdAt: now,
      events: { placed: now },
    }
    state.holds = state.holds.filter((item) => !(item.userId === user.id && item.slotId === slot.id))
    slot.booked += 1
    vendor.intakePercent = Math.min(100, vendor.intakePercent + 8)
    state.orders.unshift(order)
    state.audit.push({ at: order.createdAt, actor: 'customer', action: `Placed ${id}`, screen: 'E3-US2-UI2' })
    persist()
    return json(res, 201, order)
  }

  const stage = url.pathname.match(/^\/v1\/orders\/([^/]+)\/(accept|ready|handoff|pickup|deliver|cancel)$/)
  if (stage && req.method === 'POST') {
    if (!user) return json(res, 401, { error: 'Sign in to update an order.' })
    const order = state.orders.find((o) => o.id === stage[1])
    if (!order) return json(res, 404, { error: 'Order not found.' })
    const action = stage[2]
    const kitchen = user.role === 'vendor_owner' || user.role === 'vendor_staff'
    const allowed = (action === 'accept' || action === 'ready' || action === 'handoff') ? kitchen : (action === 'pickup' || action === 'deliver') ? user.role === 'rider' : action === 'cancel' && (kitchen || user.id === order.customerId)
    if (!allowed) return json(res, 403, { error: 'You do not have access to this page.' })
    order.events = order.events || {}
    const at = new Date().toISOString()
    const assignedToRider = !order.riderId || order.riderId === user.id
    let handled = false
    if (action === 'accept' && order.status === 'new') {
      order.status = 'preparing'
      order.events.accepted = at
      handled = true
    } else if (action === 'ready' && order.status === 'preparing') {
      order.status = 'ready'
      order.events.preparing = at
      const rider = assignRider(order)
      if (rider) openPickupAlert(order, rider)
      handled = true
    } else if (action === 'handoff' && (order.status === 'ready' || order.status === 'ready_for_pickup')) {
      const rider = assignRider(order)
      if (!rider) return json(res, 409, { error: 'No rider is available for this order.' })
      if (order.status === 'ready') {
        order.status = 'ready_for_pickup'
        order.events.handedToRider = at
      }
      openPickupAlert(order, rider)
      handled = true
    } else if (action === 'pickup' && (order.status === 'ready' || order.status === 'ready_for_pickup') && assignedToRider) {
      order.status = 'picked_up'
      order.riderId = user.id
      order.rider = riderCard(user)
      order.events.ready = at
      closePickupAlert(order)
      handled = true
    } else if (action === 'pickup' && order.status === 'picked_up' && assignedToRider) {
      handled = true
    } else if (action === 'deliver' && order.status === 'delivered' && assignedToRider) {
      handled = true
    } else if (action === 'deliver' && order.status === 'picked_up') {
      if (body.code !== order.code) return json(res, 400, { error: 'That code does not match. The delivery stays incomplete.' })
      order.status = 'delivered'
      order.events.onTheWay = at
      order.events.delivered = at
      for (const line of order.lines) {
        const recipe = state.recipes[line.id] || []
        for (const part of recipe) {
          const item = state.stock.find((s) => s.id === part.ingredientId)
          if (item) item.quantity = Math.max(0, +(item.quantity - part.quantity * line.qty).toFixed(2))
        }
      }
      const commission = Math.round(order.food * 0.15)
      state.finance.revenue += order.total
      state.finance.commission += commission
      state.invoices.unshift({ id: `INV-${order.id}`, orderId: order.id, total: order.total, commission, status: order.payment === 'Cash on delivery' ? 'Pending – COD' : 'Paid (simulated)' })
      handled = true
    } else if (action === 'cancel' && !['picked_up', 'delivered'].includes(order.status)) {
      order.status = 'cancelled'
      const slot = state.slots.find((s) => s.id === order.slotId)
      if (slot) slot.booked = Math.max(0, slot.booked - 1)
      handled = true
    }
    if (!handled) {
      if (action === 'pickup' && order.riderId && order.riderId !== user.id) return json(res, 409, { error: 'This order is assigned to another rider.' })
      if (action === 'pickup') return json(res, 409, { error: 'This order is not ready for pickup yet.' })
      return json(res, 409, { error: `Cannot ${action} an order that is ${order.status}.` })
    }
    state.audit.push({ at: new Date().toISOString(), actor: user.role, action: `${action} ${order.id}`, screen: body.screen || '' })
    persist()
    return json(res, 200, order)
  }

  const rate = url.pathname.match(/^\/v1\/orders\/([^/]+)\/rate$/)
  if (rate && req.method === 'POST') {
    ensureBooks()
    if (!user || user.role !== 'customer') return json(res, 401, { error: 'Sign in as a customer to leave a rating.' })
    const order = state.orders.find((o) => o.id === rate[1])
    if (!order) return json(res, 404, { error: 'Order not found.' })
    if (order.customerId && order.customerId !== user.id) return json(res, 403, { error: 'You cannot rate this order.' })
    if (order.status !== 'delivered') return json(res, 409, { error: 'You can rate the rider once the order is delivered.' })
    const stars = Number(body.rating)
    if (!Number.isInteger(stars) || stars < 1 || stars > 5) return json(res, 400, { error: 'Select a 1 to 5 star rating.' })
    const comment = String(body.comment || '').trim().slice(0, 500)
    const at = new Date().toISOString()
    const entry = {
      id: `RAT-${order.id}`,
      riderId: order.riderId || 'rider',
      orderId: order.id,
      customer: order.customer || user.name || 'Customer',
      rating: stars,
      comment: comment || 'No written comment.',
      date: at.slice(0, 10),
    }
    const existingIndex = state.riderRatings.findIndex((item) => item.orderId === order.id)
    if (existingIndex >= 0) {
      state.riderRatings[existingIndex] = entry
    } else {
      state.riderRatings.unshift(entry)
    }
    order.riderRating = { rating: stars, comment: entry.comment, ratedAt: at }
    state.audit.push({ at, actor: user.role, action: `Rated rider for ${order.id} (${stars}★)`, screen: 'E17-US1-UI1' })
    persist()
    return json(res, 200, { order, riderRating: entry, riderRatings: state.riderRatings })
  }

  const submit = url.pathname.match(/^\/v1\/screens\/([^/]+)\/submit$/)
  if (submit && req.method === 'POST') {
    const id = decodeURIComponent(submit[1])
    const ownerOnly = /finance|recipe|nutrition|bom|profit/i.test(id + JSON.stringify(body)) || OWNER_BOOKS.has(id)
    if (!user) return json(res, 401, { error: 'Sign in before saving.' })
    if (user.role === 'vendor_staff' && ownerOnly) return json(res, 403, { error: 'You do not have access to this page.' })
    const rejected = applyBooks(id, body.fields || {}, user)
    if (rejected) return json(res, rejected.status, { error: rejected.error })
    state.submissions[id] = { ...body.fields, savedAt: new Date().toISOString() }
    state.audit.push({ at: state.submissions[id].savedAt, actor: user.role, action: `Saved ${id}`, screen: id })
    persist()
    return json(res, 200, { ok: true, saved: state.submissions[id] })
  }

  return json(res, 404, { error: 'Not found' })
}

export function start(port = 8787) {
  loadState()
  const server = createServer(async (req, res) => {
    try {
      const body = await readBody(req)
      handle(req, res, body)
    } catch {
      json(res, 400, { error: 'The request could not be read.' })
    }
  })
  return new Promise((resolve) => server.listen(port, '127.0.0.1', () => resolve(server)))
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  const port = Number(process.env.PORT || 8787)
  start(port).then(() => console.log(`KhaanaGo mock API on http://127.0.0.1:${port}`))
}
