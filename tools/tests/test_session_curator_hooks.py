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
        test_root = Path(workspace.name)
        self.workspace = test_root / "application"
        self.workspace.mkdir()
        self.kit = test_root / "global-kit"
        self.database = test_root / "evolution.db"
        self.runtime = self.workspace / ".agents" / "runtime"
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
            cwd=self.kit,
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
        payload = {
            "hookEventName": "Stop", "transcriptPath": str(transcript), "workspacePaths": [str(self.workspace)],
        }
        self.assertEqual(json.loads(self.invoke(payload)), {"decision": "allow"})
        with closing(sqlite3.connect(self.database)) as conn, conn:
            conn.execute("INSERT INTO graph_nodes (id, node_type, name) VALUES ('other-file', 'file', 'other/app.py')")
        self.assertEqual(json.loads(self.invoke(payload)), {"decision": "allow"})
        with closing(sqlite3.connect(self.database)) as conn:
            self.assertEqual(conn.execute("SELECT project, total_turns, user_intent FROM sessions").fetchall(),
                             [("application", 1, "Antigravity prompt")])
            self.assertIsNotNone(conn.execute("SELECT id FROM graph_nodes WHERE id = 'other-file'").fetchone())
        self.assertTrue((self.runtime / "latest-handoff.md").is_file())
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
        subprocess.run(["git", "init", "-q", str(self.workspace)], check=True, capture_output=True)
        subdir = self.workspace / "src"
        subdir.mkdir()
        payload = {
            "hook_event_name": "Stop", "session_id": "test-codex-session",
            "transcript_path": str(transcript), "cwd": str(subdir),
        }
        self.assertEqual(self.invoke(payload), "")
        self.assertEqual(self.invoke(payload), "")
        with closing(sqlite3.connect(self.database)) as conn:
            self.assertEqual(conn.execute("SELECT id, total_turns, user_intent FROM sessions").fetchall(),
                             [("sess_conv_codex_test-codex-session", 1, "Codex prompt")])
        journal = (self.runtime / "session-journal.md").read_text(encoding="utf-8")
        self.assertEqual(journal.count("## Session `sess_conv_codex_test-codex-session`"), 1)
        handoff = (self.runtime / "latest-handoff.md").read_text(encoding="utf-8")
        self.assertIn("git status", handoff)
        self.assertFalse((subdir / ".agents").exists())
        self.assertFalse((self.kit / ".agents").exists())

    def test_codex_with_no_transcript_skips_curation(self):
        self.assertEqual(self.invoke({
            "hook_event_name": "Stop", "session_id": "test-codex-session", "transcript_path": None,
        }), "")
        self.assertFalse(self.database.exists())

    def test_antigravity_without_a_workspace_skips_curation(self):
        transcript = self.workspace / "transcript.jsonl"
        transcript.write_text(json.dumps({
            "type": "USER_INPUT", "source": "USER_EXPLICIT", "content": "No workspace",
        }), encoding="utf-8")
        self.assertEqual(json.loads(self.invoke({
            "hookEventName": "Stop", "transcriptPath": str(transcript), "cwd": "", "workspacePaths": [],
        })), {"decision": "allow"})
        self.assertFalse(self.database.exists())
        self.assertFalse((self.kit / ".agents").exists())
