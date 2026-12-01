#!/usr/bin/env python3
"""Zero-dependency OpenAI-compatible MCP Server (stdio) for Antigravity.

Reads credentials strictly from environment variables (never hardcoded):
  OPENAI_API_KEY       - Bearer API key (required)
  OPENAI_BASE_URL      - API base URL (default: https://xai247.xyz/v1)
  OPENAI_DEFAULT_MODEL - Default chat model (default: gpt-6.1-sol)
  OPENAI_TIMEOUT_SEC   - HTTP request timeout in seconds (default: 90)
"""

from __future__ import annotations

import base64
import json
import os
import sys
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any

SERVER_NAME = "xai247-openai"
SERVER_VERSION = "1.0.0"
DEFAULT_BASE_URL = "https://xai247.xyz/v1"
DEFAULT_MODEL = "gpt-6.1-sol"
USER_AGENT = "antigravity-xai247-mcp/1.0"

TOOLS: list[dict[str, Any]] = [
    {
        "name": "openai_chat",
        "description": (
            "Send a prompt to the configured OpenAI-compatible model (XAI247) "
            "for code review, writing, translation, brainstorming, or second opinions."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "prompt": {
                    "type": "string",
                    "description": "User prompt to send to the model.",
                },
                "system_prompt": {
                    "type": "string",
                    "description": "Optional system instructions.",
                },
                "model": {
                    "type": "string",
                    "description": "Optional model override (defaults to OPENAI_DEFAULT_MODEL).",
                },
                "temperature": {
                    "type": "number",
                    "description": "Sampling temperature (0.0 to 2.0).",
                },
                "max_tokens": {
                    "type": "integer",
                    "description": "Optional maximum completion tokens.",
                },
            },
            "required": ["prompt"],
        },
    },
    {
        "name": "openai_list_models",
        "description": "List available model IDs from the configured OpenAI-compatible endpoint.",
        "inputSchema": {
            "type": "object",
            "properties": {},
        },
    },
    {
        "name": "openai_generate_image",
        "description": (
            "Generate an image via /images/generations if supported by the endpoint. "
            "Optionally saves the image to output_path."
        ),
        "inputSchema": {
            "type": "object",
            "properties": {
                "prompt": {
                    "type": "string",
                    "description": "Image generation prompt.",
                },
                "model": {
                    "type": "string",
                    "description": "Image model ID (default: gpt-image-1).",
                },
                "size": {
                    "type": "string",
                    "description": "Image size such as 1024x1024 (default: 1024x1024).",
                },
                "output_path": {
                    "type": "string",
                    "description": "Optional absolute file path to save the generated PNG.",
                },
            },
            "required": ["prompt"],
        },
    },
]


def _get_config() -> tuple[str, str, str, float]:
    api_key = os.environ.get("OPENAI_API_KEY", "").strip()
    base_url = os.environ.get("OPENAI_BASE_URL", DEFAULT_BASE_URL).strip().rstrip("/")
    default_model = os.environ.get("OPENAI_DEFAULT_MODEL", DEFAULT_MODEL).strip() or DEFAULT_MODEL
    try:
        timeout = float(os.environ.get("OPENAI_TIMEOUT_SEC", "90"))
    except ValueError:
        timeout = 90.0
    return api_key, base_url, default_model, timeout


