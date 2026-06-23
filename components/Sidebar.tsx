'use client';

import { useRouter, usePathname } from 'next/navigation';
import { useEffect, useMemo, useState } from 'react';
import {
  CheckSquare,
  ChevronLeft,
  ChevronRight,
  FolderKanban,
  LayoutGrid,
  Settings,
} from 'lucide-react';
import { useApp } from '@/lib/AppContext';
import { getAvatarUrl } from '@/lib/utils';
import SettingsMenu from './SettingsMenu';
import styles from './Sidebar.module.css';

interface SidebarProps {
  activeTab: string;
  user?: any;
  onLogout?: () => void;
  onRefresh?: () => void;
  pageTitle?: string;
  topbarRight?: React.ReactNode;
  children: React.ReactNode;
  onNewTask?: () => void;
  onNewProject?: () => void;
}

const NAV_ITEMS = [
  { id: 'overview', label: 'Overview', icon: LayoutGrid, path: '/' },
  { id: 'projects', label: 'Projects', icon: FolderKanban, path: '/projects' },
  { id: 'tasks', label: 'Tasks', icon: CheckSquare, path: '/tasks' },
];

function getInitials(name?: string) {
  if (!name) return '?';
  return name.split(' ').map((word) => word[0]).join('').toUpperCase().slice(0, 2);
}

export default function AppShell({
  activeTab,
  user,
  children,
}: SidebarProps) {
  const { activeWorkspace } = useApp();
  const router = useRouter();
  const pathname = usePathname();
  const [collapsed, setCollapsed] = useState(false);

  const isSuperAdmin = useMemo(() => {
    return pathname?.startsWith('/superadmin') || pathname?.startsWith('/super-admin');
  }, [pathname]);

  useEffect(() => {
    const routes = ['/', '/projects', '/tasks', '/chat', '/calendar', '/tracking', '/profile', '/brain', '/notifications', '/ai-assistant'];
    if (isSuperAdmin) {
      routes.push('/super-admin/dashboard', '/super-admin/ai-workers');
    }

    routes.forEach((route) => {
      try {
        router.prefetch(route);
      } catch {}
    });
  }, [isSuperAdmin, router]);

  const goto = (path: string) => {
    router.push(path);
  };

  const sbClass = `${styles.sidebar} ${collapsed ? styles.collapsed : ''}`;
  const mainClass = `${styles.main} ${collapsed ? styles.mainCollapsed : ''}`;

  return (
    <div className={styles.shell}>
      <aside className={sbClass}>
        {collapsed ? (
          <div className={styles.topCollapsed}>
            <button className={styles.topCollapsedLogo} onClick={() => router.push('/')}>
              <img src="/logo.png" alt="inyourtask" className={styles.topCollapsedImg} />
            </button>
            <button
              type="button"
              className={styles.topCollapseBtn}
              onClick={() => setCollapsed((value) => !value)}
              title="Expand sidebar"
            >
              <ChevronRight size={16} strokeWidth={2.5} />
            </button>
          </div>
        ) : (
          <div className={styles.topExpanded}>
            <button className={styles.topLogoRow} onClick={() => router.push('/')}>
              <img src="/logo-long.png" alt="inyourtask" className={styles.topLongLogo} />
            </button>
            <div className={styles.topRow}>
              <div className={styles.topWsInfo} onClick={() => router.push('/brain')} style={{ cursor: 'pointer' }}>
                <div className={styles.topWsName}>{activeWorkspace?.name || 'Workspace'}</div>
                <div className={styles.topWsMeta}>{activeWorkspace?.type || 'workspace'}</div>
              </div>
              <button
                type="button"
                className={styles.topCollapseBtnEx}
                onClick={() => setCollapsed((value) => !value)}
                title="Collapse sidebar"
              >
                <ChevronLeft size={15} strokeWidth={2.5} />
              </button>
            </div>
          </div>
        )}

        <nav className={styles.navSection}>
          {!collapsed && <div className={styles.navLabel}>Menu</div>}
          {NAV_ITEMS.map((item) => {
            const Icon = item.icon;
            const isActive = activeTab === item.id;
            return (
              <button
                key={item.id}
                className={`${styles.navItem} ${isActive ? styles.navItemActive : ''}`}
                onClick={() => goto(item.path)}
                title={collapsed ? item.label : undefined}
              >
                <span className={`${styles.navIcon} ${isActive ? styles.navIconActive : ''}`}>
                  <Icon size={18} />
                </span>
                {!collapsed && <span className={styles.navLabelText}>{item.label}</span>}
                {isActive && <span className={styles.navDot} />}
              </button>
            );
          })}
        </nav>

        <div className={styles.userSection}>
          {user && (
            <div className={`${styles.userCard} ${collapsed ? styles.userCardCollapsed : ''}`}>
              <div className={styles.userAvatar} onClick={() => goto('/profile')} style={{ cursor: 'pointer' }}>
                {user.avatar ? (
                  <img
                    src={getAvatarUrl(user.avatar)}
                    alt={user.full_name}
                    style={{ width: '100%', height: '100%', objectFit: 'cover', borderRadius: '50%' }}
                    onError={(e) => {
                      const img = e.currentTarget;
                      if (img.dataset.fallbackApplied) return;
                      img.dataset.fallbackApplied = '1';
                      img.src = '/default-avatar.svg';
                    }}
                  />
                ) : (
                  getInitials(user.full_name || user.username)
                )}
              </div>
              {!collapsed && (
                <div className={styles.userInfo} onClick={() => goto('/profile')} style={{ cursor: 'pointer' }}>
                  <div className={styles.userName}>{user.full_name || user.username}</div>
                  <div className={styles.userRole}>{activeWorkspace?.role || user.role}</div>
                </div>
              )}
              <div className={styles.userActions}>
                <button
                  type="button"
                  className={styles.gearBtn}
                  onClick={() => goto('/brain')}
                  title="Workspace Settings"
                  aria-label="Workspace Settings"
                >
                  <Settings size={13} />
                </button>
                <SettingsMenu variant="sidebar" />
              </div>
            </div>
          )}
        </div>
      </aside>

      <div className={mainClass}>
        <main className={styles.content}>{children}</main>
      </div>
    </div>
  );
}
