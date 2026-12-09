def report(inventory,screened,notes,claims):
    ids=set(inventory)
    if not set(notes)<=set(screened)<=ids or not set(claims)<=ids:
        raise ValueError('Inconsistent coverage')
    all_claims=[value for values in claims.values() for value in values]
    if any(v not in ('open','checked','unresolved') for v in all_claims):
        raise ValueError('Unknown review state')
    return dict(items=len(ids),screened=len(set(screened)),notes=len(set(notes)),
                pending_notes=len(ids-set(notes)),claims=len(all_claims),
                open_claims=sum(v!='checked' for v in all_claims))
