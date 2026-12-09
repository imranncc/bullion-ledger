from diagnostics.observe import observe, rejected
from markets.directions import consolidate




def sign(label):
    return {'long':1,'short':-1,'buying':1,'selling':-1}.get(label.casefold().strip())


observe('Exclude ambiguous mentions from signed samples', [[sign(k) for k in ['LONG',' gold ','Selling','not long']]], [[1, None, -1, None]])


def speakers(rows):
    return {s:list(consolidate([(a,d,v) for t,a,d,v in rows if t==s])) for s in sorted({r[0] for r in rows})}


observe('Keep different speakers separate before grouping signs', [speakers([('a','X','01',1),('b','X','01',-1)])], [{'a': [['X', '01', 1]], 'b': [['X', '01', -1]]}])


def coverage(rows):
    groups=list(consolidate(rows))
    return len(rows),len(groups),sum(x[2] is None for x in groups)


observe('Count excluded dates before reporting direction matches', [coverage([('a','01',1),('a','01',1),('a','01',-1),('a','02',1)])], [[4, 2, 1]])


def conflicts(rows):
    keys={(a,d) for a,d,s in consolidate([r[:3] for r in rows]) if s is None}
    return [cue for a,d,_,cue in rows if (a,d) in keys]


observe('Preserve conflicting cues as reviewable references', [conflicts([('a','01',1,'01:00'),('a','01',-1,'02:00'),('a','02',1,'03:00')])], [['01:00', '02:00']])
