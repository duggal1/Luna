"""Shared bounded input contracts. No browser access happens during validation."""
import json
import math

MAX_REQUEST_BYTES = 1 << 20
MAX_REPLY_BYTES = 24 << 20
DEFAULT_DEADLINE_MS = 60_000
MAX_STEPS = 40
STEPS = ("open", "go", "click", "fill", "press", "wait", "read", "back", "forward", "refresh", "scroll", "table", "expect")


def parse(raw):
    def unique(pairs):
        result = {}
        for key, value in pairs:
            if key in result:
                raise ValueError("Duplicate JSON member: " + key)
            result[key] = value
        return result

    def invalid(value):
        raise ValueError("Non-finite JSON number")

    def finite(value):
        number = float(value)
        if not math.isfinite(number):
            raise ValueError("Non-finite JSON number")
        return number

    try:
        return json.loads(raw, object_pairs_hook=unique, parse_constant=invalid, parse_float=finite)
    except RecursionError:
        raise ValueError("JSON nesting too deep") from None


def records(stream):
    """Drain oversized records without allocating the entire record."""
    while True:
        raw = stream.readline(MAX_REQUEST_BYTES + 1)
        if not raw:
            return
        if len(raw) > MAX_REQUEST_BYTES:
            while raw and not raw.endswith(b"\n"):
                raw = stream.readline(MAX_REQUEST_BYTES + 1)
            yield None
        else:
            yield raw


def is_type(value, kind):
    return {
        "object": lambda: isinstance(value, dict),
        "array": lambda: isinstance(value, list),
        "string": lambda: isinstance(value, str),
        "boolean": lambda: type(value) is bool,
        "integer": lambda: type(value) is int,
        "number": lambda: type(value) is int or (type(value) is float and math.isfinite(value)),
    }[kind]()


def validate(value, schema, path="arguments"):
    if "anyOf" in schema:
        for choice in schema["anyOf"]:
            try:
                validate(value, choice, path)
                return
            except ValueError:
                pass
        raise ValueError(path + " does not match any permitted shape")
    kinds = schema.get("type", [])
    kinds = [kinds] if isinstance(kinds, str) else kinds
    if kinds and not any(is_type(value, kind) for kind in kinds):
        raise ValueError(path + " has the wrong type")
    if "enum" in schema and value not in schema["enum"]:
        raise ValueError(path + " is not an allowed value")
    if isinstance(value, dict):
        for key in schema.get("required", []):
            if key not in value:
                raise ValueError(path + "." + key + " is required")
        properties = schema.get("properties", {})
        for key, item in value.items():
            child = properties.get(key, schema.get("additionalProperties", {}))
            if isinstance(child, dict):
                validate(item, child, path + "." + key)
            elif child is False:
                raise ValueError(path + "." + key + " is unknown")
    if isinstance(value, list):
        if not schema.get("minItems", 0) <= len(value) <= schema.get("maxItems", MAX_REQUEST_BYTES):
            raise ValueError(path + " has an invalid item count")
        for index, item in enumerate(value):
            validate(item, schema.get("items", {}), f"{path}[{index}]")
    if type(value) in (int, float):
        if not math.isfinite(value) or value < schema.get("minimum", -math.inf) or value > schema.get("maximum", math.inf):
            raise ValueError(path + " is outside the permitted range")


def nonempty(value):
    return isinstance(value, str) and bool(value.strip())


def locator(value):
    return nonempty(value) or (isinstance(value, dict) and
        (all(nonempty(value.get(key)) for key in ("role", "name")) or
         any(nonempty(value.get(key)) for key in ("css", "text"))))


def read_target(value):
    return nonempty(value) and (value in ("page", "text", "outline", "url", "title") or
        any(value.startswith(prefix) and value[len(prefix):].strip() for prefix in ("css:", "find:", "§")))


def workflow(args):
    """Validate the entire workflow before dispatching even its first step."""
    steps = args.get("steps")
    if not isinstance(steps, list) or not 1 <= len(steps) <= MAX_STEPS:
        raise ValueError("run requires 1–40 steps")
    budget = args.get("deadlineMs", DEFAULT_DEADLINE_MS)
    if type(budget) is not int or not 1 <= budget <= 300_000:
        raise ValueError("deadlineMs must be 1..300000")
    for index, step in enumerate(steps):
        def require(condition, message):
            if not condition:
                raise ValueError(f"step {index}: {message}")

        require(isinstance(step, dict), "expected object")
        verbs = [key for key in STEPS if key in step]
        require(len(verbs) == 1, "exactly one operation is required")
        verb = verbs[0]
        value = step[verb]
        extra = {"page", "timeout"} | {
            "fill": {"submit"}, "read": {"match", "chars", "max_lines"},
            "table": {"limit"},
        }.get(verb, set())
        require(not (set(step) - {verb} - extra), "unknown step properties")
        if "page" in step:
            require(nonempty(step["page"]), "invalid page")
        if "timeout" in step:
            timeout = step["timeout"]
            require(type(timeout) in (int, float) and 0 < timeout <= 300, "invalid timeout")
        if verb in ("open", "go", "press"):
            require(nonempty(value), "expected nonempty string")
        elif verb == "click":
            require(locator(value), "invalid locator")
        elif verb == "fill":
            require(isinstance(value, dict) and bool(value) and all(nonempty(k) and type(v) in (str, bool) for k, v in value.items()), "invalid fields")
            require(type(step.get("submit", False)) is bool, "invalid submit flag")
            require(not step.get("submit") or isinstance(list(value.values())[-1], str), "submit requires a final text field")
        elif verb in ("back", "forward", "refresh"):
            require(value is True, "expected true")
        elif verb == "scroll":
            require(locator(value) or type(value) in (int, float), "invalid scroll target")
        elif verb == "wait":
            require(nonempty(value) or (isinstance(value, dict) and bool(value) and
                not set(value) - {"text", "url", "role", "name", "gone"} and
                all(type(v) is bool if k == "gone" else nonempty(v) for k, v in value.items()) and
                any(k in value for k in ("text", "url", "role", "name"))), "invalid wait condition")
        elif verb == "table":
            require(isinstance(value, str) and len(value) <= 256, "invalid table name")
            limit = step.get("limit", 10)
            require(type(limit) is int and 1 <= limit <= 25, "invalid table row limit")
        elif verb == "read":
            require(read_target(value), "invalid read target")
            if "match" in step:
                import re
                require(isinstance(step["match"], str) and len(step["match"]) <= 4096, "invalid pattern")
                try:
                    re.compile(step["match"])
                except re.error:
                    require(False, "invalid regular expression")
            for key in ("chars", "max_lines"):
                if key in step:
                    require(type(step[key]) is int and 1 <= step[key] <= 100_000, "invalid read limit")
        elif verb == "expect":
            require(isinstance(value, dict) and set(value) == {"read", "equals"} and
                read_target(value["read"]) and isinstance(value["equals"], str), "invalid assertion")
    return budget
