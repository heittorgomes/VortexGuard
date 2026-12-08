import contextlib
import io
import os
import unittest
import json
from pathlib import Path
from tempfile import TemporaryDirectory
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


    def test_official_wind_range_is_not_a_sensor_reading(self):
        data = {"hoje": [notice(aviso="Tempestade", severidade="Amarelo",
                                riscos="Chuva de 20-30 mm/h, ventos intensos (40–60 km/h).")],
                "futuro": []}
        record, = monitor.active_notices(data, MUNICIPALITY, NOW)
        self.assertEqual(record["faixa_vento_kmh"], [40, 60])
        self.assertEqual(record["aviso"], "Tempestade")
        self.assertNotIn(MUNICIPALITY, str(record))
        self.assertIsNone(monitor._wind_range("Chuva de 20 a 30 mm/h."))

    def test_private_file_distinguishes_unavailable_from_clear(self):
        with TemporaryDirectory() as d:
            dest = Path(d) / "private" / "inmet" / "latest.json"
            with patch.object(monitor, "_private_path", return_value=dest), \
                 patch.dict(os.environ, {"VORTEXGUARD_INMET_IBGE": MUNICIPALITY}, clear=True), \
                 patch.object(monitor, "fetch_index", side_effect=[
                     {"hoje": [], "futuro": []}, OSError(MUNICIPALITY)
                 ]), contextlib.redirect_stdout(io.StringIO()) as output:
                self.assertEqual(monitor.main(["--registro-local"]), 0)
                self.assertEqual(json.loads(dest.read_text())["estado"], "sem_avisos_ativos_na_fonte")
                self.assertEqual(monitor.main(["--registro-local"]), 1)
                result = json.loads(dest.read_text())
                self.assertEqual(result["estado"], "nao_verificado")
                self.assertNotIn("avisos", result)
                self.assertNotIn(MUNICIPALITY, dest.read_text() + output.getvalue())

    def test_ci_cannot_write_private_file(self):
        with patch.dict(os.environ, {"GITHUB_ACTIONS": "true"}), \
             patch.object(monitor, "fetch_index") as fetch, \
             patch.object(monitor, "_save_private") as save, contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(monitor.main(["--registro-local"]), 2)
            fetch.assert_not_called()
            save.assert_not_called()


if __name__ == "__main__":
    unittest.main()
