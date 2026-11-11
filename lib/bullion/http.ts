import { getChatGPTUser } from '../../app/chatgpt-auth';
export async function requireApiUser() {
  const user=await getChatGPTUser();
  if(!user) throw new Response(JSON.stringify({error:'Sign in to access your portfolio.'}),{status:401,headers:{'Content-Type':'application/json'}});
  return user;
}
export function checkOrigin(request:Request) {
  const origin=request.headers.get('origin');
  if(origin && origin!==new URL(request.url).origin) throw new Response(JSON.stringify({error:'Cross-origin writes are not allowed.'}),{status:403,headers:{'Content-Type':'application/json'}});
}
export function apiError(error:unknown) {
  if(error instanceof Response) return error;
  return Response.json({error:'Unable to complete the request. Please try again.'},{status:500});
}
export async function smallJson(request:Request) {
  const text=await request.text();
  if(text.length>200000) throw new Response(JSON.stringify({error:'Request is too large.'}),{status:413,headers:{'Content-Type':'application/json'}});
  try {return JSON.parse(text);} catch {throw new Response(JSON.stringify({error:'Invalid JSON.'}),{status:400,headers:{'Content-Type':'application/json'}});}
}
