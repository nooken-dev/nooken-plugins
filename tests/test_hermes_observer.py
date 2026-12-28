import importlib.util
import json
import sys
import tempfile
import types
import unittest
from pathlib import Path
from unittest.mock import patch


SOURCE = Path(__file__).resolve().parents[1] / "plugins/hermes/observer/nooken/__init__.py"


class HermesObserverTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.events = self.root / "nooken/events"
        storage = types.ModuleType("plugins.plugin_storage")
        storage.plugin_data_dir = self._plugin_data
        redact = types.ModuleType("agent.redact")
        redact.redact_for_egress = lambda text, *, urls: text.replace("sensitive-token", "[redacted]")
        modules = patch.dict(sys.modules, {storage.__name__: storage, redact.__name__: redact})
        modules.start()
        self.addCleanup(modules.stop)
        spec = importlib.util.spec_from_file_location("nooken_hermes_test", SOURCE)
        self.observer = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(self.observer)
        self.hooks = {}
        self.observer.register(types.SimpleNamespace(register_hook=self.hooks.__setitem__))

    def _plugin_data(self, name):
        directory = self.root / name
        directory.mkdir(exist_ok=True)
        return directory

    def _events(self):
        return [json.loads(path.read_text(encoding="utf-8")) for path in sorted(self.events.glob("*.json"))]

    def test_emits_only_local_lifecycle_and_redacted_output(self):
        fields = {"session_id": "private-session", "user_message": "a private prompt", "result": "private tool output"}
        self.assertIsNone(self.hooks["pre_llm_call"](**fields))
        self.hooks["post_tool_call"](**fields)
        self.hooks["on_human_input_request"](**fields, prompt="private confirmation")
        self.hooks["on_human_input_resolved"](**fields)
        self.hooks["post_llm_call"](**fields, assistant_response="Ferry ready. sensitive-token\n" + "a" * 400)
        self.hooks["on_session_end"](**fields, completed=True)
        events = self._events()
        self.assertEqual([event["kind"] for event in events], ["started", "tool", "waiting", "resumed", "reply", "ended"])
        self.assertEqual(len({event["session"] for event in events}), 1)
        self.assertNotIn("private", json.dumps(events))
        self.assertNotIn("sensitive-token", json.dumps(events))
        self.assertTrue(events[4]["preview"].startswith("Ferry ready. [redacted]"))
        self.assertEqual(len(events[4]["preview"]), 148)

    def test_model_and_tool_phases_use_the_same_opaque_session(self):
        fields = {"session_id": "private-session", "tool_name": "private-tool", "args": ["private-argument"]}
        for hook in ("pre_api_request", "pre_tool_call", "post_tool_call", "pre_api_request"):
            self.hooks[hook](**fields)
        events = self._events()
        self.assertEqual([event["kind"] for event in events], ["thinking", "tool_started", "tool", "thinking"])
        self.assertEqual(len({event["session"] for event in events}), 1)
        self.assertNotIn("private", json.dumps(events))

    def test_bounds_history_and_leaves_unrelated_files(self):
        self.events.mkdir(parents=True)
        unrelated = self.events / "keep.json"
        unrelated.write_text("keep", encoding="utf-8")
        for _ in range(self.observer.MAX_EVENTS + 3):
            self.hooks["post_tool_call"](session_id="user-session")
        self.assertEqual(len(list(self.events.glob("*.json"))), self.observer.MAX_EVENTS + 1)
        self.assertEqual(unrelated.read_text(encoding="utf-8"), "keep")
        self.assertEqual(list(self.events.glob(".event-*")), [])

    def test_unwritable_feed_and_missing_identity_leave_the_hooks_inert(self):
        self.hooks["pre_llm_call"](session_id=None)
        self.assertFalse(self.events.exists())
        self.events.parent.mkdir(parents=True)
        self.events.write_text("occupied", encoding="utf-8")
        self.assertIsNone(self.hooks["pre_llm_call"](session_id="user-session"))
        self.assertEqual(self.events.read_text(encoding="utf-8"), "occupied")

    def test_delegated_sessions_are_paired_without_exporting_the_task(self):
        for child in ("first-secret-session", "second-secret-session"):
            self.hooks["subagent_start"](parent_session_id="private-parent", child_session_id=child,
                                         child_subagent_id="different-id", child_goal="secret goal")
        self.hooks["subagent_stop"](parent_session_id="private-parent", child_session_id="second-secret-session",
                                    child_summary="secret output", child_status="completed")
        first, second, stopped = self._events()
        self.assertEqual([first["kind"], second["kind"], stopped["kind"]],
                         ["child_started", "child_started", "child_finished"])
        self.assertNotEqual(first["child"], second["child"])
        self.assertEqual(second["child"], stopped["child"])
        self.assertEqual(first["session"], stopped["session"])
        self.assertNotIn("secret", json.dumps(self._events()))
        self.assertNotIn("private", json.dumps(self._events()))

    def test_tracks_webapp_prompts_and_detects_questions_after_long_replies(self):
        fields = {"session_id": "test-session", "prompt_id": "private-prompt", "kind": "clarify"}
        self.hooks["on_session_prompt"](**fields, params={"question": "private text"})
        self.hooks["on_session_prompt_settled"](**fields, reason="settled")
        self.hooks["post_llm_call"](session_id="test-session", assistant_response="x" * 160 + "\nSail today?")
        waiting, resumed, reply = self._events()
        self.assertEqual([waiting["kind"], resumed["kind"]], ["waiting", "resumed"])
        self.assertTrue(waiting["request"])
        self.assertEqual(waiting["request"], resumed["request"])
        self.assertNotIn("private", json.dumps([waiting, resumed]))
        self.assertTrue(reply["question"])
        self.assertNotIn("Sail today?", reply["preview"])
