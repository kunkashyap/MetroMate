"""
Tool implementations for the MetroMate AI Service.
Each function makes HTTP calls to the Go backend API.
"""

import logging
from typing import Any

import httpx

logger = logging.getLogger(__name__)

# ---------------------------------------------------------------------------
# Shared HTTP client helper
# ---------------------------------------------------------------------------

def _make_client(backend_url: str, timeout: float = 10.0) -> httpx.AsyncClient:
    """Create a configured async HTTP client for the Go backend."""
    return httpx.AsyncClient(
        base_url=backend_url.rstrip("/"),
        timeout=timeout,
        headers={"Content-Type": "application/json", "Accept": "application/json"},
    )


# ---------------------------------------------------------------------------
# Tool: search_stations
# ---------------------------------------------------------------------------

async def search_stations(query: str, backend_url: str) -> dict[str, Any]:
    """
    Search for Delhi Metro stations by name or keyword.

    Args:
        query:       Station name, partial name, or nearby landmark.
        backend_url: Base URL of the MetroMate Go API.

    Returns:
        dict with 'stations' list or 'error' key.
    """
    if not query or len(query.strip()) < 2:
        return {"error": "Query must be at least 2 characters", "stations": []}

    try:
        async with _make_client(backend_url) as client:
            resp = await client.get(
                "/api/v1/stations/search",
                params={"q": query.strip()},
            )
            resp.raise_for_status()
            data = resp.json()
            stations_list = data.get("data", [])
            return {
                "stations": stations_list,
                "total": len(stations_list) if isinstance(stations_list, list) else 0,
                "query": query,
            }
    except httpx.HTTPStatusError as exc:
        logger.warning("search_stations HTTP error: %s", exc)
        return {"error": f"Backend returned {exc.response.status_code}", "stations": []}
    except httpx.RequestError as exc:
        logger.error("search_stations request error: %s", exc)
        return {"error": "Could not reach MetroMate backend", "stations": []}


# ---------------------------------------------------------------------------
# Tool: get_station_details
# ---------------------------------------------------------------------------

async def get_station_details(station_id: str, backend_url: str) -> dict[str, Any]:
    """
    Get full details for a specific station including lines, facilities, and exits.

    Args:
        station_id:  UUID or slug of the station.
        backend_url: Base URL of the MetroMate Go API.

    Returns:
        dict with station details or 'error' key.
    """
    if not station_id:
        return {"error": "station_id is required"}

    try:
        async with _make_client(backend_url) as client:
            resp = await client.get(f"/api/v1/stations/{station_id}")
            resp.raise_for_status()
            data = resp.json()
            return data.get("data", data)
    except httpx.HTTPStatusError as exc:
        if exc.response.status_code == 404:
            return {"error": f"Station '{station_id}' not found"}
        logger.warning("get_station_details HTTP error: %s", exc)
        return {"error": f"Backend returned {exc.response.status_code}"}
    except httpx.RequestError as exc:
        logger.error("get_station_details request error: %s", exc)
        return {"error": "Could not reach MetroMate backend"}


# ---------------------------------------------------------------------------
# Tool: plan_journey
# ---------------------------------------------------------------------------

