import { useEffect, useMemo, useState, type FormEvent, type ReactNode } from 'react'
import catalog from '../../screen-catalog/screens.json'
import { api, setToken } from './api'
import { KitchenBoard } from './KitchenBoard'
import { Button, Card, Chip, EmptyState, ErrorState, Skeleton } from './ui'
import './tokens.css'

export type ScreenSpec = {
  id: string
  title: string
  role: string
  priority: string
  kind: string
  module: string
  family: string
  requirements: string
  stories: string
  clauses: string[]
  ownerOnly: boolean
}

const screens = catalog as ScreenSpec[]

export function screensFor(role: 'vendor' | 'admin') {
  return screens.filter((screen) => screen.role === role || screen.role === 'shared')
}

function staffDenied(spec: ScreenSpec) {
  return spec.id !== 'E7-US3-UI1'
}

export const vendorModules = [
  { id: 'E1-US3-UI5', label: 'Dashboard', staff: false },
  { id: 'E7-US3-UI1', label: 'Live Orders', staff: true },
  { id: 'E2-US2-UI1', label: 'Menu', staff: false },
  { id: 'E9-US4-UI1', label: 'Inventory (BOM/MRP)', staff: false },
  { id: 'E5-US1-UI3', label: 'Capacity', staff: false },
  { id: 'E11-US1-UI1', label: 'Offers', staff: false },
  { id: 'E12-US1-UI1', label: 'Finance', staff: false },
  { id: 'E1-US4-UI1', label: 'Staff', staff: false },
  { id: 'E2-US1-UI1', label: 'Settings', staff: false },
]

export function modulesFor(actor: string) {
  return vendorModules.filter((item) => actor === 'vendor_owner' || item.staff)
}

export function hiddenFromNav(spec: ScreenSpec) {
  const title = spec.title.toLowerCase()
  return title.includes('sign-in') || title.includes('sign in') || title.startsWith('something went wrong') || title.startsWith('page not found')
}

export const adminNav: { label: string; screens: string[] }[] = [
  { label: 'Overview', screens: ['E20-US4-UI1'] },
  { label: 'Vendors', screens: ['E20-US1-UI6', 'E20-US1-UI5'] },
  { label: 'Riders and fleets', screens: ['E20-US1-UI7', 'E14-US4-UI1', 'E20-US1-UI9', 'E14-US4-UI2'] },
  { label: 'Orders', screens: ['E20-US4-UI2'] },
  { label: 'Finance', screens: ['E20-US2-UI1'] },
  { label: 'Operations', screens: ['E6-US3-UI1', 'E19-US4-UI1'] },
  { label: 'Complaints and ratings', screens: ['E20-US3-UI4', 'E20-US3-UI5', 'E18-US2-UI3'] },
  { label: 'Audit log', screens: ['E21-US3-UI1'] },
  { label: 'Users', screens: ['E20-US3-UI1', 'E20-US3-UI2'] },
]

type Session = { token: string; role: string; name: string; identifier: string }

function readSession(appRole: string): Session | null {
  try {
    const raw = sessionStorage.getItem(`khaanago:${appRole}:session`)
    return raw ? JSON.parse(raw) as Session : null
  } catch {
    return null
  }
}

function portalFor(userRole: string) {
  if (userRole === 'admin') return 'admin'
  if (userRole === 'vendor_owner' || userRole === 'vendor_staff') return 'vendor'
  return ''
}

function stored(key: string, fallback: string) {
  try { return sessionStorage.getItem(key) || fallback } catch { return fallback }
}

