import { requireApiUser, checkOrigin, apiError, smallJson } from '../../../lib/bullion/http';
import { markRead } from '../../../lib/bullion/store';
export async function POST(request:Request) {try{checkOrigin(request);const user=await requireApiUser();const body=await smallJson(request);if(!body || typeof body!=='object' || typeof body.id!=='string'||body.id.length>500)return Response.json({error:'Invalid alert.'},{status:400});await markRead(user.userId,body.id);return Response.json({ok:true});}catch(e){return apiError(e);}}
