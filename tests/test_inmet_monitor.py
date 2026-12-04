import contextlib
import io
import os
import unittest
from datetime import datetime, timezone
from unittest.mock import patch

from scripts import inmet_monitor as monitor


MUNICIPALITY = "0000001"  # Synthetic test code; never a real municipality.
NOW = datetime(2026, 7, 2, 1, 0, tzinfo=timezone.utc)


def notice(**edits):
    row = dict(
        id=10, id_aviso=100, id_sequencia=1, encerrado=False,
        inicio="2026-07-01 21:00", fim="2026-07-01 23:00",
        geocodes="0000003, 0000001",
    )
    row.update(edits)
    return row


class InmetMonitorTest(unittest.TestCase):
    def test_exact_code_window_and_duplicate(self):
        open_row = notice()
        result = monitor.active_notice_ids(
            {"hoje": [open_row, notice(id=11,id_aviso=101,geocodes="0000010")],
             "futuro": [dict(open_row), notice(id=12,id_aviso=102,inicio="2026-07-01 22:10")]},
            MUNICIPALITY, NOW,
        )
        self.assertEqual(result, (100,))

    def test_start_inclusive_end_exclusive_after_utc_rollover(self):
        data = {"hoje": [notice()], "futuro": []}
        self.assertEqual(monitor.active_notice_ids(data, MUNICIPALITY, NOW.replace(hour=0)), (100,))
        self.assertEqual(monitor.active_notice_ids(data, MUNICIPALITY, NOW.replace(hour=2)), ())

    def test_closed_revision_suppresses_previous_open_notice(self):
        closed = notice(id=12, id_sequencia=2, encerrado=True, geocodes=None)
        self.assertEqual(monitor.active_notice_ids(
            {"hoje": [notice()], "futuro": [closed]}, MUNICIPALITY, NOW
        ), ())

    def test_conflicting_revision_fails_closed(self):
        with self.assertRaises(monitor.SourceError):
            monitor.active_notice_ids(
                {"hoje": [notice()], "futuro": [notice(geocodes="0000003")]},
                MUNICIPALITY, NOW,
            )

    def test_unknown_schema_or_window_is_not_a_clear_status(self):
        for data in ({"hoje": []}, {"hoje": [notice(fim="n/a")], "futuro": []},
                     {"hoje": [notice(geocodes="ambiguous")], "futuro": []}):
            with self.subTest(data=data), self.assertRaises(ValueError):
                monitor.active_notice_ids(data, MUNICIPALITY, NOW)

    def test_missing_or_invalid_input_never_queries(self):
        for code, expected in (("", 0), ("invalid", 2)):
            with self.subTest(code=code), patch.dict(os.environ, {"VORTEXGUARD_INMET_IBGE": code}), \
                 patch.object(monitor, "fetch_index") as fetch, contextlib.redirect_stdout(io.StringIO()):
                self.assertEqual(monitor.main(), expected)
                fetch.assert_not_called()

    def test_public_output_does_not_distinguish_match(self):
        outputs = []
        for row in (notice(inicio="2020-01-01 00:00", fim="2099-01-01 00:00"),
                    notice(inicio="2020-01-01 00:00", fim="2099-01-01 00:00", geocodes="0000003")):
            with patch.dict(os.environ, {"VORTEXGUARD_INMET_IBGE": MUNICIPALITY}), \
                 patch.object(monitor, "fetch_index", return_value={"hoje": [row], "futuro": []}), \
                 contextlib.redirect_stdout(io.StringIO()) as output:
                self.assertEqual(monitor.main(), 0)
                outputs.append(output.getvalue())
        self.assertEqual(outputs[0], outputs[1])
        self.assertNotIn(MUNICIPALITY, outputs[0])

    def test_one_transient_retry_is_bounded(self):
        with patch.object(monitor, '_fetch_once', side_effect=[OSError(), {'hoje': [], 'futuro': []}]) as fetch, \
             patch.object(monitor.time, 'sleep') as sleep:
            self.assertEqual(monitor.fetch_index(), {'hoje': [], 'futuro': []})
            self.assertEqual(fetch.call_count, 2)
            sleep.assert_called_once_with(2)

    def test_source_error_prints_no_exception_or_private_value(self):
        with patch.dict(os.environ, {"VORTEXGUARD_INMET_IBGE": MUNICIPALITY}), \
             patch.object(monitor, "fetch_index", side_effect=OSError(MUNICIPALITY)), \
             contextlib.redirect_stdout(io.StringIO()) as output:
            self.assertEqual(monitor.main(), 1)
        self.assertNotIn(MUNICIPALITY, output.getvalue())
        self.assertIn("FONTE_INDISPONIVEL", output.getvalue())


if __name__ == "__main__":
    unittest.main()
