from diagnostics.observe import observe, rejected
from markets.replay import replay




def sample(data):
    return [(data[k]['start'],data[k]['observations'],len(data[k]['events'])) for k in ('narrow','wide','later')]


observe('Compare reset counts while changing only one input', [sample(replay())], [[['2025-05', 3, 1], ['2025-05', 3, 0], ['2025-06', 2, 0]]])


def coincident(data,band):
    breaks={item[0] for item in data['definitions']}
    return sorted(breaks&{row[0] for row in data[band]['events']})


observe('Identify a reference change coinciding with a reset', [coincident(replay(),'narrow'),coincident(replay(),'wide')], [['2025-06'], []])
