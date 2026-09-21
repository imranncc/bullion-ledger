import { requireApiUser, checkOrigin, apiError } from '../../../lib/bullion/http';
import { getMarket } from '../../../lib/bullion/store';
export async function GET() {try {await requireApiUser();return Response.json(await getMarket(),{headers:{'Cache-Control':'no-store'}});}catch(e){return apiError(e);}}
export async function POST(request:Request) {try{checkOrigin(request);await requireApiUser();return Response.json(await getMarket(true),{headers:{'Cache-Control':'no-store'}});}catch(e){return apiError(e);}}
