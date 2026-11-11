import { checkOrigin, apiError, smallJson } from '../../../../lib/bullion/http';
import { acknowledgeAlerts } from '../../../../lib/bullion/store';

export async function POST(request:Request) {
  try {
    checkOrigin(request);
    const body:unknown=await smallJson(request);
    if(!body || typeof body!=='object' || Array.isArray(body) || !('ids' in body) ||
      !Array.isArray(body.ids) || body.ids.length>50 ||
      body.ids.some(id=>typeof id!=='string' || id.trim().length===0 || id.length>500)) {
      return Response.json({error:'Provide an ids array with at most 50 non-empty alert IDs.'},{status:400});
    }
    const ids=[...new Set(body.ids as string[])];
    return Response.json({ok:true,acknowledgedIds:await acknowledgeAlerts(ids)},{headers:{'Cache-Control':'no-store'}});
  } catch(e) {return apiError(e);}
}