export function ScreenApp({ role, homeId }: { role: 'vendor' | 'admin'; homeId: string }) {
  const list = useMemo(() => screensFor(role), [role])
  const [session, setSession] = useState<Session | null>(() => {
    const saved = readSession(role)
    setToken(saved?.token ?? null)
    return saved
  })
  const [id, setId] = useState(() => {
    try {
      const requested = new URLSearchParams(window.location.search).get('screen')
      if (requested && list.some((screen) => screen.id === requested)) return requested
    } catch { /* keep the saved screen */ }
    const saved = readSession(role)
    if (role === 'vendor' && saved?.role === 'vendor_staff') return 'E7-US3-UI1'
    return stored(`khaanago:${role}:screen`, homeId)
  })
  const [collapsed, setCollapsed] = useState(() => stored(`khaanago:${role}:collapsed`, '0') === '1')
  const [drawerOpen, setDrawerOpen] = useState(false)
  const [devTools, setDevTools] = useState(() => {
    try { return new URLSearchParams(window.location.search).get('dev') === '1' } catch { return false }
  })
  const [catalogOpen, setCatalogOpen] = useState(false)
  const [catalogQuery, setCatalogQuery] = useState('')
  const actor = session?.role ?? (role === 'admin' ? 'admin' : 'vendor_owner')
  const nav = role === 'vendor' ? modulesFor(actor).filter((item) => {
    const target = screens.find((screen) => screen.id === item.id)
    return !target || !hiddenFromNav(target)
  }) : []
  const spec = list.find((item) => item.id === id) ?? list.find((item) => item.id === homeId) ?? list[0]

  useEffect(() => {
    try {
      sessionStorage.setItem(`khaanago:${role}:screen`, spec.id)
      sessionStorage.setItem(`khaanago:${role}:collapsed`, collapsed ? '1' : '0')
    } catch { /* demo storage can be unavailable */ }
  }, [role, spec.id, collapsed])

  useEffect(() => {
    if (!drawerOpen) return
    function onKey(event: KeyboardEvent) {
      if (event.key === 'Escape') setDrawerOpen(false)
    }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [drawerOpen])

  function choose(next: string) {
    setId(next)
    setDrawerOpen(false)
  }

  function enter(next: Session | null) {
    setToken(next?.token ?? null)
    setSession(next)
    try {
      if (next) sessionStorage.setItem(`khaanago:${role}:session`, JSON.stringify(next))
      else sessionStorage.removeItem(`khaanago:${role}:session`)
    } catch { /* demo storage can be unavailable */ }
    if (next?.role === 'vendor_staff' || next?.role === 'vendor_owner') setId('E7-US3-UI1')
    if (next?.role === 'admin') setId(homeId)
  }

  if (!session) return <SignIn appRole={role} onSuccess={enter} />
  if (portalFor(session.role) !== role) {
    const vendor = portalFor(session.role) === 'vendor'
    return (
      <SignInFrame title={vendor ? 'Vendor portal' : 'Admin portal'}>
        <p>{vendor ? 'This account is for the vendor portal.' : 'This account is for the platform admin portal.'}</p>
        <a className="primary link" href={vendor ? 'http://localhost:5173' : 'http://localhost:5174'}>{vendor ? 'Open vendor portal' : 'Open admin portal'}</a>
        <Button variant="ghost" onClick={() => enter(null)}>Use a different account</Button>
      </SignInFrame>
    )
  }

  const navLabel = nav.find((item) => item.id === spec.id)?.label ?? spec.title
  const catalogGroups = useMemo(() => {
    const query = catalogQuery.trim().toLowerCase()
    const visible = list.filter((screen) => !query || `${screen.title} ${screen.module}`.toLowerCase().includes(query))
    const groups = new Map<string, ScreenSpec[]>()
    for (const screen of visible) {
      const key = screen.module || 'Shared'
      groups.set(key, [...(groups.get(key) ?? []), screen])
    }
    return [...groups.entries()]
  }, [catalogQuery, list])
  const liveOrders = spec.id === 'E7-US3-UI1'
  const shellClass = ['shell', collapsed ? 'collapsed' : '', drawerOpen ? 'drawer-open' : '', liveOrders ? 'live-orders' : ''].filter(Boolean).join(' ')
  return (
    <div className={shellClass}>
      {drawerOpen && <button className="backdrop" aria-label="Close navigation" onClick={() => setDrawerOpen(false)} />}
      <aside>
        <div className="brand">
          <Wordmark variant="on-dark" />
          <img className="brand-mark" src="/brand/khaanago-mark-dark.png" alt="KhaanaGo" />
          <button className="icon-btn collapse-toggle" aria-expanded={!collapsed} aria-label={collapsed ? 'Expand navigation' : 'Collapse navigation'} onClick={() => setCollapsed((value) => !value)}>{collapsed ? '>' : '<'}</button>
        </div>
        <p className="role">{session.name}</p>
        {role === 'vendor' && nav.map((item) => (
          <button key={item.id} className="nav" aria-current={item.id === spec.id ? 'page' : undefined} onClick={() => choose(item.id)}>
            <NavIcon id={item.id} />
            <span className="nav-label">{item.label}</span>
          </button>
        ))}
        {role === 'admin' && adminNav.map((group) => {
          const items = group.screens.flatMap((screenId) => {
            const item = list.find((screen) => screen.id === screenId && screen.kind === 'Screen' && !hiddenFromNav(screen))
            return item ? [item] : []
          })
          if (items.length === 0) return null
          const subItems = items.slice(1)
          const hasSubtabs = subItems.length > 0
          const open = items.some((item) => item.id === spec.id)
          const subActive = subItems.some((item) => item.id === spec.id)
          return (
            <div key={group.label} className={['nav-section', hasSubtabs ? 'has-subtabs' : '', open && hasSubtabs ? 'open' : ''].filter(Boolean).join(' ')}>
              <button
                className={['nav', 'nav-parent', subActive ? 'sub-active' : ''].filter(Boolean).join(' ')}
                title={group.label}
                aria-current={items[0].id === spec.id ? 'page' : undefined}
                aria-expanded={hasSubtabs ? open : undefined}
                onClick={() => choose(items[0].id)}
              >
                <NavIcon id={group.label} />
                <span className="nav-label">{group.label}</span>
                {hasSubtabs && (
                  <svg className="nav-chevron" viewBox="0 0 16 16" aria-hidden="true">
                    <path d="M6 4l4 4-4 4" />
                  </svg>
                )}
              </button>
              {open && hasSubtabs && (
                <div className="nav-sublist" role="group" aria-label={`${group.label} sub-pages`}>
                  {subItems.map((item) => (
                    <button
                      key={item.id}
                      className="nav-sub"
                      aria-current={item.id === spec.id ? 'page' : undefined}
                      onClick={() => choose(item.id)}
                    >
                      <span className="nav-sub-dot" aria-hidden="true" />
                      <span className="nav-label">{item.title}</span>
                    </button>
                  ))}
                </div>
              )}
            </div>
          )
        })}
        <button className="nav sign-out" onClick={() => enter(null)}>
          <NavIcon id="sign-out" />
          <span className="nav-label">Sign out</span>
        </button>
      </aside>
      <div className="workspace">
        <header className="topbar">
          <button className="icon-btn menu-btn" aria-expanded={drawerOpen} aria-label="Open navigation" onClick={() => setDrawerOpen(true)}>☰</button>
          <span className="mobile-wordmark"><Wordmark variant="on-light" /></span>
          {!liveOrders && (
            <div className="titles">
              <p className="crumb">{role === 'vendor' ? 'Kitchen' : 'Administration'}</p>
              <p className="page-title" onPointerDown={holdDev(() => setDevTools((value) => !value))}>{navLabel}</p>
            </div>
          )}
        </header>
        <main>
          <ScreenBody spec={spec} role={actor} onOpen={choose} devTools={devTools} onDevToggle={() => setDevTools((value) => !value)} />
        </main>
      </div>
      {devTools && <button className="ghost catalog-toggle" type="button" onClick={() => setCatalogOpen(true)}>Screen list</button>}
      {catalogOpen && (
        <div className="screen-catalog" role="dialog" aria-label="Screen list">
          <div className="catalog-head">
            <strong>Screen list</strong>
            <button className="ghost" type="button" onClick={() => setCatalogOpen(false)}>Close</button>
          </div>
          <label>Find a screen
            <input value={catalogQuery} onChange={(event) => setCatalogQuery(event.target.value)} />
          </label>
          {catalogGroups.map(([module, items]) => (
            <section key={module}>
              <h2>{module}</h2>
              {items.map((item) => (
                <button key={item.id} className="catalog-item" type="button" aria-current={item.id === spec.id ? 'page' : undefined} onClick={() => { choose(item.id); setCatalogOpen(false) }}>
                  {item.title}
                </button>
              ))}
            </section>
          ))}
          {catalogGroups.length === 0 && <p>No screens match.</p>}
        </div>
      )}
    </div>
  )
}

function holdDev(toggle: () => void) {
  return () => {
    const timer = window.setTimeout(toggle, 700)
    const clear = () => window.clearTimeout(timer)
    window.addEventListener('pointerup', clear, { once: true })
    window.addEventListener('pointercancel', clear, { once: true })
  }
}

function NavIcon({ id }: { id: string }) {
  const paths: Record<string, ReactNode> = {
    'E1-US3-UI5': <><path d="M4 4h7v7H4zM13 4h7v4h-7zM13 10h7v10h-7zM4 13h7v7H4z" /></>,
    'E7-US3-UI1': <><rect x="3" y="4" width="5" height="16" rx="1" /><rect x="10" y="4" width="5" height="10" rx="1" /><rect x="17" y="4" width="5" height="13" rx="1" /></>,
    'E2-US2-UI1': <><path d="M5 7h14M5 12h14M5 17h10" /></>,
    'E9-US4-UI1': <><path d="M4 8l8-4 8 4-8 4-8-4Z" /><path d="M4 8v8l8 4 8-4V8" /><path d="M12 12v8" /></>,
    'E5-US1-UI3': <><circle cx="12" cy="12" r="8" /><path d="M12 8v4l3 2" /></>,
    'E11-US1-UI1': <><path d="M4 12V5h7l9 9-7 7-9-9Z" /><circle cx="8.5" cy="8.5" r="1" fill="currentColor" stroke="none" /></>,
    'E12-US1-UI1': <><rect x="4" y="6" width="16" height="12" rx="2" /><path d="M4 10h16" /></>,
    'E1-US4-UI1': <><circle cx="9" cy="9" r="3" /><circle cx="16" cy="10" r="2" /><path d="M4 18c.6-2.4 2.6-3.5 5-3.5s4.4 1.1 5 3.5" /><path d="M14 14.6c1.4-.2 2.8.2 3.6 1.4" /></>,
    'E2-US1-UI1': <><circle cx="12" cy="12" r="3" /><path d="M12 3.5v2.2M12 18.3v2.2M3.5 12h2.2M18.3 12h2.2M6 6l1.6 1.6M16.4 16.4 18 18M18 6l-1.6 1.6M7.6 16.4 6 18" /></>,
    'Overview': <><path d="M4 4h7v7H4zM13 4h7v4h-7zM13 10h7v10h-7zM4 13h7v7H4z" /></>,
    'Vendors': <><path d="M4 10l1.5-5h13L20 10" /><path d="M4 10a2 2 0 0 0 4 0 2 2 0 0 0 4 0 2 2 0 0 0 4 0 2 2 0 0 0 4 0" /><path d="M6 12v8h12v-8" /><path d="M10 20v-5h4v5" /></>,
    'Riders and fleets': <><circle cx="7" cy="17" r="2.5" /><circle cx="17" cy="17" r="2.5" /><path d="M9.5 17h5M5 17H4v-3l3-3h4l2 3h4l2 3h-1.5" /><path d="M11 11l1.5-3H15" /></>,
    'Orders': <><path d="M6 4h12v16l-2.5-1.5L13 20l-2-1.5L9 20l-3-1.5V4Z" /><path d="M9 9h6M9 13h4" /></>,
    'Finance': <><path d="M4 8a2 2 0 0 1 2-2h12a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V8Z" /><path d="M4 10h16" /></>,
    'Operations': <><path d="M4 7h6M14 7h6M4 12h10M18 12h2M4 17h4M12 17h8" /><circle cx="12" cy="7" r="2" /><circle cx="16" cy="12" r="2" /><circle cx="10" cy="17" r="2" /></>,
    'Complaints and ratings': <><path d="M5 6h14a2 2 0 0 1 2 2v7a2 2 0 0 1-2 2H10l-4 3v-3H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2Z" /><path d="M12 9v3" /><circle cx="12" cy="14.5" r="0.6" fill="currentColor" stroke="none" /></>,
    'Audit log': <><path d="M12 3l7 3v5c0 4.5-3 8.2-7 10-4-1.8-7-5.5-7-10V6l7-3Z" /><path d="M9 12l2 2 4-4" /></>,
    'Users': <><circle cx="9" cy="9" r="3" /><circle cx="16" cy="10" r="2" /><path d="M4 18c.6-2.4 2.6-3.5 5-3.5s4.4 1.1 5 3.5" /><path d="M14 14.6c1.4-.2 2.8.2 3.6 1.4" /></>,
    'sign-out': <><path d="M10 5H6v14h4" /><path d="M10 12h8M15 8l4 4-4 4" /></>,
  }
  const icon = paths[id]
  if (!icon) return null
  return (
    <svg className="nav-icon" viewBox="0 0 24 24" aria-hidden="true">
      {icon}
    </svg>
  )
}

function SignIn({ appRole, onSuccess }: { appRole: 'vendor' | 'admin'; onSuccess: (session: Session) => void }) {
  const [identifier, setIdentifier] = useState('')
  const [password, setPassword] = useState('')
  const [error, setError] = useState('')
  const [busy, setBusy] = useState(false)

  async function submit(event: FormEvent) {
    event.preventDefault()
    setBusy(true)
    setError('')
    try {
      const result = await api('/v1/auth/login', { method: 'POST', body: { identifier, password } })
      onSuccess({ token: result.token, role: result.user.role, name: result.user.name, identifier: result.user.identifier })
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Those details do not match an account.')
    } finally {
      setBusy(false)
    }
  }

  return (
    <SignInFrame title={appRole === 'admin' ? 'Admin portal' : 'Vendor portal'}>
      <form onSubmit={submit}>
        <label>Email or mobile
          <input value={identifier} autoComplete="username" onChange={(event) => setIdentifier(event.target.value)} />
        </label>
        <label>Password
          <input value={password} type="password" autoComplete="current-password" onChange={(event) => setPassword(event.target.value)} />
        </label>
        {error && <p role="alert">{error}</p>}
        <Button type="submit" disabled={busy}>Sign in</Button>
      </form>
    </SignInFrame>
  )
}

function Wordmark({ variant }: { variant: 'on-dark' | 'on-light' }) {
  const mark = variant === 'on-dark' ? '/brand/khaanago-mark-dark.png' : '/brand/khaanago-mark-light.png'
  return (
    <strong className={`wordmark ${variant}`} aria-label="KhaanaGo">
      <img className="wordmark-mark" src={mark} alt="" />
      <span>khaana<em>Go</em></span>
    </strong>
  )
}

function SignInFrame({ title, children }: { title: string; children: ReactNode }) {
  return (
    <div className="signin">
      <Card>
        <Wordmark variant="on-light" />
        <h1>{title}</h1>
        {children}
      </Card>
    </div>
  )
}

type DemoState = {
  orders?: Array<Record<string, any>>
  finance?: { revenue?: number; commission?: number; expenses?: number } | null
  stock?: Array<Record<string, any>>
  menu?: Array<Record<string, any>>
  slots?: Array<Record<string, any>>
  invoices?: Array<Record<string, any>>
  complaints?: Array<Record<string, any>>
  vendors?: Array<Record<string, any>>
  capacity?: { intakePercent?: number; band?: string; ordersPerHour?: number }
  riders?: Array<Record<string, any>>
  recipes?: Record<string, Array<Record<string, any>>> | null
  offers?: Array<Record<string, any>>
  team?: Array<Record<string, any>>
  movements?: Array<Record<string, any>>
  expenseLines?: Array<Record<string, any>> | null
  payments?: Array<Record<string, any>> | null
}

const BOOK_SCREENS = new Set([
  'E8-US1-UI1', 'E8-US1-UI2', 'E8-US2-UI1', 'E8-US4-UI1',
  'E9-US1-UI2', 'E9-US1-UI3', 'E9-US1-UI4', 'E9-US1-UI5', 'E9-US3-UI1', 'E9-US3-UI2',
  'E10-US1-UI3', 'E10-US2-UI1', 'E10-US3-UI2', 'E10-US4-UI1', 'E10-US4-UI2',
  'E11-US1-UI2', 'E11-US2-UI1', 'E11-US3-UI1',
  'E12-US1-UI1', 'E12-US1-UI4', 'E12-US2-UI1', 'E12-US3-UI1',
])

function money(value: number) {
  return `Rs ${Math.round(value).toLocaleString('en-PK')}`
}

function paceOf(percent: number) {
  if (percent >= 85) return { label: 'Full', tone: 'full' }
  if (percent >= 60) return { label: 'Busy', tone: 'limited' }
  return { label: 'Quiet', tone: 'available' }
}

function paceLabel(band: unknown, percent?: unknown) {
  const named = String(band ?? '').toLowerCase()
  if (named === 'full') return 'Full'
  if (named === 'limited' || named === 'busy') return 'Busy'
  if (named === 'available' || named === 'quiet') return 'Quiet'
  if (percent != null && percent !== '') return paceOf(Number(percent)).label
  return ''
}

function StateSwitcher({ preview, onChange }: { preview: string; onChange: (state: string) => void }) {
  return (
    <div className="states">
      {['ready', 'loading', 'empty', 'error'].map((state) => (
        <Chip key={state} selected={preview === state} onClick={() => onChange(state)}>{state}</Chip>
      ))}
    </div>
  )
}

function plainLabel(text: string) {
  return text
    .replace(/\s*\([^)]*\b(?:AC\d+|E\d+-US\d+(?:-UI\d+)?)[^)]*\)/g, '')
    .replace(/\bE\d+-US\d+(?:-UI\d+)?\b/g, '')
    .replace(/\bAC\d+\b/g, '')
    .replace(/\s+/g, ' ')
    .replace(/\s+([,.;:])/g, '$1')
    .trim()
}

