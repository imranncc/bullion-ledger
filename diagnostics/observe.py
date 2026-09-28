import json


def observe(label, values, expected):
    actual = json.loads(json.dumps(values, allow_nan=False))
    if actual != expected:
        raise AssertionError((label, actual, expected))
    print(json.dumps(dict(label=label, values=actual), ensure_ascii=False))


def rejected(action):
    try:
        action()
        return False
    except ValueError:
        return True
