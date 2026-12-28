"""Read-only Hermes observer for the Nooken island visitor."""

import hashlib
import json
import os
import re
import tempfile
import time
import uuid
from pathlib import Path
from threading import Lock

from plugins.plugin_storage import plugin_data_dir

EVENT_FILE = re.compile(r"[0-9]{20}-[0-9a-f]{32}\.json\Z")
MAX_EVENTS = 96
_clock = Lock()
_last_created = 0


def _preview(output):
    if not isinstance(output, str) or not output:
        return ""
    try:
        from agent.redact import redact_for_egress

        redacted = redact_for_egress(output, urls=True)
    except (ImportError, TypeError, ValueError):
        return ""
    return " ".join(redacted.split())[:148]


def _identity(value):
    return hashlib.sha256(value.encode()).hexdigest() if isinstance(value, str) and value else ""


def _session(fields):
    return fields.get("session_id") or fields.get("session_key")


def _publish(kind, session, **detail):
    session = _identity(session)
    if not session:
        return
    global _last_created
    with _clock:
        created = _last_created = max(time.time_ns(), _last_created + 1)
    event = {
        "version": 1,
        "kind": kind,
        "session": session,
        "time": created / 1_000_000_000,
        **detail,
    }

    # Each event becomes visible only after the writer has closed the complete file.
    # Independent Hermes workers can publish without sharing a mutable file.
    pending = None
    try:
        directory = plugin_data_dir("nooken") / "events"
        directory.mkdir(mode=0o700, exist_ok=True)
        name = f"{created:020d}-{uuid.uuid4().hex}.json"
        with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=directory,
                                         prefix=".event-", delete=False) as stream:
            pending = Path(stream.name)
            json.dump(event, stream, ensure_ascii=False)
        os.replace(pending, directory / name)
        pending = None
        events = sorted(path for path in directory.iterdir() if EVENT_FILE.fullmatch(path.name))
        for old in events[:-MAX_EVENTS]:
            old.unlink(missing_ok=True)
    except OSError:
        # A missing or unwritable Nooken feed does not affect the Hermes turn.
        pass
    finally:
        if pending:
            try:
                pending.unlink(missing_ok=True)
            except OSError:
                pass


def _reply(**fields):
    response = fields.get("assistant_response")
    preview = _preview(response)
    if not preview:
        return
    # Like the island's other visitors, a question at the end of a reply
    # asks for attention. Publish just the cue and the redacted excerpt.
    last = response.strip().rsplit("\n", 1)[-1].strip()
    question = len(last) >= 3 and not last.startswith((">", "`")) and last.endswith(("?", "？"))
    _publish("reply", _session(fields), preview=preview, question=question)


def _ended(**fields):
    kind = "ended"
    if fields.get("interrupted"):
        kind = "interrupted"
    elif fields.get("failed") or fields.get("turn_exit_reason") == "exception":
        kind = "failed"
    _publish(kind, _session(fields))


def _prompt(kind, fields, key):
    prompt = _identity(fields.get(key))
    _publish(kind, _session(fields), request=prompt)


def _child(kind, fields):
    # The stop hook always supplies the session ID, even on Hermes versions
    # where it doesn't carry the separate delegation ID.
    child = _identity(fields.get("child_session_id"))
    if child:
        _publish(kind, fields.get("parent_session_id"), child=child)


def register(ctx):
    ctx.register_hook("pre_llm_call", lambda **fields: _publish("started", _session(fields)))
    ctx.register_hook("pre_api_request", lambda **fields: _publish("thinking", _session(fields)))
    ctx.register_hook("post_llm_call", _reply)
    ctx.register_hook("pre_tool_call", lambda **fields: _publish("tool_started", _session(fields)))
    ctx.register_hook("post_tool_call", lambda **fields: _publish("tool", _session(fields)))
    ctx.register_hook("on_session_end", _ended)
    ctx.register_hook("on_human_input_request", lambda **fields: _prompt("waiting", fields, "request_id"))
    ctx.register_hook("on_human_input_resolved", lambda **fields: _prompt("resumed", fields, "request_id"))
    ctx.register_hook("on_session_prompt", lambda **fields: _prompt("waiting", fields, "prompt_id"))
    ctx.register_hook("on_session_prompt_settled", lambda **fields: _prompt("resumed", fields, "prompt_id"))
    ctx.register_hook("subagent_start", lambda **fields: _child("child_started", fields))
    ctx.register_hook("subagent_stop", lambda **fields: _child("child_finished", fields))