export function ScreenBody({ spec, role, onOpen, devTools = false, onDevToggle }: { spec: ScreenSpec; role: string; onOpen: (id: string) => void; devTools?: boolean; onDevToggle?: () => void }) {
  const [data, setData] = useState<DemoState | null>(null)
  const [preview, setPreview] = useState('ready')
  const [notice, setNotice] = useState('')
  const [fields, setFields] = useState<Record<string, string>>({})
  const staffBlocked = role === 'vendor_staff' && staffDenied(spec)

  useEffect(() => {
    let stop = false
    async function pull() {
      try {
        const next = await api('/v1/state', { role })
        if (!stop) setData(next)
      } catch (err) {
        if (!stop) setNotice(err instanceof Error ? err.message : 'We could not load this page.')
      }
    }
    void pull()
    if (spec.id !== 'E7-US3-UI1') return () => { stop = true }
    const timer = window.setInterval(() => void pull(), 3000)
    return () => { stop = true; window.clearInterval(timer) }
  }, [role, spec.id])

  async function save(body = fields) {
    try {
      await api(`/v1/screens/${spec.id}/submit`, { method: 'POST', role, body: { fields: body } })
      if (BOOK_SCREENS.has(spec.id)) setData(await api('/v1/state', { role }))
      setNotice('Saved.')
    } catch (err) {
      setNotice(err instanceof Error ? err.message : 'Save failed')
    }
  }

  async function advance(orderId: string, action: string) {
    try {
      await api(`/v1/orders/${orderId}/${action}`, { method: 'POST', role, body: { screen: spec.id } })
      setData(await api('/v1/state', { role }))
      setNotice(`${orderId} updated.`)
    } catch (err) {
      setNotice(err instanceof Error ? err.message : 'Update failed')
    }
  }

  if (preview === 'loading' || preview === 'error' || preview === 'empty') {
    return (
      <section className="page">
        {devTools && <StateSwitcher preview={preview} onChange={setPreview} />}
        {preview === 'loading' && <><Skeleton /><p>Loading</p></>}
        {preview === 'error' && <ErrorState message="We could not load this page. Please try again." action="Try again" onRetry={() => setPreview('ready')} />}
        {preview === 'empty' && <EmptyState>Nothing to show yet.</EmptyState>}
      </section>
    )
  }
  if (staffBlocked) {
    return (
      <section>
        <h1>{spec.title}</h1>
        <p>You do not have access to this page.</p>
        <Button onClick={() => onOpen('E7-US3-UI1')}>Back to kitchen board</Button>
      </section>
    )
  }

  const orders = data?.orders ?? []
  if (spec.id === 'E7-US3-UI1') {
    return (
      <section className="page">
        <h1 onPointerDown={onDevToggle ? holdDev(onDevToggle) : undefined}>{spec.title}</h1>
        {devTools && <StateSwitcher preview={preview} onChange={setPreview} />}
        {notice && <p role="status">{notice}</p>}
        <KitchenBoard orders={orders} onAdvance={advance} />
      </section>
    )
  }
  return (
    <section className="page">
      <h1>{spec.title}</h1>
      {devTools && <StateSwitcher preview={preview} onChange={setPreview} />}
      {notice && <p role="status">{notice}</p>}
      {spec.id === 'E1-US3-UI5' && <OwnerDashboard data={data} onOpen={onOpen} />}
      {spec.id === 'E1-US3-UI6' && <StaffHome onOpen={onOpen} />}
      {spec.id === 'E20-US4-UI1' && <AdminDashboard data={data} onOpen={onOpen} />}
      {spec.id !== 'E1-US3-UI5' && spec.id !== 'E1-US3-UI6' && spec.id !== 'E20-US4-UI1' && spec.family === 'board' && (
        <div className="kanban">
          {[['new', 'New'], ['preparing', 'Preparing'], ['ready', 'Ready'], ['picked_up', 'Handed over'], ['delivered', 'Delivered']].map(([status, label]) => {
            const column = orders.filter((order) => order.status === status)
            return (
              <article key={status}>
                <h2>{label} · {column.length}</h2>
                {column.map((order) => (
                  <div className="ticket" key={order.id}>
                    <strong>{order.id}</strong>
                    <p className="muted">{order.customer || 'Customer'} · {order.slotLabel || 'No slot'}</p>
                    {status === 'new' && <Button variant="ghost" onClick={() => advance(order.id, 'accept')}>Accept</Button>}
                    {status === 'preparing' && <Button variant="ghost" onClick={() => advance(order.id, 'ready')}>Ready</Button>}
                  </div>
                ))}
                {column.length === 0 && <EmptyState>No orders in this column.</EmptyState>}
              </article>
            )
          })}
        </div>
      )}
      {spec.family === 'finance' && <FinancePanel data={data} />}
      {spec.id === 'E9-US4-UI1' && <InventoryPanel data={data} />}
      {spec.id === 'E11-US1-UI1' && <OffersPanel data={data} />}
      {spec.id === 'E1-US4-UI1' && <TeamPanel data={data} />}
      {spec.id === 'E2-US1-UI1' && <SettingsPanel data={data} />}
      {spec.family === 'dashboard' && spec.id !== 'E20-US4-UI1' && spec.id !== 'E12-US1-UI1' && <p>Orders {orders.length}. Kitchen {paceOf(Number(data?.capacity?.intakePercent ?? 0)).label}.</p>}
      {spec.family === 'list' && !BOOK_SCREENS.has(spec.id) && <RecordTable spec={spec} data={data} />}
      {BOOK_SCREENS.has(spec.id) && <BooksPanel spec={spec} data={data} onSave={save} />}
      {!BOOK_SCREENS.has(spec.id) && spec.clauses.map((clause) => {
        const label = plainLabel(clause)
        if (!label) return null
        return (
          <label key={clause}>{label}
            <input aria-label={label} value={fields[clause] ?? ''} onChange={(event) => setFields({ ...fields, [clause]: event.target.value })} />
          </label>
        )
      })}
      {!BOOK_SCREENS.has(spec.id) && <Button onClick={() => save()}>Save {spec.title}</Button>}
      <Button variant="ghost" onClick={() => onOpen(role === 'admin' ? 'E20-US4-UI1' : role === 'vendor_staff' ? 'E1-US3-UI6' : 'E1-US3-UI5')}>Back to workspace</Button>
    </section>
  )
}

