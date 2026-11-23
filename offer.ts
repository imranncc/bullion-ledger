export function offer(parsedSale:number, parsedBuy:number, parsedQuantity:number, parsedFees:number, ownedSwapOz:number) {
  const swapValid = [parsedSale, parsedBuy, parsedQuantity, parsedFees].every(Number.isFinite) && Number.isFinite(parsedSale * parsedQuantity) && Number.isFinite((parsedSale * parsedQuantity - parsedFees) / parsedBuy) && parsedSale > 0 && parsedBuy > 0 && parsedQuantity > 0 && parsedFees >= 0;
  const proceeds = swapValid ? parsedSale * parsedQuantity - parsedFees : null;
  const receivedOz = proceeds != null && proceeds > 0 ? proceeds / parsedBuy : null;
  const swappingBeyondHolding = swapValid && parsedQuantity > ownedSwapOz;
  return { swapValid, proceeds, receivedOz, swappingBeyondHolding };
}

export function wholeUnits(proceeds:number|null,ask:number,unitOz:number) {
  if (proceeds===null || !Number.isFinite(proceeds) || proceeds<=0 || !Number.isFinite(ask) || ask<=0 || !Number.isFinite(unitOz) || unitOz<=0) return null;
  const cents=Math.round(proceeds*100), piece=Math.round(ask*unitOz*100);
  if (!Number.isSafeInteger(cents) || !Number.isSafeInteger(piece) || piece<1) return null;
  return {pieces:Math.floor(cents/piece),leftCad:(cents%piece)/100};
}

export function roundTrip(startOz:number,bid:number,ask:number,backBid:number,backAsk:number,fee:number) {
  const forward=offer(bid,ask,startOz,fee,startOz).receivedOz;
  if (forward===null) return null;
  const returned=offer(backBid,backAsk,forward,fee,forward).receivedOz;
  return returned===null ? null : {returned,changeOz:returned-startOz};
}
