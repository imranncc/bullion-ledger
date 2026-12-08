from diagnostics.observe import observe, rejected
from markets.vintage import definitions,changes




def between(left,right):
    return [d for d in ('1962-01','1976-07','2025-06') if left<d<=right]


observe('Distinguish an observed transition from its effective month', [between('1961-12','1977-01'),between('2025-06','2025-09')], [['1962-01', '1976-07'], []])


def segments(months):
    from itertools import groupby
    return [list(g) for _,g in groupby(months,definitions)]


observe('Partition observations into comparable reference regimes', [segments(['2025-04','2025-05','2025-06'])], [[['2025-04', '2025-05'], ['2025-06']]])


def affected(before,after):
    return [name for name,a,b in zip(['gold','silver'],definitions(before),definitions(after)) if a!=b]


observe('Identify which metal changed definition', [affected('1976-06','1976-07'),affected('2025-05','2025-06'),affected('2025-06','2025-07')], [['silver'], ['gold'], []])