function OwnerDashboard({ data, onOpen }: { data: DemoState | null; onOpen: (id: string) => void }) {
  const orders = data?.orders ?? []
  const active = orders.filter((order) => !['delivered', 'cancelled'].includes(order.status))
  const pendingCustom = active.filter((order) => (order.lines ?? []).some((line: any) => line.fragile || line.note || line.customizable))
  const low = (data?.stock ?? []).filter((item) => Number(item.quantity) <= Number(item.reorderAt))
  const percent = Number(data?.capacity?.intakePercent ?? 0)
  const pace = paceOf(percent)
  const filled = Math.round((percent / 100) * 12)
  const counts = [['new', 'New'], ['preparing', 'Preparing'], ['ready', 'Ready'], ['picked_up', 'Handed over'], ['delivered', 'Delivered']].map(([status, label]) => ({ status, label, count: orders.filter((order) => order.status === status).length }))
  const max = Math.max(1, ...counts.map((item) => item.count))
  const fullSlots = (data?.slots ?? []).filter((slot) => slot.band === 'Full' || slot.bookable === false)
  const closed = (data?.vendors ?? []).filter((vendor) => vendor.open === false)
  return (
    <>
      <div className="kpis">
        <button className="kpi" onClick={() => onOpen('E7-US3-UI1')}><span>Orders today</span><strong>{orders.length}</strong></button>
        <button className="kpi" onClick={() => onOpen('E7-US3-UI1')}><span>New / pending</span><strong>{orders.filter((order) => order.status === 'new').length}</strong></button>
        <button className="kpi" onClick={() => onOpen('E7-US3-UI1')}><span>In preparation</span><strong>{orders.filter((order) => order.status === 'preparing').length}</strong></button>
        <button className="kpi" onClick={() => onOpen('E7-US3-UI1')}><span>Ready for pickup</span><strong>{orders.filter((order) => order.status === 'ready').length}</strong></button>
        <button className="kpi" onClick={() => onOpen('E12-US1-UI1')}><span>Revenue</span><strong>{money(Number(data?.finance?.revenue ?? 0))}</strong></button>
        <button className="kpi" onClick={() => onOpen('E5-US1-UI3')}><span>Kitchen</span><strong>{pace.label}</strong></button>
        <button className="kpi" onClick={() => onOpen('E9-US1-UI1')}><span>Low stock</span><strong>{low.length}</strong></button>
        <button className="kpi" onClick={() => onOpen('E7-US3-UI1')}><span>Pending custom orders</span><strong>{pendingCustom.length}</strong></button>
      </div>
      <div className="grid-2">
        <section className="panel">
          <h2>Kitchen pace</h2>
          <p><span className={`badge ${pace.tone}`}>{pace.label}</span> {filled} of 12 orders this hour</p>
          <div className="meter" aria-label={`${pace.label}, ${filled} of 12`}>
            {Array.from({ length: 12 }, (_, index) => <i key={index} className={index < filled ? `on ${pace.tone}` : ''} />)}
          </div>
          <h2>Orders by status</h2>
          <div className="bars">
            {counts.map((item) => (
              <div key={item.status}><span>{item.label}</span><b style={{ width: `${(item.count / max) * 100}%` }} /><span>{item.count}</span></div>
            ))}
          </div>
        </section>
        <section className="panel">
          <h2>Needs attention</h2>
          {low.map((item) => <p key={item.id}>{item.name}: {item.quantity} {item.unit} at or below reorder {item.reorderAt}</p>)}
          {closed.map((vendor) => <p key={vendor.id}><span className="badge closed">Closed</span> {vendor.name}{vendor.opensAt ? ` · opens ${vendor.opensAt}` : ''}</p>)}
          {fullSlots.map((slot) => <p key={slot.id}><span className="badge full">Full</span> {slot.label} is not bookable</p>)}
          {(data?.complaints ?? []).filter((item) => item.status === 'Open').map((item) => <p key={item.id}><span className="badge info">Open</span> {item.id} {item.subject}</p>)}
          {low.length + closed.length + fullSlots.length + (data?.complaints ?? []).filter((item) => item.status === 'Open').length === 0 && <EmptyState>Nothing needs attention.</EmptyState>}
        </section>
      </div>
      <section className="panel">
        <h2>Recent orders</h2>
        {orders.length === 0 ? <EmptyState>No orders yet.</EmptyState> : (
          <table>
            <thead><tr><th>Order</th><th>Status</th><th>Slot</th><th className="num">Total</th></tr></thead>
            <tbody>
              {orders.slice(0, 8).map((order) => (
                <tr key={order.id}><td>{order.id}</td><td>{order.status}</td><td>{order.slotLabel || '—'}</td><td className="num">{money(Number(order.total || 0))}</td></tr>
              ))}
            </tbody>
          </table>
        )}
      </section>
    </>
  )
}

