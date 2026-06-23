import { NextRequest, NextResponse } from 'next/server';
import { requireUser } from '@/lib/api-auth';
import { getRequestWorkspaceContext } from '@/lib/workspace-context';
import { LogModel } from '@/models/LogModel';
import { query } from '@/lib/db';

const logsCache: Record<string, { ts: number; data: any[] }> = {};
const LOGS_CACHE_TTL = 15_000;

export async function GET(request: NextRequest) {
  try {
    const auth = await requireUser(request);
    if ('response' in auth) return auth.response;

    const { activeWorkspace, memberUsernames } = await getRequestWorkspaceContext(request);
    const { searchParams } = new URL(request.url);
    const noCache = searchParams.get('nocache') === '1';
    const cacheKey = `${auth.user.username}:${activeWorkspace?.workspace_id || 'none'}:logs`;

    if (!noCache) {
      const cached = logsCache[cacheKey];
      if (cached && Date.now() - cached.ts < LOGS_CACHE_TTL) {
        return NextResponse.json({ success: true, data: cached.data }, {
          headers: { 'Cache-Control': 'private, max-age=10, stale-while-revalidate=25' }
        });
      }
    }

    const scopeUsernames = memberUsernames.length > 0 ? memberUsernames : [auth.user.username];
    const logs = await query(
      `SELECT *
       FROM weekly_snapshot
       WHERE changed_by IN (${scopeUsernames.map(() => '?').join(',')})
       ORDER BY timestamp DESC
       LIMIT 200`,
      scopeUsernames
    );

    logsCache[cacheKey] = { ts: Date.now(), data: logs as any[] };
    return NextResponse.json({ success: true, data: logs }, {
      headers: { 'Cache-Control': 'private, max-age=10, stale-while-revalidate=25' }
    });
  } catch (error: any) {
    return NextResponse.json(
      { success: false, error: error.message },
      { status: 500 }
    );
  }
}

export async function POST(request: NextRequest) {
  try {
    const auth = await requireUser(request);
    if ('response' in auth) return auth.response;

    const { activeWorkspace } = await getRequestWorkspaceContext(request);
    const body = await request.json().catch(() => ({}));

    const itemType = body.item_type === 'Task' ? 'Task' : 'Project';
    const itemId = String(body.item_id || '').trim();
    const itemName = String(body.item_name || itemId).trim();
    const projectName = String(body.project_name || '').trim() || null;
    const changeType = String(body.change_type || 'Manual Update').trim();

    if (!itemId) {
      return NextResponse.json({ success: false, error: 'Item ID is required' }, { status: 400 });
    }

    const result = await LogModel.create({
      item_type: itemType,
      item_id: itemId,
      item_name: itemName,
      project_name: projectName || undefined,
      change_type: changeType,
      from_version: body.from_version !== undefined && body.from_version !== '' ? Number(body.from_version) : undefined,
      to_version: body.to_version !== undefined && body.to_version !== '' ? Number(body.to_version) : undefined,
      from_value: body.from_value !== undefined ? String(body.from_value) : undefined,
      to_value: body.to_value !== undefined ? String(body.to_value) : undefined,
      changed_by: auth.user.username,
      notes: body.notes ? String(body.notes) : `${activeWorkspace?.name || 'Workspace'} manual log`
    });

    if (!result.success) {
      return NextResponse.json({ success: false, error: result.error || 'Failed to save log' }, { status: 500 });
    }

    for (const key of Object.keys(logsCache)) {
      delete logsCache[key];
    }

    return NextResponse.json({ success: true });
  } catch (error: any) {
    return NextResponse.json(
      { success: false, error: error.message || 'Failed to save log' },
      { status: 500 }
    );
  }
}
