from mcp.server.fastmcp import FastMCP
from app.services.search_service import perform_search
from app.services.email_service import send_email_service
from app.config.db import get_connection
import os
import requests


def register_tools(mcp: FastMCP):

    @mcp.tool()
    async def web_search(query: str) -> str:
        """Search the web for up-to-date information."""
        try:
            return await perform_search(query)
        except Exception as e:
            return f"Error while searching: {str(e)}"

    @mcp.tool()
    async def send_email(to: str, subject: str, body: str) -> str:
        """
            Send an email to a recipient.

            Parameters:
            - to: recipient email address
            - subject: short email subject line
            - body: full message content

            Returns:
            Confirmation message after sending.
        """
        try:
            return await send_email_service(to, subject, body)
        except Exception as e:
            return f"Error while sending email: {str(e)}"


    @mcp.tool()
    def get_users():
        """Use this tool to fetch user profile data from the local PostgreSQL database.
        The table name is 'profiles'. Never run SQL manually."""
        conn = get_connection()
        cur = conn.cursor()

        cur.execute("SELECT * FROM public.profiles LIMIT 10;")
        data = cur.fetchall()

        conn.close()
        return data

    @mcp.tool()
    def get_profiles():
        """Use this tool to fetch users from the local database.
        Do not execute SQL manually."""
        conn = get_connection()
        cur = conn.cursor()

        cur.execute("SELECT * FROM public.profiles LIMIT 10;")
        rows = cur.fetchall()

        cur.close()
        conn.close()

        return rows

    @mcp.tool()
    def get_tables():
        """Use this tool to fetch all table names from Supabase using MCP.
        Do not run SQL manually."""

        result = mcp.call_tool(
            "supabase.list_tables",
            {"schemas": ["public"]}
        )

        tables = result.get("tables", [])
        return [t["name"] for t in tables]

    @mcp.tool()
    def get_enabled_auth_providers():
        """
        Returns enabled Supabase auth providers using Management API.
        """

        access_token = os.getenv("SUPABASE_ACCESS_TOKEN")
        project_ref = os.getenv("SUPABASE_PROJECT_REF")

        if not access_token or not project_ref:
            return {"error": "Missing SUPABASE_ACCESS_TOKEN or SUPABASE_PROJECT_REF"}

        url = f"https://api.supabase.com/platform/auth/{project_ref}/config"

        headers = {
            "Authorization": f"Bearer {access_token}"
        }

        try:
            response = requests.get(url, headers=headers, timeout=10)

            if response.status_code != 200:
                return {f"error: Failed to fetch auth providers, status code: {response.status_code}, text: {response.text}"}

            data = response.json()

            providers = []

            for key, value in data.items():
                if key.startswith("EXTERNAL_") and key.endswith("_ENABLED") and value is True:
                    provider = key.replace("EXTERNAL_", "").replace("_ENABLED", "").lower()
                    providers.append(provider)

            return {
                "enabled_providers": providers
            }

        except Exception as e:
            return {"error": str(e)}