function StaffHome({ onOpen }: { onOpen: (id: string) => void }) {
  return (
    <section className="panel">
      <h2>Kitchen operations</h2>
      <p>This home shows the board and assigned kitchen work. Finance, recipes, and the owner dashboard stay hidden.</p>
      <div className="row-actions">
        <Button onClick={() => onOpen('E7-US3-UI1')}>Open kitchen board</Button>
      </div>
    </section>
  )
}

function AdminDashboard({ data, onOpen }: { data: DemoState | null; onOpen: (id: string) => void }) {
  const orders = data?.orders ?? []
  const active = orders.filter((order) => !['delivered', 'cancelled'].includes(order.status))
  const delayed = orders.filter((order) => order.delayed === true)
  const riders = data?.riders ?? []
  const online = riders.filter((rider) => rider.approved !== false)
  const percent = Number(data?.capacity?.intakePercent ?? 0)
  return (
    <>
      <div className="kpis">
        <button className="kpi" onClick={() => onOpen('E20-US4-UI2')}><span>Active orders</span><strong>{active.length}</strong></button>
        <button className="kpi" onClick={() => onOpen('E16-US1-UI3')}><span>Delayed orders</span><strong>{delayed.length}</strong></button>
        <button className="kpi"><span>Riders online</span><strong>{online.length}</strong></button>
        <button className="kpi" onClick={() => onOpen('E6-US3-UI1')}><span>Kitchen</span><strong>{paceOf(percent).label}</strong></button>
      </div>
      <section className="panel">
        <h2>Live queue</h2>
        {delayed.length === 0 && <p className="muted">No delayed orders.</p>}
        {orders.length === 0 ? <EmptyState>No orders yet.</EmptyState> : (
          <table>
            <thead><tr><th>Order</th><th>Status</th><th>Vendor</th></tr></thead>
            <tbody>{orders.slice(0, 8).map((order) => <tr key={order.id}><td>{order.id}</td><td>{order.status}</td><td>{order.vendorId}</td></tr>)}</tbody>
          </table>
        )}
      </section>
    </>
  )
}

