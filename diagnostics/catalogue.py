from diagnostics.observe import observe, rejected
from markets.collect import collect,identifier
from collections import Counter




def families(items):
    result={}
    for listing,source in items:result.setdefault(source,[]).append(identifier(listing))
    return result


observe('Count cross-posts separately from independent material', [families([('a','source'),('b','source'),('c','other')])], [{'source': ['a', 'b'], 'other': ['c']}])


def additions(channel,search):
    known=set(channel)
    return [s for s in dict.fromkeys(search) if s not in known]


observe('Reconcile search hits with channel inventory', [additions(['a','c'],['c','b','b','a','d']),additions([],[])], [['b', 'd'], []])


def next_action(allowed,checked,found):
    if not allowed:return 'hold'
    if found:return 'index'
    return 'review alternatives' if checked else 'inspect'


observe('Separate a missing transcript from a missing permission', [next_action(False,False,False),next_action(True,False,False),next_action(True,True,False),next_action(True,True,True)], ['hold', 'inspect', 'review alternatives', 'index'])


def batch(ids,lookup):
    good,bad={},[]
    for key in dict.fromkeys(ids):
        try:good[identifier(key)]=lookup(key)
        except LookupError:bad.append(key)
    return list(good),bad


observe('Recover a partial collection without repeating completed IDs', [batch(['a','b','c','b'],{'a':1,'c':2}.__getitem__)], [[['a', 'c'], ['b']]])
