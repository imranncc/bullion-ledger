// Process-local sandbox identity. Never use this adapter on a shared host.
export async function getChatGPTUser() { return {userId:'fixture'}; }