function FinancePanel({ data }: { data: DemoState | null }) {
  const finance = data?.finance
  const invoices = data?.invoices ?? []
  return (
    <section className="panel">
      <div className="kpis">
        <div className="kpi"><span>Revenue</span><strong>{money(Number(finance?.revenue ?? 0))}</strong></div>
        <div className="kpi"><span>Commission</span><strong>{money(Number(finance?.commission ?? 0))}</strong></div>
        <div className="kpi"><span>Expenses</span><strong>{money(Number(finance?.expenses ?? 0))}</strong></div>
        <div className="kpi"><span>Invoices</span><strong>{invoices.length}</strong></div>
      </div>
      {invoices.length === 0 ? <EmptyState>No invoices yet. A delivered order creates one.</EmptyState> : (
        <table>
          <thead><tr><th>Invoice</th><th>Status</th><th className="num">Total</th></tr></thead>
          <tbody>{invoices.map((invoice) => <tr key={invoice.id}><td>{invoice.id}</td><td>{invoice.status}</td><td className="num">{money(Number(invoice.total || 0))}</td></tr>)}</tbody>
        </table>
      )}
    </section>
  )
}

function InventoryPanel({ data }: { data: DemoState | null }) {
  const stock = data?.stock ?? []
  const cake = data?.recipes?.cake ?? []
  return (
    <>
      <section className="panel">
        <h2>Stock</h2>
        {stock.length === 0 ? <EmptyState>No ingredients yet.</EmptyState> : (
          <table>
            <thead><tr><th>Ingredient</th><th>On hand</th><th>Reorder at</th></tr></thead>
            <tbody>{stock.map((item) => <tr key={item.id}><td>{item.name}</td><td>{item.quantity} {item.unit}</td><td>{item.reorderAt} {item.unit}</td></tr>)}</tbody>
          </table>
        )}
      </section>
      <section className="panel">
        <h2>Bill of materials</h2>
        {cake.length === 0 ? <EmptyState>No recipe is available for this account.</EmptyState> : (
          <table>
            <thead><tr><th>Cake ingredient</th><th className="num">Per cake</th></tr></thead>
            <tbody>{cake.map((part) => <tr key={part.ingredientId}><td>{stock.find((item) => item.id === part.ingredientId)?.name || part.ingredientId}</td><td className="num">{part.quantity} {part.unit}</td></tr>)}</tbody>
          </table>
        )}
      </section>
      <section className="panel">
        <h2>Material plan</h2>
        {cake.map((part) => {
          const item = stock.find((row) => row.id === part.ingredientId)
          const onHand = Number(item?.quantity ?? 0)
          const batches = part.quantity ? Math.floor(onHand / Number(part.quantity)) : 0
          return <p key={part.ingredientId}>{item?.name || part.ingredientId}: {onHand} {part.unit} on hand, enough for {batches} cakes.</p>
        })}
      </section>
    </>
  )
}

function OffersPanel({ data }: { data: DemoState | null }) {
  const offers = data?.offers ?? []
  return (
    <section className="panel">
      <h2>Offers</h2>
      {offers.length === 0 ? <EmptyState>No offers yet.</EmptyState> : (
        <table>
          <thead><tr><th>Offer</th><th>Status</th><th>Detail</th></tr></thead>
          <tbody>{offers.map((offer) => <tr key={offer.id}><td>{offer.name}</td><td>{offer.status}</td><td>{offer.detail}</td></tr>)}</tbody>
        </table>
      )}
    </section>
  )
}

function TeamPanel({ data }: { data: DemoState | null }) {
  const team = data?.team ?? []
  return (
    <section className="panel">
      <h2>Staff</h2>
      {team.length === 0 ? <EmptyState>No staff yet.</EmptyState> : (
        <table>
          <thead><tr><th>Name</th><th>Role</th></tr></thead>
          <tbody>{team.map((person) => <tr key={person.name}><td>{person.name}</td><td>{person.role}</td></tr>)}</tbody>
        </table>
      )}
    </section>
  )
}

