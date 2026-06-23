import { NextRequest, NextResponse } from 'next/server';
import { requireUser } from '@/lib/api-auth';
import { hasWorkspaceAdminAccess } from '@/lib/workspace-permissions';
import { getRequestWorkspaceContext } from '@/lib/workspace-context';
import { syncWorkspaceJobPositionsToOrganization } from '@/lib/organization-sync';

export async function POST(request: NextRequest) {
  try {
    const auth = await requireUser(request);
    if ('response' in auth) return auth.response;

    const workspaceContext = await getRequestWorkspaceContext(request);
    if (!hasWorkspaceAdminAccess(auth.user as any, workspaceContext.activeWorkspace)) {
      return NextResponse.json({ success: false, error: 'Unauthorized' }, { status: 403 });
    }

    const workspaceId = workspaceContext.activeWorkspace?.workspace_id || null;
    if (!workspaceId) {
      return NextResponse.json({ success: false, error: 'Workspace not found' }, { status: 400 });
    }

    const result = await syncWorkspaceJobPositionsToOrganization({
      workspaceId,
      workspaceName: workspaceContext.activeWorkspace?.name || 'Workspace',
      createdBy: auth.user.username
    });

    return NextResponse.json({
      success: true,
      created: result.createdUnits,
      total: result.results.length,
      updatedAssignments: result.updatedAssignments,
      updatedUsers: result.updatedUsers,
      results: result.results,
      message: `Created ${result.createdUnits} new organizational units from job positions and synchronized ${result.updatedUsers} users`
    });
  } catch (error: any) {
    console.error('[Sync Job Positions] Error:', error);
    return NextResponse.json({
      success: false,
      error: error.message || 'Internal server error'
    }, { status: 500 });
  }
}
