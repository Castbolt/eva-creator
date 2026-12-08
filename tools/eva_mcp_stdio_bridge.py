#!/usr/bin/env python3
"""Stdio-to-HTTP JSON-RPC bridge for the optional local Eva Creator MCP server.

Reads newline-delimited JSON-RPC 2.0 messages from stdin, forwards them to
http://127.0.0.1:${EVA_MCP_PORT:-18765}/mcp using Python stdlib only, and
writes JSON-RPC responses to stdout.
"""

from __future__ import annotations

import argparse
import json
import os
import sys
import urllib.error
import urllib.request

DEFAULT_HOST: str = "127.0.0.1"
DEFAULT_PORT: int = 18765
REQUEST_TIMEOUT_SEC: float = 30.0


def _default_port_from_env() -> int:
    raw: str = os.environ.get("EVA_MCP_PORT", str(DEFAULT_PORT)).strip()
    try:
        port: int = int(raw)
        if 1 <= port <= 65535:
            return port
    except ValueError:
        pass
    return DEFAULT_PORT


def _parse_port(value: str) -> int:
    try:
        port: int = int(value)
    except ValueError as exc:
        raise argparse.ArgumentTypeError(f"invalid port: {value!r}") from exc
    if not (1 <= port <= 65535):
        raise argparse.ArgumentTypeError(
            f"port must be between 1 and 65535, got {port}"
        )
    return port


def _build_parser() -> argparse.ArgumentParser:
    parser: argparse.ArgumentParser = argparse.ArgumentParser(
        prog="eva_mcp_stdio_bridge.py",
        description="Stdio-to-HTTP JSON-RPC bridge for the local Eva Creator MCP server.",
    )
    parser.add_argument(
        "--host",
        default=DEFAULT_HOST,
        help="Loopback host for Eva Creator MCP server (default: 127.0.0.1).",
    )
    parser.add_argument(
        "--port",
        type=_parse_port,
        default=_default_port_from_env(),
        help="Port for Eva Creator MCP server (default: $EVA_MCP_PORT or 18765).",
    )
    parser.add_argument(
        "--url",
        default="",
        help="Explicit MCP endpoint URL (overrides --host and --port, e.g. http://127.0.0.1:18765/mcp).",
    )
    return parser


def _resolve_url(argv: list[str]) -> str:
    parser: argparse.ArgumentParser = _build_parser()
    args: argparse.Namespace = parser.parse_args(argv)
    explicit_url: str = str(args.url).strip()
    if explicit_url:
        return explicit_url
    host: str = str(args.host).strip() or DEFAULT_HOST
    port: int = int(args.port)
    return f"http://{host}:{port}/mcp"


def _extract_request_id(raw_line: str) -> object | None:
    try:
        parsed: object = json.loads(raw_line)
    except json.JSONDecodeError:
        return None
    if isinstance(parsed, dict) and "id" in parsed:
        return parsed["id"]
    return None


def _is_valid_jsonrpc_response(raw_text: str) -> bool:
    if not raw_text:
        return False
    try:
        parsed: object = json.loads(raw_text)
    except json.JSONDecodeError:
        return False
    if not isinstance(parsed, dict):
        return False
    if parsed.get("jsonrpc") != "2.0":
        return False
    if "result" in parsed:
        return True
    err_obj: object = parsed.get("error")
    if isinstance(err_obj, dict):
        code: object = err_obj.get("code")
        msg: object = err_obj.get("message")
        if (
            isinstance(code, int)
            and not isinstance(code, bool)
            and isinstance(msg, str)
        ):
            return True
    return False


def _extract_http_error_detail(err_text: str) -> str:
    if not err_text:
        return ""
    try:
        parsed: object = json.loads(err_text)
    except json.JSONDecodeError:
        return err_text[:200]
    if isinstance(parsed, dict):
        err_val: object = parsed.get("error")
        if isinstance(err_val, str) and err_val.strip():
            return err_val.strip()
        msg_val: object = parsed.get("message")
        if isinstance(msg_val, str) and msg_val.strip():
            return msg_val.strip()
    return err_text[:200]


def _write_stdout_line(payload: str) -> None:
    sys.stdout.write(payload.rstrip("\r\n") + "\n")
    sys.stdout.flush()


def _emit_rpc_error(req_id: object | None, message: str) -> None:
    if req_id is not None:
        rpc_err: dict[str, object] = {
            "jsonrpc": "2.0",
            "id": req_id,
            "error": {
                "code": -32000,
                "message": message,
            },
        }
        _write_stdout_line(json.dumps(rpc_err, ensure_ascii=False))
    else:
        sys.stderr.write(f"Eva MCP bridge error: {message}\n")
        sys.stderr.flush()


def _forward_message(url: str, raw_line: str) -> None:
    req_bytes: bytes = raw_line.encode("utf-8")
    req: urllib.request.Request = urllib.request.Request(
        url=url,
        data=req_bytes,
        headers={
            "Content-Type": "application/json; charset=utf-8",
            "Accept": "application/json",
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=REQUEST_TIMEOUT_SEC) as resp:
            status: int = int(resp.status)
            body_bytes: bytes = resp.read()
            if status == 202 or not body_bytes:
                return
            body_text: str = body_bytes.decode("utf-8", errors="replace").strip()
            if body_text:
                _write_stdout_line(body_text)
    except urllib.error.HTTPError as exc:
        err_bytes: bytes = exc.read()
        err_text: str = err_bytes.decode("utf-8", errors="replace").strip()
        if _is_valid_jsonrpc_response(err_text):
            _write_stdout_line(err_text)
            return
        detail: str = _extract_http_error_detail(err_text)
        msg: str = f"Eva Creator MCP HTTP {exc.code}: {exc.reason}"
        if detail:
            msg = f"{msg} ({detail})"
        _emit_rpc_error(_extract_request_id(raw_line), msg)
    except urllib.error.URLError as exc:
        _emit_rpc_error(
            _extract_request_id(raw_line),
            f"Cannot reach Eva Creator MCP at {url}: {exc.reason}",
        )


def main(argv: list[str]) -> int:
    url: str = _resolve_url(argv)
    for line in sys.stdin:
        stripped: str = line.strip()
        if not stripped:
            continue
        _forward_message(url, stripped)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
