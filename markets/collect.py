"""Plan work only for explicitly authorized local identifiers."""
import re


def identifier(value):
    if not re.fullmatch('[a-zA-Z0-9_-]{1,80}',value):
        raise ValueError('Invalid item identifier')
    return value


def collect(items, existing, lookup):
    results = dict(existing)
    for item in dict.fromkeys(items):
        identifier(item)
        if item not in results:
            results[item] = lookup(item)
    return results


def audio_needed(posts, audio):
    return [identifier(k) for k,p in posts.items() if not p.get('captions') and not p.get('asr') and k not in audio]