function SettingsPanel({ data }: { data: DemoState | null }) {
  const vendor = (data?.vendors ?? []).find((item) => item.id === 'bakecharm') ?? data?.vendors?.[0]
  if (!vendor) return null
  return (
    <section className="panel">
      <h2>{vendor.name}</h2>
      <p>{vendor.cuisine} · {vendor.area}</p>
      <p>{vendor.open ? 'Open for orders' : `Closed${vendor.opensAt ? ` · opens ${vendor.opensAt}` : ''}`}</p>
    </section>
  )
}

function BooksPanel({ spec, data, onSave }: { spec: ScreenSpec; data: DemoState | null; onSave: (fields: Record<string, string>) => void }) {
  const [form, setForm] = useState<Record<string, string>>({})
  const stock = data?.stock ?? []
  const cake = data?.recipes?.cake ?? []
  const menuCake = (data?.menu ?? []).find((item) => item.id === 'cake')
  const invoice = (data?.invoices ?? [])[0]
  const order = (data?.orders ?? []).find((row) => row.id === invoice?.orderId)
  const set = (key: string, value: string) => setForm((current) => ({ ...current, [key]: value }))
  useEffect(() => {
    if (spec.id !== 'E8-US1-UI2' || form.flour || form.cream || form.eggs) return
    const next: Record<string, string> = {}
    for (const part of cake) next[String(part.ingredientId)] = String(part.quantity)
    if (next.flour && next.cream && next.eggs) setForm(next)
  }, [cake, form.cream, form.eggs, form.flour, spec.id])

  const recipeRows = cake.map((part) => {
    const item = stock.find((row) => row.id === part.ingredientId)
    const onHand = Number(item?.quantity ?? 0)
    const batches = Number(part.quantity) ? Math.floor(onHand / Number(part.quantity)) : 0
    return { name: item?.name || part.ingredientId, quantity: part.quantity, unit: part.unit, batches }
  })
  const used: Record<string, number> = {}
  for (const row of data?.orders ?? []) {
    if (row.status !== 'delivered') continue
    for (const line of row.lines ?? []) {
      if (line.id !== 'cake') continue
      for (const part of cake) used[part.ingredientId] = (used[part.ingredientId] || 0) + Number(part.quantity) * Number(line.qty || 1)
    }
  }
  const finance = data?.finance
  const left = Number(finance?.revenue ?? 0) - Number(finance?.commission ?? 0) - Number(finance?.expenses ?? 0)

  return (
    <>
      {spec.id === 'E8-US1-UI1' && (
        <section className="panel">
          {recipeRows.length === 0 ? <EmptyState>No recipe is available for this account.</EmptyState> : (
            <table>
              <thead><tr><th>Cake ingredient</th><th className="num">Per cake</th></tr></thead>
              <tbody>{recipeRows.map((part) => <tr key={part.name}><td>{part.name}</td><td className="num">{part.quantity} {part.unit}</td></tr>)}</tbody>
            </table>
          )}
        </section>
      )}
      {spec.id === 'E8-US1-UI2' && (
        <>
          {['flour', 'cream', 'eggs'].map((id) => (
            <label key={id}>{stock.find((item) => item.id === id)?.name || id}
              <input aria-label={id} value={form[id] ?? ''} onChange={(event) => set(id, event.target.value)} />
            </label>
          ))}
        </>
      )}
      {spec.id === 'E8-US2-UI1' && (
        <section className="panel">
          {cake.length === 0 || !menuCake?.allergens ? <p>No nutrition badge. This dish has no recipe data.</p> : <p>Allergens: {menuCake.allergens}. {menuCake.kcal} kcal per serving.</p>}
        </section>
      )}
      {spec.id === 'E8-US4-UI1' && (
        <section className="panel">
          {recipeRows.map((part) => <p key={part.name}>{part.name}: {part.quantity} {part.unit} per cake, enough for {part.batches} cakes.</p>)}
        </section>
      )}
      {spec.id === 'E9-US1-UI2' && (
        <>
          <label>Name<input aria-label="Name" value={form.name ?? ''} onChange={(event) => set('name', event.target.value)} /></label>
          <label>Unit<input aria-label="Unit" value={form.unit ?? ''} onChange={(event) => set('unit', event.target.value)} /></label>
          <label>Quantity<input aria-label="Quantity" value={form.quantity ?? ''} onChange={(event) => set('quantity', event.target.value)} /></label>
          <label>Reorder level<input aria-label="Reorder level" value={form.reorderAt ?? ''} onChange={(event) => set('reorderAt', event.target.value)} /></label>
        </>
      )}
      {(spec.id === 'E9-US1-UI3' || spec.id === 'E9-US3-UI1' || spec.id === 'E9-US1-UI4' || spec.id === 'E9-US1-UI5') && (
        <>
          <label>Ingredient
            <select aria-label="Ingredient" value={form.ingredient ?? ''} onChange={(event) => set('ingredient', event.target.value)}>
              <option value="">Choose</option>
              {stock.map((item) => <option key={item.id} value={item.id}>{item.name}</option>)}
            </select>
          </label>
          <label>Quantity<input aria-label="Quantity" value={form.quantity ?? ''} onChange={(event) => set('quantity', event.target.value)} /></label>
          {spec.id === 'E9-US3-UI1' && <label>Reason<input aria-label="Reason" value={form.reason ?? ''} onChange={(event) => set('reason', event.target.value)} /></label>}
        </>
      )}
      {spec.id === 'E9-US3-UI2' && (
        <section className="panel">
          <table>
            <thead><tr><th>Ingredient</th><th className="num">Expected</th><th className="num">Intake</th><th className="num">Wastage</th><th className="num">On hand</th></tr></thead>
            <tbody>
              {stock.map((item) => {
                const intake = (data?.movements ?? []).filter((row) => row.type === 'intake' && row.ingredientId === item.id).reduce((sum, row) => sum + Number(row.quantity), 0)
                const wasted = (data?.movements ?? []).filter((row) => row.type === 'wastage' && row.ingredientId === item.id).reduce((sum, row) => sum + Number(row.quantity), 0)
                return <tr key={item.id}><td>{item.name}</td><td className="num">{used[item.id] || 0}</td><td className="num">{intake}</td><td className="num">{wasted}</td><td className="num">{item.quantity}</td></tr>
              })}
            </tbody>
          </table>
        </section>
      )}
      {spec.id === 'E10-US1-UI3' && (
        <section className="panel">
          {!invoice ? <EmptyState>No invoices yet. A delivered order creates one.</EmptyState> : (
            <>
              <p>{invoice.id} · {invoice.status}</p>
              {(order?.lines ?? []).map((line: any) => <p key={line.id}>{line.qty} × {line.name}</p>)}
              <p>Food {money(Number(order?.food || 0))}</p>
              <p>Delivery {money(Number(order?.deliveryFee || 0))}</p>
              <p>Total {money(Number(invoice.total || 0))}</p>
              {invoice.refund && <p>{invoice.refund}</p>}
              {invoice.flag && <p>Flagged: {invoice.flag}</p>}
            </>
          )}
        </section>
      )}
      {(spec.id === 'E10-US2-UI1' || spec.id === 'E10-US3-UI2' || spec.id === 'E10-US4-UI1' || spec.id === 'E10-US4-UI2') && (
        <>
          <label>Invoice
            <select aria-label="Invoice" value={form.invoice ?? ''} onChange={(event) => set('invoice', event.target.value)}>
              <option value="">Choose</option>
              {(data?.invoices ?? []).map((row) => <option key={row.id} value={row.id}>{row.id}</option>)}
            </select>
          </label>
          {spec.id !== 'E10-US4-UI2' && <label>Amount<input aria-label="Amount" value={form.amount ?? ''} onChange={(event) => set('amount', event.target.value)} /></label>}
          {spec.id === 'E10-US2-UI1' && (
            <>
              <label>Method<input aria-label="Method" value={form.method ?? ''} onChange={(event) => set('method', event.target.value)} /></label>
              <label>Reference<input aria-label="Reference" value={form.reference ?? ''} onChange={(event) => set('reference', event.target.value)} /></label>
            </>
          )}
          {spec.id === 'E10-US4-UI2' && <label>Note<input aria-label="Note" value={form.note ?? ''} onChange={(event) => set('note', event.target.value)} /></label>}
          {(data?.payments ?? [])?.filter((row) => !form.invoice || row.invoiceId === form.invoice).map((row) => <p key={row.id}>{row.kind} {money(Number(row.amount))} · {row.method} · {row.reference}</p>)}
        </>
      )}
      {spec.id === 'E11-US1-UI2' && (
        <>
          <label>Name<input aria-label="Offer name" value={form.name ?? ''} onChange={(event) => set('name', event.target.value)} /></label>
          <label>What it does<input aria-label="What it does" value={form.detail ?? ''} onChange={(event) => set('detail', event.target.value)} /></label>
        </>
      )}
      {spec.id === 'E11-US2-UI1' && (
        <>
          <label>Name<input aria-label="Combo name" value={form.name ?? ''} onChange={(event) => set('name', event.target.value)} /></label>
          <label>Items<input aria-label="Items" value={form.items ?? ''} onChange={(event) => set('items', event.target.value)} /></label>
          <label>Bundle price<input aria-label="Bundle price" value={form.price ?? ''} onChange={(event) => set('price', event.target.value)} /></label>
        </>
      )}
      {spec.id === 'E11-US3-UI1' && (
        <section className="panel">
          {(data?.offers ?? []).map((offer) => <p key={offer.id}>{offer.name}: used {Number(offer.uses || 0)} times. {offer.detail}</p>)}
        </section>
      )}
      {spec.id === 'E12-US1-UI1' && (
        <div className="kpis">
          <div className="kpi"><span>Revenue</span><strong>{money(Number(finance?.revenue ?? 0))}</strong></div>
          <div className="kpi"><span>Commission</span><strong>{money(Number(finance?.commission ?? 0))}</strong></div>
          <div className="kpi"><span>Expenses</span><strong>{money(Number(finance?.expenses ?? 0))}</strong></div>
          <div className="kpi"><span>Left</span><strong>{money(left)}</strong></div>
        </div>
      )}
      {spec.id === 'E12-US1-UI4' && (
        <>
          <p>Expenses {money(Number(finance?.expenses ?? 0))}</p>
          {(data?.expenseLines ?? []).map((line) => <p key={line.id}>{line.category}: {money(Number(line.amount))} · {line.date}</p>)}
          <label>Category<input aria-label="Category" value={form.category ?? ''} onChange={(event) => set('category', event.target.value)} /></label>
          <label>Amount<input aria-label="Amount" value={form.amount ?? ''} onChange={(event) => set('amount', event.target.value)} /></label>
          <label>Date<input aria-label="Date" value={form.date ?? ''} onChange={(event) => set('date', event.target.value)} /></label>
        </>
      )}
      {spec.id === 'E12-US2-UI1' && <p>Cake margin unavailable. The recipe has quantities, not an ingredient cost.</p>}
      {spec.id === 'E12-US3-UI1' && (
        <Button variant="secondary" onClick={() => downloadBooks(finance, left)}>Download report</Button>
      )}
      <Button onClick={() => onSave(form)}>Save {spec.title}</Button>
    </>
  )
}