async def plan_journey(
    from_id: str,
    to_id: str,
    preference: str,
    backend_url: str,
) -> dict[str, Any]:
    """
    Plan a journey between two stations.

    Args:
        from_id:     UUID or slug of the origin station.
        to_id:       UUID or slug of the destination station.
        preference:  Routing preference — 'fastest', 'fewest_interchanges', or 'cheapest'.
        backend_url: Base URL of the MetroMate Go API.

    Returns:
        dict with journey plan or 'error' key.
    """
    valid_prefs = {"fastest", "fewest_interchanges", "cheapest"}
    if preference not in valid_prefs:
        preference = "fastest"

    if not from_id or not to_id:
        return {"error": "Both from_id and to_id are required"}

    if from_id == to_id:
        return {"error": "Origin and destination cannot be the same station"}

    try:
        async with _make_client(backend_url, timeout=15.0) as client:
            resp = await client.post(
                "/api/v1/journeys/plan",
                json={
                    "from_station_id": from_id,
                    "to_station_id": to_id,
                    "preference": preference,
                },
            )
            resp.raise_for_status()
            data = resp.json()
            return data.get("data", data)
    except httpx.HTTPStatusError as exc:
        if exc.response.status_code == 404:
            return {"error": "One or both stations not found"}
        if exc.response.status_code == 422:
            return {"error": "Invalid station IDs or preference"}
        logger.warning("plan_journey HTTP error: %s", exc)
        return {"error": f"Backend returned {exc.response.status_code}"}
    except httpx.RequestError as exc:
        logger.error("plan_journey request error: %s", exc)
        return {"error": "Could not reach MetroMate backend"}


# ---------------------------------------------------------------------------
# Tool: get_station_reports
# ---------------------------------------------------------------------------

async def get_station_reports(station_id: str, backend_url: str) -> dict[str, Any]:
    """
    Retrieve community-submitted reports for a station (crowd, delays, issues).

    Args:
        station_id:  UUID or slug of the station.
        backend_url: Base URL of the MetroMate Go API.

    Returns:
        dict with 'reports' list or 'error' key.
    """
    if not station_id:
        return {"error": "station_id is required"}

    try:
        async with _make_client(backend_url) as client:
            resp = await client.get(
                f"/api/v1/stations/{station_id}/reports",
                params={"limit": 10, "status": "active"},
            )
            resp.raise_for_status()
            data = resp.json()
            return {
                "station_id": station_id,
                "reports": data.get("data", data.get("reports", [])),
                "data_label": "community",
                "note": "Reports are community-submitted and may not reflect current conditions.",
            }
    except httpx.HTTPStatusError as exc:
        if exc.response.status_code == 404:
            return {"error": f"Station '{station_id}' not found", "reports": []}
        logger.warning("get_station_reports HTTP error: %s", exc)
        return {"error": f"Backend returned {exc.response.status_code}", "reports": []}
    except httpx.RequestError as exc:
        logger.error("get_station_reports request error: %s", exc)
        return {"error": "Could not reach MetroMate backend", "reports": []}


# ---------------------------------------------------------------------------
# Tool: get_crowd_status
# ---------------------------------------------------------------------------

async def get_crowd_status(station_id: str, backend_url: str) -> dict[str, Any]:
    """
    Get the current crowd/congestion level at a station.

    Args:
        station_id:  UUID or slug of the station.
        backend_url: Base URL of the MetroMate Go API.

    Returns:
        dict with crowd status or 'error' key.
    """
    if not station_id:
        return {"error": "station_id is required"}

    try:
        async with _make_client(backend_url) as client:
            resp = await client.get(f"/api/v1/stations/{station_id}/crowd")
            resp.raise_for_status()
            data = resp.json()
            result = data.get("data", data)
            result["data_label"] = result.get("data_label", "community")
            result["note"] = (
                "Crowd status is based on community reports and historical patterns. "
                "It may not reflect real-time conditions."
            )
            return result
    except httpx.HTTPStatusError as exc:
        if exc.response.status_code == 404:
            return {"error": f"Station '{station_id}' not found"}
        logger.warning("get_crowd_status HTTP error: %s", exc)
        return {"error": f"Backend returned {exc.response.status_code}"}
    except httpx.RequestError as exc:
        logger.error("get_crowd_status request error: %s", exc)
        return {"error": "Could not reach MetroMate backend"}


# ---------------------------------------------------------------------------
# Tool: get_exit_information
# ---------------------------------------------------------------------------

