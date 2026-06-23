import { NextRequest, NextResponse } from 'next/server';
import { getSessionUser } from '@/lib/api-auth';
import { hasWorkspaceAdminAccess } from '@/lib/workspace-permissions';
import { getRequestWorkspaceContext } from '@/lib/workspace-context';
import { syncWorkspaceJobPositionsToOrganization } from '@/lib/organization-sync';

/**
 * POST /api/admin/sync-primary-info
 * Sync job_position -> organizational units -> primary org_unit_staff assignments.
 * This keeps team member, organization tree, and user profile views aligned.
 */
export async function POST(req: NextRequest) {
  const user = await getSessionUser(req);
  const workspaceContext = await getRequestWorkspaceContext(req);
  if (!hasWorkspaceAdminAccess(user as any, workspaceContext.activeWorkspace)) {
    return NextResponse.json({ success: false, error: 'Admin access required' }, { status: 403 });
  }

  const workspaceId = workspaceContext.activeWorkspace?.workspace_id || null;
  if (!workspaceId) {
    return NextResponse.json({ success: false, error: 'Workspace not found' }, { status: 400 });
  }

  try {
    const result = await syncWorkspaceJobPositionsToOrganization({
      workspaceId,
      workspaceName: workspaceContext.activeWorkspace?.name || 'Workspace',
      createdBy: user!.username
    });

    return NextResponse.json({
      success: true,
      message: `Synced ${result.updatedUsers} users, created ${result.createdUnits} units`,
      ...result
    });
  } catch (e: any) {
    console.error('[SYNC] Error:', e);
    return NextResponse.json({ success: false, error: e.message }, { status: 500 });
  }
}
