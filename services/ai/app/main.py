"""
MetroMate AI Service — FastAPI Application
==========================================
Provides a /chat endpoint that wraps an LLM (Gemini / OpenAI-compatible)
with tool calling against the MetroMate Go backend.

Environment variables (see .env.example):
  AI_API_KEY       — Gemini or OpenAI key; if absent, fallback mode is used
  AI_BACKEND_URL   — Go backend base URL (default: http://localhost:8080)
  AI_MODEL         — LLM model name (default: gemini-2.0-flash-exp)
  AI_PROVIDER      — 'gemini' or 'openai' (default: gemini)
  PORT             — port to listen on (default: 8090)
"""

from __future__ import annotations

import json
import logging
import os
import re
import time
import uuid
from typing import Any

import httpx
from fastapi import FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from pydantic import BaseModel, Field, field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

from .prompts import FALLBACK_INTRO, NO_DATA_MESSAGE, SYSTEM_PROMPT, TOOL_ERROR_MESSAGE
from .tools import TOOL_DEFINITIONS, TOOL_FUNCTIONS

# ---------------------------------------------------------------------------
# Logging
# ---------------------------------------------------------------------------
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger("metromate.ai")

# ---------------------------------------------------------------------------
# Settings
# ---------------------------------------------------------------------------


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    ai_api_key: str = ""
    ai_backend_url: str = "http://localhost:8080"
    ai_model: str = "gemini-2.0-flash-exp"
    ai_provider: str = "gemini"  # 'gemini' | 'openai'
    port: int = 8090
    max_response_chars: int = 4000
    tool_call_max_rounds: int = 5
    allowed_origins: str = "http://localhost:3000,http://localhost:8080"

    @property
    def has_api_key(self) -> bool:
        return bool(self.ai_api_key.strip())

    @property
    def cors_origins(self) -> list[str]:
        return [o.strip() for o in self.allowed_origins.split(",") if o.strip()]


settings = Settings()

# ---------------------------------------------------------------------------
# FastAPI app
# ---------------------------------------------------------------------------

