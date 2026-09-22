import { checkOrigin, apiError } from '../../../lib/bullion/http';
import { runCheck, readCheck } from '../../../lib/bullion/store';
export async function POST(request:Request) {try{checkOrigin(request);return Response.json(await runCheck(),{headers:{'Cache-Control':'no-store'}});}catch(e){return apiError(e);}}

export async function GET(){try{return Response.json(await readCheck(),{headers:{'Cache-Control':'no-store'}});}catch(e){return apiError(e);}}
