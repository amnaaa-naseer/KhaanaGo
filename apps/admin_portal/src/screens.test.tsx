import { fireEvent, render, screen, within } from '@testing-library/react'
import { describe, expect, it } from 'vitest'
import catalog from '../../../packages/screen-catalog/screens.json'
import { adminNav, ScreenApp, ScreenBody, type ScreenSpec } from '../../../packages/khaana-web/src/ScreenApp'

const admin = (catalog as ScreenSpec[]).filter((item) => item.role === 'admin' || item.role === 'shared')

describe('admin inventory', () => {
  it('covers every admin and shared design', () => {
    expect(admin).toHaveLength(29)
    expect(new Set(admin.map((item) => item.id)).size).toBe(29)
  })

  it('keeps the sidebar to nine groups and leaves out error and sign-in screens', () => {
    expect(adminNav.map((group) => group.label)).toEqual([
      'Overview',
      'Vendors',
      'Riders and fleets',
      'Orders',
      'Finance',
      'Operations',
      'Complaints and ratings',
      'Audit log',
      'Users',
    ])
    const titles = adminNav.flatMap((group) => group.screens).map((id) => admin.find((item) => item.id === id)?.title)
    expect(titles).not.toContain('Admin sign-in')
    expect(titles).not.toContain('Something went wrong')
    expect(titles.some((title) => title?.startsWith('Page not found'))).toBe(false)
  })

  it('renders each title and save action without a design id', () => {
    for (const spec of admin) {
      const view = render(<ScreenBody spec={spec} role="admin" onOpen={() => undefined} />)
      expect(screen.queryByText(spec.id)).toBeNull()
      expect(screen.queryByText(`${spec.priority} · ${spec.kind}`)).toBeNull()
      expect(screen.getByRole('heading', { name: spec.title })).toBeTruthy()
      expect(screen.getByRole('button', { name: `Save ${spec.title}` })).toBeTruthy()
      view.unmount()
    }
  })

  it('renders admin sidebar with distinct icons, no empty square icons, and nested subtabs', () => {
    sessionStorage.setItem('khaanago:admin:session', JSON.stringify({
      token: 'demo-admin',
      role: 'admin',
      name: 'Platform admin',
      identifier: 'admin@khaanago.test',
    }))
    sessionStorage.setItem('khaanago:admin:screen', 'E20-US4-UI1')

    const { container, unmount } = render(<ScreenApp role="admin" homeId="E20-US4-UI1" />)
    const aside = container.querySelector('aside')!
    expect(aside.querySelectorAll('svg rect')).toHaveLength(0)
    expect(aside.querySelectorAll('button.nav-parent svg.nav-icon')).toHaveLength(adminNav.length)

    const ridersBtn = within(aside).getByRole('button', { name: 'Riders and fleets' })
    expect(ridersBtn.getAttribute('aria-expanded')).toBe('false')
    fireEvent.click(ridersBtn)

    expect(ridersBtn.getAttribute('aria-expanded')).toBe('true')
    const subGroup = within(aside).getByRole('group', { name: 'Riders and fleets sub-pages' })
    const partnerFleets = within(subGroup).getByRole('button', { name: 'Partner fleets' })
    expect(partnerFleets.classList.contains('nav-sub')).toBe(true)

    fireEvent.click(partnerFleets)
    expect(partnerFleets.getAttribute('aria-current')).toBe('page')
    expect(ridersBtn.classList.contains('sub-active')).toBe(true)

    unmount()
    sessionStorage.clear()
  })
})