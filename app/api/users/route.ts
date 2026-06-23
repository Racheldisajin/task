import { NextRequest, NextResponse } from 'next/server';
import { getRequestWorkspaceContext } from '@/lib/workspace-context';
import { query } from '@/lib/db';

export async function GET(req: NextRequest) {
  try {
    const { user, memberUsernames } = await getRequestWorkspaceContext(req);
    if (!user) {
      return NextResponse.json({ success: false, error: 'Unauthorized' }, { status: 401 });
    }

    const { searchParams } = new URL(req.url);
    const search = String(searchParams.get('search') || '').trim();
    const limit = Math.max(1, Math.min(50, Number(searchParams.get('limit') || 20)));

    if (!search) {
      return NextResponse.json({ success: true, users: [] });
    }

    const scopeUsernames = memberUsernames.length > 0 ? memberUsernames : [user.username];
    const rows = await query<any[]>(`
      SELECT username, full_name, avatar, email, job_position
      FROM users
      WHERE is_active = 1
        AND username IN (${scopeUsernames.map(() => '?').join(',')})
        AND (
          username LIKE ?
          OR full_name LIKE ?
          OR email LIKE ?
          OR job_position LIKE ?
        )
      ORDER BY
        CASE WHEN username = ? THEN 0 ELSE 1 END,
        full_name ASC,
        username ASC
      LIMIT ${limit}
    `, [
      ...scopeUsernames,
      `%${search}%`,
      `%${search}%`,
      `%${search}%`,
      `%${search}%`,
      user.username
    ]);

    return NextResponse.json({ success: true, users: rows });
  } catch (error: any) {
    return NextResponse.json({ success: false, error: error.message }, { status: 500 });
  }
}
