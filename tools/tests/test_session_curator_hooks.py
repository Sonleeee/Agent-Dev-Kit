import json
import os
from pathlib import Path
import shutil
import sqlite3
import subprocess
import sys
import tempfile
import unittest
from contextlib import closing


KIT_ROOT = Path(__file__).resolve().parents[2]


class SessionCuratorHooksTest(unittest.TestCase):
    def setUp(self):
        workspace = tempfile.TemporaryDirectory()
        self.addCleanup(workspace.cleanup)
        self.workspace = Path(workspace.name)
        self.kit = self.workspace / ".agents"
        self.database = self.workspace / "evolution.db"
        shutil.copytree(KIT_ROOT / "tools" / "curator", self.kit / "tools" / "curator")
        shutil.copytree(KIT_ROOT / "tools" / "evolution", self.kit / "tools" / "evolution")
        shutil.copy(KIT_ROOT / "tools" / "session_curator.py", self.kit / "tools")
        shutil.copytree(KIT_ROOT / "schemas", self.kit / "schemas")

    def invoke(self, payload):
        run = subprocess.run(
            [sys.executable, str(self.kit / "tools" / "session_curator.py"), "--hook"],
            input=json.dumps(payload),
            text=True,
            capture_output=True,
            cwd=self.workspace,
            env={**os.environ, "ADK_EVOLUTION_DB": str(self.database)},
            check=True,
            timeout=10,
        )
        self.assertEqual(run.stderr, "")
        return run.stdout.strip()

    def test_antigravity_initializes_database_and_returns_stop_response(self):
        transcript = self.workspace / "conversation-123" / ".system_generated" / "logs" / "transcript.jsonl"
        transcript.parent.mkdir(parents=True)
        transcript.write_text(json.dumps({
            "type": "USER_INPUT", "source": "USER_EXPLICIT", "content": "Antigravity prompt",
        }), encoding="utf-8")
        self.assertEqual(json.loads(self.invoke({
            "hookEventName": "Stop", "transcriptPath": str(transcript),
        })), {"decision": "allow"})
        with closing(sqlite3.connect(self.database)) as conn:
            self.assertEqual(conn.execute("SELECT total_turns, user_intent FROM sessions").fetchall(),
                             [(1, "Antigravity prompt")])
        self.assertTrue((self.kit / "runtime" / "latest-handoff.md").is_file())
        self.assertFalse((self.kit / ".agents").exists())

    def test_codex_reads_rollout_without_counting_injected_context_or_duplicating_sessions(self):
        transcript = self.workspace / "rollout.jsonl"
        context = {"type": "message", "role": "user", "content": [{"text": "Injected context"}],
                   "internal_chat_message_metadata_passthrough": {"content_item_kinds": ["agents_md.instructions"]}}
        user = {"type": "message", "role": "user", "content": [{"type": "input_text", "text": "Codex prompt"}]}
        shell = {"type": "function_call", "name": "exec_command", "arguments": '{"cmd": "git status"}'}
        transcript.write_text("\n".join(
            json.dumps({"type": "response_item", "payload": event}) for event in (context, user, shell)
        ), encoding="utf-8")
        payload = {"hook_event_name": "Stop", "session_id": "test-codex-session", "transcript_path": str(transcript)}
        self.assertEqual(self.invoke(payload), "")
        self.assertEqual(self.invoke(payload), "")
        with closing(sqlite3.connect(self.database)) as conn:
            self.assertEqual(conn.execute("SELECT id, total_turns, user_intent FROM sessions").fetchall(),
                             [("sess_conv_codex_test-codex-session", 1, "Codex prompt")])
        journal = (self.kit / "runtime" / "session-journal.md").read_text(encoding="utf-8")
        self.assertEqual(journal.count("## Session `sess_conv_codex_test-codex-session`"), 1)
        handoff = (self.kit / "runtime" / "latest-handoff.md").read_text(encoding="utf-8")
        self.assertIn("git status", handoff)

    def test_codex_with_no_transcript_skips_curation(self):
        self.assertEqual(self.invoke({
            "hook_event_name": "Stop", "session_id": "test-codex-session", "transcript_path": None,
        }), "")
        self.assertFalse(self.database.exists())