def _http_json(method: str, path: str, payload: dict[str, Any] | None = None) -> dict[str, Any]:
    api_key, base_url, _, timeout = _get_config()
    if not api_key:
        raise RuntimeError("OPENAI_API_KEY environment variable is not set.")

    url = f"{base_url}/{path.lstrip('/')}"
    headers = {
        "Authorization": f"Bearer {api_key}",
        "Accept": "application/json",
        "User-Agent": USER_AGENT,
    }
    body: bytes | None = None
    if payload is not None:
        headers["Content-Type"] = "application/json"
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")

    req = urllib.request.Request(url=url, data=body, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            raw = resp.read().decode("utf-8", errors="replace")
            return json.loads(raw) if raw.strip() else {}
    except urllib.error.HTTPError as exc:
        err_body = exc.read().decode("utf-8", errors="replace")[:800]
        raise RuntimeError(f"HTTP {exc.code} from {url}: {err_body}") from None
    except urllib.error.URLError as exc:
        raise RuntimeError(f"Network error calling {url}: {exc.reason}") from None


def _handle_openai_chat(args: dict[str, Any]) -> str:
    _, _, default_model, _ = _get_config()
    prompt = str(args.get("prompt", "")).strip()
    if not prompt:
        raise ValueError("Missing required parameter: prompt")

    model = str(args.get("model", "") or default_model).strip()
    messages: list[dict[str, str]] = []
    system_prompt = str(args.get("system_prompt", "") or "").strip()
    if system_prompt:
        messages.append({"role": "system", "content": system_prompt})
    messages.append({"role": "user", "content": prompt})

    payload: dict[str, Any] = {
        "model": model,
        "messages": messages,
    }
    if "temperature" in args and args["temperature"] is not None:
        payload["temperature"] = float(args["temperature"])
    if "max_tokens" in args and args["max_tokens"] is not None:
        payload["max_tokens"] = int(args["max_tokens"])

    data = _http_json("POST", "chat/completions", payload)
    choices = data.get("choices") or []
    if not choices:
        return json.dumps(data, ensure_ascii=False, indent=2)

    msg = choices[0].get("message") or {}
    content = msg.get("content", "")
    if isinstance(content, list):
        content = "\n".join(
            str(part.get("text", "")) for part in content if isinstance(part, dict)
        )

    usage = data.get("usage") or {}
    used_model = data.get("model") or model
    footer_parts = [f"model={used_model}"]
    if "total_tokens" in usage:
        footer_parts.append(f"tokens={usage['total_tokens']}")
    return f"{content}\n\n[{', '.join(footer_parts)}]"


def _handle_openai_list_models(_args: dict[str, Any]) -> str:
    data = _http_json("GET", "models")
    items = data.get("data") or []
    if not isinstance(items, list):
        return json.dumps(data, ensure_ascii=False, indent=2)
    ids = sorted(
        {
            str(item.get("id", ""))
            for item in items
            if isinstance(item, dict) and item.get("id")
        }
    )
    if not ids:
        return "No models returned by endpoint."
    return "Available models:\n" + "\n".join(f"- {mid}" for mid in ids)


def _handle_openai_generate_image(args: dict[str, Any]) -> str:
    prompt = str(args.get("prompt", "")).strip()
    if not prompt:
        raise ValueError("Missing required parameter: prompt")

    payload: dict[str, Any] = {
        "model": str(args.get("model", "") or "gpt-image-1").strip(),
        "prompt": prompt,
        "size": str(args.get("size", "") or "1024x1024").strip(),
        "n": 1,
    }
    data = _http_json("POST", "images/generations", payload)
    items = data.get("data") or []
    if not items or not isinstance(items[0], dict):
        return json.dumps(data, ensure_ascii=False, indent=2)

    first = items[0]
    output_path = str(args.get("output_path", "") or "").strip()
    if output_path:
        target = Path(output_path)
        target.parent.mkdir(parents=True, exist_ok=True)
        if first.get("b64_json"):
            target.write_bytes(base64.b64decode(first["b64_json"]))
            return f"Image saved to {target}"
        if first.get("url"):
            req = urllib.request.Request(first["url"], headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(req, timeout=60) as resp:
                target.write_bytes(resp.read())
            return f"Image downloaded and saved to {target}"

    if first.get("url"):
        return f"Image URL: {first['url']}"
    if first.get("b64_json"):
        return "Image generated (base64 returned). Pass output_path to save it to disk."
    return json.dumps(first, ensure_ascii=False, indent=2)


def _dispatch_tool(name: str, arguments: dict[str, Any]) -> dict[str, Any]:
    try:
        if name == "openai_chat":
            text = _handle_openai_chat(arguments)
        elif name == "openai_list_models":
            text = _handle_openai_list_models(arguments)
        elif name == "openai_generate_image":
            text = _handle_openai_generate_image(arguments)
        else:
            return {
                "content": [{"type": "text", "text": f"Unknown tool: {name}"}],
                "isError": True,
            }
        return {
            "content": [{"type": "text", "text": text}],
            "isError": False,
        }
    except Exception as exc:  # noqa: BLE001
        return {
            "content": [{"type": "text", "text": f"Error: {exc}"}],
            "isError": True,
        }


def _send(message: dict[str, Any]) -> None:
    sys.stdout.write(json.dumps(message, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def _handle_request(req: dict[str, Any]) -> None:
    req_id = req.get("id")
    method = req.get("method", "")
    params = req.get("params") or {}

    # Notifications do not expect a JSON-RPC response.
    if req_id is None:
        return

    if method == "initialize":
        proto = str(params.get("protocolVersion") or "2024-11-05")
        _send(
            {
                "jsonrpc": "2.0",
                "id": req_id,
                "result": {
                    "protocolVersion": proto,
                    "capabilities": {"tools": {}},
                    "serverInfo": {
                        "name": SERVER_NAME,
                        "version": SERVER_VERSION,
                    },
                },
            }
        )
        return

    if method == "ping":
        _send({"jsonrpc": "2.0", "id": req_id, "result": {}})
        return

    if method == "tools/list":
        _send({"jsonrpc": "2.0", "id": req_id, "result": {"tools": TOOLS}})
        return

    if method == "tools/call":
        tool_name = str(params.get("name") or "")
        arguments = params.get("arguments") or {}
        if not isinstance(arguments, dict):
            arguments = {}
        result = _dispatch_tool(tool_name, arguments)
        _send({"jsonrpc": "2.0", "id": req_id, "result": result})
        return

    _send(
        {
            "jsonrpc": "2.0",
            "id": req_id,
            "error": {
                "code": -32601,
                "message": f"Method not found: {method}",
            },
        }
    )


def main() -> None:
    if hasattr(sys.stdin, "reconfigure"):
        sys.stdin.reconfigure(encoding="utf-8", errors="replace")
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", newline="\n")
    if hasattr(sys.stderr, "reconfigure"):
        sys.stderr.reconfigure(encoding="utf-8", errors="replace")

    for raw_line in sys.stdin:
        line = raw_line.strip()
        if not line:
            continue
        try:
            req = json.loads(line)
        except json.JSONDecodeError as exc:
            _send(
                {
                    "jsonrpc": "2.0",
                    "id": None,
                    "error": {"code": -32700, "message": f"Parse error: {exc}"},
                }
            )
            continue
        if isinstance(req, dict):
            _handle_request(req)


if __name__ == "__main__":
    main()
