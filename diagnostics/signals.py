from diagnostics.observe import observe, rejected
from markets.directions import consolidate




def sign(label):
    return {'long':1,'short':-1,'buying':1,'selling':-1}.get(label.casefold().strip())


observe('Exclude ambiguous mentions from signed samples', [[sign(k) for k in ['LONG',' gold ','Selling','not long']]], [[1, None, -1, None]])
