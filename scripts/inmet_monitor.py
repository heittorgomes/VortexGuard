"""Check the INMET weather advisory index; never publish a targeted result."""

import json
import os
import re
import sys
import time
from datetime import datetime, timezone
from urllib.error import URLError
from urllib.request import HTTPRedirectHandler, Request, build_opener
from zoneinfo import ZoneInfo

SOURCE_URL = "https://apiprevmet3.inmet.gov.br/avisos/ativos"
BRASILIA = ZoneInfo("America/Sao_Paulo")
IBGE_FORMAT = re.compile(r"[0-9]{7}\Z")
TIME_FORMAT = re.compile(r"[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}\Z")
MAX_BYTES = 20 * 1024 * 1024


class SourceError(ValueError):
    """The official source could not be interpreted safely."""


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def _fetch_once():
    request = Request(
        SOURCE_URL,
        headers={
            "Accept": "application/json",
            "User-Agent": "VortexGuard/1 INMET advisory status monitor",
        },
    )
    with build_opener(NoRedirect).open(request, timeout=15) as response:
        if response.headers.get_content_type() != "application/json":
            raise SourceError("unexpected response media type")
        raw = response.read(MAX_BYTES + 1)
    if len(raw) > MAX_BYTES:
        raise SourceError("response exceeds bound")
    return json.loads(raw)


def fetch_index():
    for attempt in range(2):
        try:
            return _fetch_once()
        except OSError:
            if attempt:
                raise
            time.sleep(2)
    raise AssertionError("unreachable")


def _date(value):
    if not isinstance(value, str) or not TIME_FORMAT.fullmatch(value):
        raise SourceError("unrecognized notice time")
    return datetime.strptime(value, "%Y-%m-%d %H:%M").replace(tzinfo=BRASILIA)


def _codes(value):
    if not isinstance(value, str) or not value or len(value) > 100_000:
        raise SourceError("missing or oversized locality codes")
    codes = [code.strip() for code in value.split(",")]
    if any(not IBGE_FORMAT.fullmatch(code) for code in codes):
        raise SourceError("unexpected locality code")
    return frozenset(codes)


def _record(row):
    if not isinstance(row, dict):
        raise SourceError("unexpected notice")
    fields = ("id", "id_aviso", "id_sequencia")
    if any(type(row.get(key)) is not int or row[key] < 1 for key in fields):
        raise SourceError("invalid notice identifier or revision")
    if type(row.get("encerrado")) is not bool:
        raise SourceError("unknown closure state")
    start, end = _date(row.get("inicio")), _date(row.get("fim"))
    if start >= end:
        raise SourceError("invalid notice window")
    codes = _codes(row.get("geocodes")) if not row["encerrado"] else frozenset()
    return (row["id_sequencia"], row["id"], start, end, row["encerrado"], codes)


def active_notice_ids(data, municipality, now):
    """Return logical IDs in memory; never log or publish them."""
    if not isinstance(municipality, str) or not IBGE_FORMAT.fullmatch(municipality):
        raise ValueError("invalid configuration")
    if not isinstance(now, datetime) or now.utcoffset() is None:
        raise ValueError("timezone-aware clock required")
    if not isinstance(data, dict) or not all(
        isinstance(data.get(key), list) for key in ("hoje", "futuro")
    ):
        raise SourceError("unrecognized notice index")
    latest = {}
    for group in ("hoje", "futuro"):
        for row in data[group]:
            record = _record(row)
            existing = latest.get(row["id_aviso"])
            if existing is None or record[0] > existing[0]:
                latest[row["id_aviso"]] = record
            elif record[0] == existing[0] and record != existing:
                raise SourceError("conflicting same-revision notices")
    return tuple(sorted(
        logical_id for logical_id, (_, _, start, end, closed, codes) in latest.items()
        if not closed and start <= now < end and municipality in codes
    ))


def main():
    municipality = os.environ.get("VORTEXGUARD_INMET_IBGE", "")
    if not municipality:
        print("INMET: VERIFICACAO_IGNORADA_SEM_CONFIGURACAO.")
        return 0
    if not IBGE_FORMAT.fullmatch(municipality):
        print("INMET: CONFIGURACAO_INVALIDA.")
        return 2
    try:
        active_notice_ids(fetch_index(), municipality, datetime.now(timezone.utc))
    except (OSError, URLError, TypeError, ValueError):
        print("INMET: FONTE_INDISPONIVEL_OU_INCONSISTENTE.")
        return 1
    # Status only, regardless of whether zero or many advisories matched.
    print("INMET: CONSULTA_CONCLUIDA. NENHUMA_NOTIFICACAO_ENVIADA.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
