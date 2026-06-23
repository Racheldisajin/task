'use client';

/**
 * ViewToolbar Component
 *
 * Modern header bar for projects/tasks views with layout toggle,
 * scope filter, and access to view settings.
 */

import { Filter, LayoutGrid, LayoutList, Settings2 } from 'lucide-react';
import styles from './ViewToolbar.module.css';

interface ViewToolbarProps {
  title: string;
  subtitle: string;
  layout: 'table' | 'list';
  scopeFilter: 'all' | 'mine';
  scopeLabelAll: string;
  scopeLabelMine: string;
  onLayoutToggle: () => void;
  onScopeChange: (next: 'all' | 'mine') => void;
  onOpenSettings: () => void;
  itemCount: number;
}

export default function ViewToolbar({
  title,
  subtitle,
  layout,
  scopeFilter,
  scopeLabelAll,
  scopeLabelMine,
  onLayoutToggle,
  onScopeChange,
  onOpenSettings,
  itemCount,
}: ViewToolbarProps) {
  return (
    <section className={styles.toolbar}>
      <div className={styles.surface}>
        <div className={styles.hero}>
          <div className={styles.heroCopy}>
            <div className={styles.eyebrow}>
              <Filter size={13} />
              {title}
            </div>
            <div className={styles.titleRow}>
              <h2>{title}</h2>
              <span className={styles.countBadge}>{itemCount}</span>
            </div>
            <p>{subtitle}</p>
          </div>

          <div className={styles.actions}>
            <div className={styles.scopeGroup} role="tablist" aria-label={`${title} filter`}>
              <button
                type="button"
                className={`${styles.scopeButton} ${scopeFilter === 'all' ? styles.scopeButtonActive : ''}`}
                onClick={() => onScopeChange('all')}
              >
                {scopeLabelAll}
              </button>
              <button
                type="button"
                className={`${styles.scopeButton} ${scopeFilter === 'mine' ? styles.scopeButtonActive : ''}`}
                onClick={() => onScopeChange('mine')}
              >
                {scopeLabelMine}
              </button>
            </div>

            <button
              type="button"
              onClick={onLayoutToggle}
              className={styles.layoutButton}
              aria-label={`Switch to ${layout === 'table' ? 'list' : 'table'} view`}
              title={`Switch to ${layout === 'table' ? 'list' : 'table'} view`}
            >
              {layout === 'table' ? <LayoutList size={16} /> : <LayoutGrid size={16} />}
              <span>{layout === 'table' ? 'List' : 'Table'}</span>
            </button>

            <button
              type="button"
              onClick={onOpenSettings}
              className={styles.settingsButton}
              aria-label="Open view settings"
              title="View Settings"
            >
              <Settings2 size={16} />
            </button>
          </div>
        </div>
      </div>
    </section>
  );
}
