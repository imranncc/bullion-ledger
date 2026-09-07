import type {Portfolio,Quote,Holding} from '../lib/bullion/types.ts';
export const stamp = '2026-11-15T17:00:00.000Z';
export const prices:Quote={goldCad:3000,silverCad:30,goldAt:stamp,silverAt:stamp,fetchedAt:stamp,source:'Synthetic'};
export const bar:Holding={id:'a',name:'Fictional half ounce',metal:'gold',quantity:2,fineOzPerUnit:.5,costCad:null,acquiredOn:'',notes:''};
export const coin:Holding={...bar,id:'b',name:'Sample round',metal:'silver',quantity:10,fineOzPerUnit:1};
export const book:Portfolio={holdings:[bar],rules:{enabled:true,targetSilverPct:10,lowerSilverPct:7.5,upperSilverPct:12.5,minimumTradeCad:250,reviewDay:15}};
export function rejection(task:()=>unknown){
  try {task();return 'accepted';} catch(error){return error instanceof Error ? error.message : 'error';}
}
