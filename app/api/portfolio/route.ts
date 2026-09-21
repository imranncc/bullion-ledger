import { requireApiUser, checkOrigin, apiError, smallJson } from '../../../lib/bullion/http';
import { readPortfolio, savePortfolio } from '../../../lib/bullion/store';
import { validatePortfolio } from '../../../lib/bullion/engine';
export async function GET() {
  try { const user=await requireApiUser(); return Response.json(await readPortfolio(user.userId),{headers:{'Cache-Control':'no-store'}}); } catch(e){return apiError(e);}
}
export async function PUT(request:Request) {
  try {
    checkOrigin(request); const user=await requireApiUser(); const body=await smallJson(request);
    if(!body || typeof body!=='object' || Array.isArray(body)) return Response.json({error:'Invalid portfolio request.'},{status:400});
    let portfolio;
    try {portfolio=validatePortfolio(body.portfolio);} catch(e){return Response.json({error:e instanceof Error?e.message:'Invalid portfolio.'},{status:400});}
    if(!Number.isInteger(body.revision)||body.revision<0) return Response.json({error:'Invalid revision.'},{status:400});
    if(!await savePortfolio(user.userId,portfolio,body.revision)) return Response.json({error:'Your portfolio changed in another window. Reload before saving.'},{status:409});
    return Response.json(await readPortfolio(user.userId));
  } catch(e) {return apiError(e);}
}