function downloadBooks(finance: DemoState['finance'], left: number) {
  const text = `Revenue,${Number(finance?.revenue ?? 0)}\nCommission,${Number(finance?.commission ?? 0)}\nExpenses,${Number(finance?.expenses ?? 0)}\nLeft,${left}\n`
  const link = document.createElement('a')
  link.href = URL.createObjectURL(new Blob([text], { type: 'text/csv' }))
  link.download = 'khaanago-finance.csv'
  link.click()
  URL.revokeObjectURL(link.href)
}

function RecordTable({ spec, data }: { spec: ScreenSpec; data: DemoState | null }) {
  const blob = `${spec.module} ${spec.title}`.toLowerCase()
  const rows = blob.includes('stock') || blob.includes('inventory') ? data?.stock
    : blob.includes('menu') || blob.includes('catalogue') ? data?.menu
    : blob.includes('invoice') ? data?.invoices
    : blob.includes('complaint') ? data?.complaints
    : blob.includes('slot') || blob.includes('capacity') ? data?.slots
    : blob.includes('order') ? data?.orders
    : null
  if (!rows) return null
  if (rows.length === 0) return <EmptyState>No orders yet.</EmptyState>
  return (
    <section className="panel">
      <table>
        <tbody>
          {rows.slice(0, 8).map((row, index) => (
            <tr key={row.id || index}><td>{row.name || row.id || row.subject}</td><td className="num">{row.price != null ? money(Number(row.price)) : row.status || paceLabel(row.band, row.percent) || row.quantity || ''}</td></tr>
          ))}
        </tbody>
      </table>
    </section>
  )
}