app = FastAPI(
    title="MetroMate AI Service",
    version="1.0.0",
    description="AI assistant for Delhi Metro powered by MetroMate",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ---------------------------------------------------------------------------
# Request / Response models
# ---------------------------------------------------------------------------


class Message(BaseModel):
    role: str = Field(..., pattern=r"^(user|assistant|system)$")
    content: str

    @field_validator("content")
    @classmethod
    def content_not_empty(cls, v: str) -> str:
        if not v.strip():
            raise ValueError("content must not be blank")
        return v[:8000]  # hard cap per message


class ChatRequest(BaseModel):
    messages: list[Message] = Field(..., min_length=1, max_length=50)
    session_id: str = Field(default_factory=lambda: str(uuid.uuid4()))


class ChatResponse(BaseModel):
    reply: str
    session_id: str
    tool_calls_made: list[str] = []
    fallback_mode: bool = False
    latency_ms: int = 0


# ---------------------------------------------------------------------------
# Health endpoint
# ---------------------------------------------------------------------------


@app.get("/health")
async def health() -> dict[str, Any]:
    backend_ok = await _ping_backend()
    return {
        "status": "ok",
        "ai_mode": "llm" if settings.has_api_key else "fallback",
        "provider": settings.ai_provider,
        "model": settings.ai_model if settings.has_api_key else "none",
        "backend_reachable": backend_ok,
    }


async def _ping_backend() -> bool:
    try:
        async with httpx.AsyncClient(timeout=3.0) as client:
            resp = await client.get(f"{settings.ai_backend_url}/health")
            return resp.status_code < 500
    except Exception:
        return False


# ---------------------------------------------------------------------------
# Main chat endpoint
# ---------------------------------------------------------------------------


@app.post("/chat", response_model=ChatResponse)
async def chat(req: ChatRequest) -> ChatResponse:
    t0 = time.perf_counter()
    tool_calls_made: list[str] = []

    if settings.has_api_key:
        reply = await _llm_chat(req.messages, tool_calls_made)
        fallback = False
    else:
        reply = await _fallback_chat(req.messages, tool_calls_made)
        fallback = True

    # Enforce response size limit
    if len(reply) > settings.max_response_chars:
        reply = reply[: settings.max_response_chars] + "\n\n*(Response truncated for length.)*"

    return ChatResponse(
        reply=reply,
        session_id=req.session_id,
        tool_calls_made=tool_calls_made,
        fallback_mode=fallback,
        latency_ms=int((time.perf_counter() - t0) * 1000),
    )


# ---------------------------------------------------------------------------
# LLM path (Gemini / OpenAI-compatible)
# ---------------------------------------------------------------------------


async def _llm_chat(messages: list[Message], tool_calls_made: list[str]) -> str:
    """Send messages to the configured LLM provider with tool calling."""
    if settings.ai_provider == "gemini":
        return await _gemini_chat(messages, tool_calls_made)
    return await _openai_chat(messages, tool_calls_made)


# --- Gemini ---

async def _gemini_chat(messages: list[Message], tool_calls_made: list[str]) -> str:
    """Call the Gemini API with function calling."""
    base = "https://generativelanguage.googleapis.com/v1beta"
    url = f"{base}/models/{settings.ai_model}:generateContent?key={settings.ai_api_key}"

    # Build Gemini content format
    contents = []
    for m in messages:
        role = "model" if m.role == "assistant" else "user"
        contents.append({"role": role, "parts": [{"text": m.content}]})

    # Convert OpenAI-style tool defs to Gemini function declarations
    function_declarations = [
        {
            "name": td["function"]["name"],
            "description": td["function"]["description"],
            "parameters": td["function"]["parameters"],
        }
        for td in TOOL_DEFINITIONS
    ]

    payload: dict[str, Any] = {
        "system_instruction": {"parts": [{"text": SYSTEM_PROMPT}]},
        "contents": contents,
        "tools": [{"function_declarations": function_declarations}],
        "tool_config": {"function_calling_config": {"mode": "AUTO"}},
        "generation_config": {
            "temperature": 0.2,
            "max_output_tokens": 1024,
        },
    }

    for _round in range(settings.tool_call_max_rounds):
        async with httpx.AsyncClient(timeout=30.0) as client:
            resp = await client.post(url, json=payload)

        if resp.status_code != 200:
            logger.error("Gemini API error %s: %s", resp.status_code, resp.text[:500])
            raise HTTPException(502, f"AI provider error: {resp.status_code}")

        data = resp.json()
        candidate = data.get("candidates", [{}])[0]
        content_obj = candidate.get("content", {})
        parts = content_obj.get("parts", [])

        # Collect function calls
        fn_calls = [p["functionCall"] for p in parts if "functionCall" in p]
        text_parts = [p.get("text", "") for p in parts if "text" in p]

        if not fn_calls:
            # No more tool calls — return text
            return "\n".join(text_parts).strip() or "I'm sorry, I couldn't generate a response."

        # Execute tool calls and append results
        tool_responses = []
        for fc in fn_calls:
            tool_name = fc["name"]
            tool_args = fc.get("args", {})
            tool_calls_made.append(tool_name)
            logger.info("Calling tool: %s(%s)", tool_name, tool_args)
            result = await _invoke_tool(tool_name, tool_args)
            tool_responses.append({
                "functionResponse": {
                    "name": tool_name,
                    "response": {"content": result},
                }
            })

        # Append model turn and tool results to conversation
        payload["contents"].append({"role": "model", "parts": parts})
        payload["contents"].append({"role": "user", "parts": tool_responses})

    return "I've processed your request but ran into difficulty synthesizing a final answer. Please try rephrasing."


# --- OpenAI-compatible ---

async def _openai_chat(messages: list[Message], tool_calls_made: list[str]) -> str:
    """Call an OpenAI-compatible API with tool calling."""
    url = os.getenv("OPENAI_BASE_URL", "https://api.openai.com/v1") + "/chat/completions"
    headers = {"Authorization": f"Bearer {settings.ai_api_key}"}

    oai_messages = [{"role": "system", "content": SYSTEM_PROMPT}]
    oai_messages += [{"role": m.role, "content": m.content} for m in messages]

    payload: dict[str, Any] = {
        "model": settings.ai_model,
        "messages": oai_messages,
        "tools": TOOL_DEFINITIONS,
        "tool_choice": "auto",
        "temperature": 0.2,
        "max_tokens": 1024,
    }

    for _round in range(settings.tool_call_max_rounds):
        async with httpx.AsyncClient(timeout=30.0) as client:
            resp = await client.post(url, json=payload, headers=headers)

        if resp.status_code != 200:
            logger.error("OpenAI API error %s: %s", resp.status_code, resp.text[:500])
            raise HTTPException(502, f"AI provider error: {resp.status_code}")

        data = resp.json()
        choice = data["choices"][0]
        message = choice["message"]
        finish_reason = choice.get("finish_reason", "")

        payload["messages"].append(message)

        if finish_reason != "tool_calls" or not message.get("tool_calls"):
            return message.get("content") or "I'm sorry, I couldn't generate a response."

        for tc in message.get("tool_calls", []):
            fn = tc["function"]
            tool_name = fn["name"]
            tool_calls_made.append(tool_name)
            try:
                tool_args = json.loads(fn.get("arguments", "{}"))
            except json.JSONDecodeError:
                tool_args = {}
            logger.info("Calling tool: %s(%s)", tool_name, tool_args)
            result = await _invoke_tool(tool_name, tool_args)
            payload["messages"].append({
                "role": "tool",
                "tool_call_id": tc["id"],
                "content": json.dumps(result),
            })

    return "I've processed your request but ran into difficulty synthesizing a final answer. Please try rephrasing."


# ---------------------------------------------------------------------------
# Fallback mode (no API key)
# ---------------------------------------------------------------------------


async def _fallback_chat(messages: list[Message], tool_calls_made: list[str]) -> str:
    """
    Deterministic fallback: parse the last user message, call relevant tools
    directly, and return structured data without an LLM.
    """
    last_user = next(
        (m.content for m in reversed(messages) if m.role == "user"),
        "",
    )
    text = last_user.lower()

    # Introductory greeting
    if re.search(r"\b(hi|hello|hey|namaste)\b", text):
        return FALLBACK_INTRO

    # Journey planning intent
    journey_match = re.search(
        r"(?:from|go from|travel from|get from)\s+(.+?)\s+to\s+(.+?)(?:\s+by|$|\?)",
        text,
        re.IGNORECASE,
    )
    if journey_match:
        origin_q = journey_match.group(1).strip()
        dest_q = journey_match.group(2).strip()
        origin_res = await _invoke_tool("search_stations", {"query": origin_q})
        dest_res = await _invoke_tool("search_stations", {"query": dest_q})
        tool_calls_made.extend(["search_stations", "search_stations"])

        origin_stations = origin_res.get("stations", [])
        dest_stations = dest_res.get("stations", [])

        if not origin_stations:
            return NO_DATA_MESSAGE.format(query=origin_q)
        if not dest_stations:
            return NO_DATA_MESSAGE.format(query=dest_q)

        from_id = origin_stations[0].get("id") or origin_stations[0].get("station_id", "")
        to_id = dest_stations[0].get("id") or dest_stations[0].get("station_id", "")
        journey = await _invoke_tool(
            "plan_journey", {"from_id": from_id, "to_id": to_id, "preference": "fastest"}
        )
        tool_calls_made.append("plan_journey")

        if "error" in journey:
            return f"❌ Could not plan journey: {journey['error']}"

        return _format_journey(journey, origin_stations[0], dest_stations[0])

    # Station search
    station_match = re.search(
        r"(?:station|metro|stop).*?(?:called|named|at|near|of|is)?\s+([A-Za-z\s]+?)(?:\s+station)?(?:\?|$)",
        last_user,
        re.IGNORECASE,
    )
    if station_match:
        query = station_match.group(1).strip()
        result = await _invoke_tool("search_stations", {"query": query})
        tool_calls_made.append("search_stations")
        return _format_station_list(result, query)

    # Crowd / status
    if re.search(r"\b(crowd|crowded|busy|congestion|rush)\b", text):
        words = last_user.split()
        query = " ".join(w for w in words if len(w) > 3)[:30]
        result = await _invoke_tool("search_stations", {"query": query})
        tool_calls_made.append("search_stations")
        stations = result.get("stations", [])
        if stations:
            sid = stations[0].get("id") or stations[0].get("station_id", "")
            crowd = await _invoke_tool("get_crowd_status", {"station_id": sid})
            tool_calls_made.append("get_crowd_status")
            return _format_crowd(crowd, stations[0])
        return "Please specify a station name to check crowd status."

    # Generic search
    words = [w for w in last_user.split() if len(w) > 3]
    if words:
        query = " ".join(words[:4])
        result = await _invoke_tool("search_stations", {"query": query})
        tool_calls_made.append("search_stations")
        if result.get("stations"):
            return _format_station_list(result, query)

    return (
        "I'm MetroMate Assistant operating in offline mode.\n\n"
        "You can ask me things like:\n"
        "- *How do I get from Rajiv Chowk to Hauz Khas?*\n"
        "- *Tell me about Kashmere Gate station*\n"
        "- *Is Central Secretariat crowded?*\n\n"
        "*(Tip: Set AI_API_KEY in your .env to enable the full AI assistant.)*"
    )


# ---------------------------------------------------------------------------
# Tool invocation
# ---------------------------------------------------------------------------


async def _invoke_tool(name: str, args: dict[str, Any]) -> dict[str, Any]:
    """Dispatch a tool call to the appropriate function."""
    fn = TOOL_FUNCTIONS.get(name)
    if fn is None:
        return {"error": f"Unknown tool: {name}"}
    try:
        return await fn(**args, backend_url=settings.ai_backend_url)
    except TypeError as exc:
        logger.error("Tool %s argument error: %s", name, exc)
        return {"error": f"Invalid arguments for tool {name}: {exc}"}
    except Exception as exc:
        logger.exception("Tool %s unexpected error", name)
        return {"error": str(exc)}


# ---------------------------------------------------------------------------
# Formatting helpers (fallback mode)
# ---------------------------------------------------------------------------


def _format_station_list(result: dict[str, Any], query: str) -> str:
    stations = result.get("stations", [])
    if not stations:
        return NO_DATA_MESSAGE.format(query=query)
    lines = [f"**Stations matching '{query}':**\n"]
    for s in stations[:5]:
        name = s.get("official_name") or s.get("name", "Unknown")
        lines_served = ", ".join(s.get("lines", [])) or "N/A"
        zone = s.get("zone", "?")
        lines.append(f"- **{name}** — Zone {zone}, Lines: {lines_served}")
    return "\n".join(lines)


def _format_journey(journey: dict[str, Any], origin: dict, dest: dict) -> str:
    origin_name = origin.get("official_name") or origin.get("name", "Origin")
    dest_name = dest.get("official_name") or dest.get("name", "Destination")
    steps = journey.get("steps", [])
    total_time = journey.get("estimated_minutes", "?")
    fare = journey.get("fare_inr", "?")
    interchanges = journey.get("interchanges", 0)

    parts = [
        f"**Journey: {origin_name} → {dest_name}**\n",
        f"⏱ Estimated time: **{total_time} minutes** *(estimated)*",
        f"💰 Approximate fare: **₹{fare}** *(estimated)*",
        f"🔄 Interchanges: **{interchanges}**\n",
    ]

    if steps:
        parts.append("**Route Steps:**")
        for i, step in enumerate(steps, 1):
            line = step.get("line", "")
            direction = step.get("direction", "")
            board = step.get("board_at", "")
            alight = step.get("alight_at", "")
            stops = step.get("stops", "?")
            parts.append(f"{i}. Take **{line} Line** towards {direction}")
            if board:
                parts.append(f"   Board at: {board}")
            if alight:
                parts.append(f"   Alight at: {alight} ({stops} stops)")

    parts.append("\n> *(Data label: **estimated** — verify fares at DMRC ticket counters)*")
    return "\n".join(parts)


def _format_crowd(crowd: dict[str, Any], station: dict[str, Any]) -> str:
    name = station.get("official_name") or station.get("name", "Station")
    if "error" in crowd:
        return f"Could not retrieve crowd status for {name}: {crowd['error']}"

    level = crowd.get("level", crowd.get("crowd_level", "unknown"))
    label = crowd.get("data_label", "community")
    report_count = crowd.get("report_count", "?")
    updated = crowd.get("updated_at", "recently")

    emoji_map = {"low": "🟢", "moderate": "🟡", "high": "🔴", "unknown": "⚪"}
    emoji = emoji_map.get(str(level).lower(), "⚪")

    return (
        f"**Crowd Status — {name}**\n\n"
        f"{emoji} Level: **{level}**\n"
        f"📊 Based on {report_count} community reports\n"
        f"🕐 Last updated: {updated}\n\n"
        f"> *(Data label: **{label}** — community-submitted, may not reflect current conditions)*"
    )


# ---------------------------------------------------------------------------
# Error handlers
# ---------------------------------------------------------------------------


@app.exception_handler(HTTPException)
async def http_exception_handler(request: Request, exc: HTTPException) -> JSONResponse:
    return JSONResponse(
        status_code=exc.status_code,
        content={"error": exc.detail, "status_code": exc.status_code},
    )


@app.exception_handler(Exception)
async def generic_exception_handler(request: Request, exc: Exception) -> JSONResponse:
    logger.exception("Unhandled exception in %s", request.url.path)
    return JSONResponse(
        status_code=500,
        content={"error": "Internal server error", "status_code": 500},
    )
