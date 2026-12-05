from .evidence import register


def remaining(records,reviews,folder,pinned):
    if len(set(records))!=len(records) or not set(reviews)<=set(records):
        raise ValueError('Unexpected or duplicate review ID')
    items=[(k,v['name'] if v else None) for k,v in pinned.items()]
    if register(folder,items)!=pinned:
        raise ValueError('Evidence changed')
    for sources in reviews.values():
        if not sources or any(not pinned.get(key) for key in sources):
            raise ValueError('Unresolved source')
    return [key for key in records if key not in reviews]
