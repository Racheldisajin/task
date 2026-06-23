'use client';

import {
  Info, Search, CheckSquare, BellOff, Bell, Clock,
  Heart, X, Flag, UserX, Trash2, MessageSquare, Video,
  Plus, Zap
} from 'lucide-react';

interface ChatHeaderMenuProps {
  onClose: () => void;
  onNewChat?: () => void;
  onSessions?: () => void;
  onAIPanel?: () => void;
  onContactInfo: () => void;
  onSearch: () => void;
  onSelectMessages: () => void;
  onMuteToggle: () => void;
  onDisappearing: () => void;
  onFavourite: () => void;
  onReport?: () => void;
  onBlock?: () => void;
  onClearChat?: () => void;
  onDeleteChat?: () => void;
  isMuted?: boolean;
  isFavourite?: boolean;
  convType?: string;
}

export default function ChatHeaderMenu({
  onClose, onNewChat, onSessions, onAIPanel, onContactInfo, onSearch, onSelectMessages,
  onMuteToggle, onDisappearing, onFavourite, onReport,
  onBlock, onClearChat, onDeleteChat, isMuted, isFavourite, convType
}: ChatHeaderMenuProps) {
  const isAI = convType === 'ai_agent' || convType === 'ai_personal';

  const items = [
    ...(onNewChat ? [{ icon: <Plus size={15} />, label: isAI ? 'New Session' : 'New Chat', action: onNewChat, primary: true }] : []),
    ...(onSessions ? [{ icon: <MessageSquare size={15} />, label: 'Chat Sessions', action: onSessions }] : []),
    ...(onAIPanel ? [{ icon: <Zap size={15} />, label: 'AI Capabilities', action: onAIPanel }] : []),
    { divider: onNewChat || onSessions || onAIPanel },
    { icon: <Info size={15} />, label: 'Contact info', action: onContactInfo },
    { icon: <Search size={15} />, label: 'Search messages', action: onSearch },
    { icon: <CheckSquare size={15} />, label: 'Select messages', action: onSelectMessages },
    ...(!isAI ? [
      { icon: isMuted ? <Bell size={15} /> : <BellOff size={15} />, label: isMuted ? 'Unmute' : 'Mute', action: onMuteToggle },
      { icon: <Clock size={15} />, label: 'Disappearing messages', action: onDisappearing },
      { icon: <Heart size={15} />, label: isFavourite ? 'Remove favourite' : 'Add to favourites', action: onFavourite },
    ] : []),
    { divider: true },
    ...(!isAI && onReport && onBlock ? [
      { icon: <Flag size={15} />, label: 'Report', action: onReport, danger: true },
      { icon: <UserX size={15} />, label: 'Block', action: onBlock, danger: true },
    ] : []),
    ...(onClearChat ? [{ icon: <Trash2 size={15} />, label: 'Clear chat', action: onClearChat, danger: true }] : []),
    ...(onDeleteChat ? [{ icon: <X size={15} />, label: convType === 'group' ? 'Leave group' : 'Delete chat', action: onDeleteChat, danger: true }] : []),
  ].filter(item => item);

  return (
    <div style={{
      position: 'absolute',
      top: '100%',
      right: 0,
      marginTop: 6,
      background: 'white',
      border: '1px solid rgba(226,232,240,0.8)',
      borderRadius: 16,
      boxShadow: '0 10px 40px rgba(0,0,0,0.15)',
      padding: '8px',
      minWidth: 230,
      zIndex: 300,
      animation: 'fadeInScale 140ms ease',
    }} onClick={e => e.stopPropagation()}>
      {items.map((item: any, i) => item.divider ? (
        <div key={i} style={{ height: 1, background: 'rgba(226,232,240,0.5)', margin: '6px 0' }} />
      ) : (
        <button key={item.label} onClick={() => { item.action(); onClose(); }}
          style={{
            display: 'flex', alignItems: 'center', gap: 12,
            width: '100%', padding: '10px 14px',
            border: 'none', borderRadius: 10, 
            background: item.primary ? 'rgba(36,89,178,0.08)' : 'none',
            cursor: 'pointer', fontSize: '0.875rem',
            fontFamily: 'DM Sans, sans-serif',
            fontWeight: item.primary ? 600 : 500,
            color: item.danger ? '#dc2626' : item.primary ? '#2459b2' : '#374151',
            textAlign: 'left', transition: 'all 120ms',
          }}
          onMouseEnter={e => {
            if (item.primary) e.currentTarget.style.background = 'rgba(36,89,178,0.14)';
            else e.currentTarget.style.background = item.danger ? 'rgba(239,68,68,0.06)' : '#F9FAFB';
          }}
          onMouseLeave={e => (e.currentTarget.style.background = item.primary ? 'rgba(36,89,178,0.08)' : 'none')}>
          <span style={{ color: item.danger ? '#dc2626' : item.primary ? '#2459b2' : '#6B7280', flexShrink: 0 }}>{item.icon}</span>
          {item.label}
        </button>
      ))}
    </div>
  );
}

