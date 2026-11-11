export function offer(parsedSale:number, parsedBuy:number, parsedQuantity:number, parsedFees:number, ownedSwapOz:number) {
  const swapValid = [parsedSale, parsedBuy, parsedQuantity, parsedFees].every(Number.isFinite) && parsedSale > 0 && parsedBuy > 0 && parsedQuantity > 0 && parsedFees >= 0;
  const proceeds = swapValid ? parsedSale * parsedQuantity - parsedFees : null;
  const receivedOz = proceeds != null && proceeds > 0 ? proceeds / parsedBuy : null;
  const swappingBeyondHolding = swapValid && parsedQuantity > ownedSwapOz;
  return { swapValid, proceeds, receivedOz, swappingBeyondHolding };
}