async def get_exit_information(station_id: str, backend_url: str) -> dict[str, Any]:
    """
    Get exit/gate information for a station including nearby landmarks.

    Args:
        station_id:  UUID or slug of the station.
        backend_url: Base URL of the MetroMate Go API.

    Returns:
        dict with 'exits' list or 'error' key.
    """
    if not station_id:
        return {"error": "station_id is required"}

    try:
        async with _make_client(backend_url) as client:
            resp = await client.get(f"/api/v1/stations/{station_id}/exits")
            resp.raise_for_status()
            data = resp.json()
            return {
                "station_id": station_id,
                "exits": data.get("data", data.get("exits", [])),
                "data_label": "demo",
                "note": "Exit coordinates are approximate. Verify on-site before navigation.",
            }
    except httpx.HTTPStatusError as exc:
        if exc.response.status_code == 404:
            return {"error": f"Station '{station_id}' not found", "exits": []}
        logger.warning("get_exit_information HTTP error: %s", exc)
        return {"error": f"Backend returned {exc.response.status_code}", "exits": []}
    except httpx.RequestError as exc:
        logger.error("get_exit_information request error: %s", exc)
        return {"error": "Could not reach MetroMate backend", "exits": []}


# ---------------------------------------------------------------------------
# Tool registry (for LLM tool definitions)
# ---------------------------------------------------------------------------

TOOL_DEFINITIONS = [
    {
        "type": "function",
        "function": {
            "name": "search_stations",
            "description": (
                "Search for Delhi Metro stations by name or partial name. "
                "Call this whenever the user mentions a station name to get its ID "
                "before calling other tools."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "query": {
                        "type": "string",
                        "description": "Station name, partial name, or nearby landmark (min 2 chars)",
                    }
                },
                "required": ["query"],
            },
        },
    },
    {
        "type": "function",
        "function": {
            "name": "get_station_details",
            "description": (
                "Get complete details for a specific station: lines served, "
                "facilities (lifts, toilets, parking), interchange info, and coordinates."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "station_id": {
                        "type": "string",
                        "description": "Station UUID or slug obtained from search_stations",
                    }
                },
                "required": ["station_id"],
            },
        },
    },
    {
        "type": "function",
        "function": {
            "name": "plan_journey",
            "description": (
                "Plan a metro journey between two stations. Returns route steps, "
                "total distance, estimated travel time, and fare."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "from_id": {
                        "type": "string",
                        "description": "Origin station UUID or slug",
                    },
                    "to_id": {
                        "type": "string",
                        "description": "Destination station UUID or slug",
                    },
                    "preference": {
                        "type": "string",
                        "enum": ["fastest", "fewest_interchanges", "cheapest"],
                        "description": "Routing preference (default: fastest)",
                    },
                },
                "required": ["from_id", "to_id", "preference"],
            },
        },
    },
    {
        "type": "function",
        "function": {
            "name": "get_station_reports",
            "description": (
                "Retrieve recent community-submitted reports about a station: "
                "delays, crowd, cleanliness, safety, or other issues."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "station_id": {
                        "type": "string",
                        "description": "Station UUID or slug",
                    }
                },
                "required": ["station_id"],
            },
        },
    },
    {
        "type": "function",
        "function": {
            "name": "get_crowd_status",
            "description": (
                "Get the current crowd/congestion level at a station based on "
                "community reports and historical patterns."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "station_id": {
                        "type": "string",
                        "description": "Station UUID or slug",
                    }
                },
                "required": ["station_id"],
            },
        },
    },
    {
        "type": "function",
        "function": {
            "name": "get_exit_information",
            "description": (
                "Get exit gate information for a station including gate labels, "
                "approximate coordinates, and nearby landmarks for each exit."
            ),
            "parameters": {
                "type": "object",
                "properties": {
                    "station_id": {
                        "type": "string",
                        "description": "Station UUID or slug",
                    }
                },
                "required": ["station_id"],
            },
        },
    },
]

# Map tool name → async function (requires backend_url injected at call time)
TOOL_FUNCTIONS = {
    "search_stations": search_stations,
    "get_station_details": get_station_details,
    "plan_journey": plan_journey,
    "get_station_reports": get_station_reports,
    "get_crowd_status": get_crowd_status,
    "get_exit_information": get_exit_information,
}
