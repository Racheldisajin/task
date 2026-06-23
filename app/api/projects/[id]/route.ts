import { NextRequest, NextResponse } from 'next/server';
import { ProjectModel } from '@/models/ProjectModel';
import { getAuditActor, requireUser } from '@/lib/api-auth';
import { getRequestWorkspaceContext } from '@/lib/workspace-context';
import { buildProjectVisibilityScope } from '@/lib/item-visibility';
import { query } from '@/lib/db';

export async function GET(
  request: NextRequest,
  { params }: { params: { id: string } }
) {
  try {
    const auth = await requireUser(request);
    if ('response' in auth) return auth.response;

    const workspaceContext = await getRequestWorkspaceContext(request);
    const scope = await buildProjectVisibilityScope('p', workspaceContext.activeWorkspace?.workspace_id, {
      username: auth.user.username,
      full_name: auth.user.full_name,
      role: auth.user.role
    }, workspaceContext.activeWorkspace);

    const projects = await query<any[]>(`
      SELECT p.*
      FROM projects p
      WHERE p.project_id = ? AND ${scope.sql}
      LIMIT 1
    `, [params.id, ...scope.params]);

    const project = projects[0];
    if (!project) {
      return NextResponse.json(
        { success: false, error: 'Project not found' },
        { status: 404 }
      );
    }
    return NextResponse.json({ success: true, data: project });
  } catch (error: any) {
    return NextResponse.json(
      { success: false, error: error.message },
      { status: 500 }
    );
  }
}

export async function PUT(
  request: NextRequest,
  { params }: { params: { id: string } }
) {
  try {
    const auth = await requireUser(request);
    if ('response' in auth) return auth.response;

    const body = await request.json();
    const workspaceContext = await getRequestWorkspaceContext(request);
    const scope = await buildProjectVisibilityScope('p', workspaceContext.activeWorkspace?.workspace_id, {
      username: auth.user.username,
      full_name: auth.user.full_name,
      role: auth.user.role
    }, workspaceContext.activeWorkspace);

    const visibleProject = await query<any[]>(`
      SELECT p.project_id
      FROM projects p
      WHERE p.project_id = ? AND ${scope.sql}
      LIMIT 1
    `, [params.id, ...scope.params]);

    if (visibleProject.length === 0) {
      return NextResponse.json(
        { success: false, error: 'Project not found' },
        { status: 404 }
      );
    }

    // Calendar drag/resize: only start_date or due_date update
    if ((Object.keys(body).length === 1 && 'due_date' in body) || 
        (Object.keys(body).length === 1 && 'start_date' in body)) {
      if ('due_date' in body) {
        const result = await ProjectModel.updateDueDate(params.id, body.due_date, getAuditActor(auth.user));
        if (result.success) return NextResponse.json({ success: true });
        return NextResponse.json({ success: false, error: result.error }, { status: 400 });
      }
      if ('start_date' in body) {
        const result = await ProjectModel.updateStartDate(params.id, body.start_date, getAuditActor(auth.user));
        if (result.success) return NextResponse.json({ success: true });
        return NextResponse.json({ success: false, error: result.error }, { status: 400 });
      }
    }

    const result = await ProjectModel.update(params.id, body, getAuditActor(auth.user));
    
    if (result.success) {
      return NextResponse.json({ success: true });
    } else {
      return NextResponse.json(
        { success: false, error: result.error },
        { status: 400 }
      );
    }
  } catch (error: any) {
    return NextResponse.json(
      { success: false, error: error.message },
      { status: 500 }
    );
  }
}

export async function DELETE(
  request: NextRequest,
  { params }: { params: { id: string } }
) {
  try {
    const auth = await requireUser(request);
    if ('response' in auth) return auth.response;

    const result = await ProjectModel.delete(params.id, getAuditActor(auth.user));
    
    if (result.success) {
      return NextResponse.json({ success: true });
    } else {
      return NextResponse.json(
        { success: false, error: result.error },
        { status: 400 }
      );
    }
  } catch (error: any) {
    return NextResponse.json(
      { success: false, error: error.message },
      { status: 500 }
    );
  }
}
