"""Reproduce the inclusive monthly reset method on validated USD pairs."""
from fractions import Fraction


def events(rows, lower, upper):
    if not 0 < lower < 10 < upper < 100:
        raise ValueError('Expected a band around ten percent')
    basis = None
    for row in rows:
        gold, silver = (Fraction(str(row[key])) for key in ('gold_usd','silver_usd'))
        if min(gold,silver) <= 0:
            raise ValueError('Invalid pair')
        if basis is None:
            basis = gold,silver
            continue
        gold_weight = 9*gold/basis[0]
        silver_weight = silver/basis[1]
        share = 100*silver_weight/(silver_weight+gold_weight)
        if share <= lower or share >= upper:
            yield row['month'],float(share)
            basis = gold,silver
