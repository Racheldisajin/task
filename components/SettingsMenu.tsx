'use client';

import { useEffect, useMemo, useRef, useState } from 'react';
import { usePathname, useRouter } from 'next/navigation';
import {
  Activity,
  CalendarDays,
  LogOut,
  MessageCircle,
  MoreHorizontal,
  Plus,
  Shield,
  Sparkles,
  Settings,
  UserRound,
  Users,
  type LucideIcon,
} from 'lucide-react';
import { useApp } from '@/lib/AppContext';
import { hasWorkspaceAdminAccess, isPlatformSuperAdminUser } from '@/lib/workspace-permissions';
import styles from './SettingsMenu.module.css';

type Variant = 'sidebar' | 'bottom';

type MenuItem = {
  label: string;
  path: string;
  icon: LucideIcon;
};

const quickItems: MenuItem[] = [
  { label: 'Chat', path: '/chat', icon: MessageCircle },
  { label: 'Calendar', path: '/calendar', icon: CalendarDays },
  { label: 'AI Assistant', path: '/ai-assistant', icon: Sparkles },
  { label: 'Report', path: '/tracking', icon: Activity },
];

const settingsItems: MenuItem[] = [
  { label: 'Profile', path: '/profile', icon: UserRound },
  { label: 'Workspace', path: '/brain', icon: Settings },
];

export default function SettingsMenu({ variant = 'sidebar', className }: { variant?: Variant; className?: string }) {
  const router = useRouter();
  const pathname = usePathname();
  const { user, workspaces, activeWorkspace, setActiveWorkspace, handleLogout } = useApp();
  const [open, setOpen] = useState(false);
  const rootRef = useRef<HTMLDivElement>(null);

  const isPlatformSuperAdmin = isPlatformSuperAdminUser(user);
  const canAccessWorkspaceAdmin = hasWorkspaceAdminAccess(user as any, activeWorkspace);

  const isActiveRoute = useMemo(() => {
    return [
  '/chat',
  '/calendar',
  '/tracking',
  '/profile',
  '/brain',
      '/admin',
      '/superadmin',
      '/super-admin',
      '/ai-assistant',
    ].some((route) => pathname === route || pathname?.startsWith(`${route}/`));
  }, [pathname]);

  const goTo = (path: string) => {
    setOpen(false);
    router.push(path);
  };

  const createWorkspace = async () => {
    const defaultName = `${user?.full_name || user?.username || 'My'} Workspace`;
    const workspaceName = window.prompt('Nama workspace baru', defaultName);
    if (!workspaceName || !workspaceName.trim()) return;

    try {
      const res = await fetch('/api/workspaces', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        credentials: 'include',
        body: JSON.stringify({ name: workspaceName.trim(), type: 'team' }),
      });
      const data = await res.json();
      if (!data.success) {
        window.alert(data.error || 'Gagal membuat workspace');
        return;
      }
      window.location.reload();
    } catch {
      window.alert('Gagal membuat workspace');
    }
  };

  useEffect(() => {
    const onOutside = (event: MouseEvent) => {
      if (rootRef.current && !rootRef.current.contains(event.target as Node)) {
        setOpen(false);
      }
    };
    const onEsc = (event: KeyboardEvent) => {
      if (event.key === 'Escape') setOpen(false);
    };

    document.addEventListener('mousedown', onOutside);
    document.addEventListener('keydown', onEsc);
    return () => {
      document.removeEventListener('mousedown', onOutside);
      document.removeEventListener('keydown', onEsc);
    };
  }, []);

  useEffect(() => {
    setOpen(false);
  }, [pathname]);

  const renderMenuItem = (item: MenuItem) => {
    const Icon = item.icon;
    const active = pathname === item.path || pathname?.startsWith(`${item.path}/`);
    return (
      <button
        key={item.path}
        type="button"
        className={`${styles.menuItem} ${active ? styles.menuItemActive : ''}`}
        onClick={() => goTo(item.path)}
      >
        <span className={styles.menuIcon}><Icon size={16} /></span>
        <span className={styles.menuText}>{item.label}</span>
      </button>
    );
  };

  const TriggerIcon = MoreHorizontal;

  return (
    <div ref={rootRef} className={`${styles.wrap} ${variant === 'bottom' ? styles.bottom : styles.sidebar} ${className || ''}`}>
      <button
        type="button"
        className={`${variant === 'bottom' ? styles.triggerBottom : styles.triggerSidebar} ${isActiveRoute ? styles.triggerActive : ''}`}
        aria-haspopup="menu"
        aria-expanded={open}
        aria-label="Open quick menu"
        title={variant === 'bottom' ? 'More' : 'Quick menu'}
        onClick={() => setOpen((current) => !current)}
      >
        <span className={styles.triggerIcon}>
          <TriggerIcon size={variant === 'bottom' ? 20 : 16} />
        </span>
        {variant === 'bottom' && <span className={styles.triggerLabel}>More</span>}
      </button>

      {open && (
        <div className={`${styles.menu} ${variant === 'bottom' ? styles.menuBottom : styles.menuSidebar}`} role="menu">
          <div className={styles.menuHeader}>
            <div className={styles.workspaceName}>{activeWorkspace?.name || 'Workspace'}</div>
            <div className={styles.workspaceMeta}>
              {activeWorkspace?.role || 'member'} / {activeWorkspace?.type || 'workspace'}
            </div>
          </div>

          <div className={styles.workspaceBlock}>
            <div className={styles.sectionLabel}>Workspace</div>
            <div className={styles.workspaceRow}>
              <select
                value={activeWorkspace?.workspace_id || ''}
                onChange={(e) => setActiveWorkspace(e.target.value)}
                className={styles.workspaceSelect}
              >
                {workspaces.length === 0 ? (
                  <option value="">No workspace</option>
                ) : (
                  workspaces.map((ws) => (
                    <option key={ws.workspace_id} value={ws.workspace_id}>
                      {ws.name}
                    </option>
                  ))
                )}
              </select>
              <button type="button" onClick={createWorkspace} className={styles.workspaceNew} title="New Workspace">
                <Plus size={14} />
              </button>
            </div>
          </div>

          <div className={styles.menuBody}>
            <div className={styles.column}>
              <div className={styles.group}>
                <div className={styles.sectionLabel}>Menu</div>
                <div className={styles.grid}>
                  {quickItems.map(renderMenuItem)}
                </div>
              </div>

              <div className={styles.group}>
                <div className={styles.sectionLabel}>Settings</div>
                <div className={styles.grid}>
                  {settingsItems.map(renderMenuItem)}
                  {canAccessWorkspaceAdmin && renderMenuItem({ label: 'Admin', path: '/admin/users', icon: Users })}
                </div>
              </div>
            </div>

            <div className={styles.column}>
              {isPlatformSuperAdmin && (
                <div className={styles.group}>
                  <div className={styles.sectionLabel}>Platform</div>
                  <button
                    type="button"
                    className={`${styles.menuItem} ${(pathname?.startsWith('/superadmin') || pathname?.startsWith('/super-admin')) ? styles.menuItemActive : ''}`}
                    onClick={() => goTo('/super-admin/dashboard')}
                  >
                    <span className={styles.menuIcon}><Shield size={16} /></span>
                    <span className={styles.menuText}>Super Admin</span>
                  </button>
                </div>
              )}

              {handleLogout && (
                <div className={styles.logoutRow}>
                  <button type="button" className={styles.logoutButton} onClick={() => { setOpen(false); handleLogout(); }}>
                    <LogOut size={16} />
                    <span>Logout</span>
                  </button>
                </div>
              )}
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
