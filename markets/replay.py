from .averages import monthly_pairs
from .bands import BANDS,crossings
from .windows import study
from .vintage import changes
from .returns import compare,path
from .moves import change


def replay():
    days=[('2025-05-15',2000,21),('2025-06-02',2000,24),('2025-06-16',2000,30),('2025-07-14',2000,27)]
    rows=list(monthly_pairs(days))
    months=[row['month'] for row in rows]
    series={k:{r['month']:r[k] for r in rows} for k in ('gold_usd','silver_usd')}
    return dict(synthetic=True,months=months,ratio=rows[1]['gsr'],
        definitions=list(changes(rows)),price_move=change(21,27,'price'),
        paths={k:path(values) for k,values in compare(months,series)},
        narrow=study(rows,months[0],7.5,12.5),wide=study(rows,months[0],5,15),
        later=study(rows,months[1],7.5,12.5),
        bands={f'{hi}/{lo}':list(crossings(rows,hi,lo)) for hi,lo in BANDS})
