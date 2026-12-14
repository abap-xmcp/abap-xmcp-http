# abap-xmcp-http

Package `ZXMCP_HTTP` of **XMCP**, a framework for writing
[Model Context Protocol](https://modelcontextprotocol.io) servers in ABAP
(MCP revision `2026-07-28`).

The HTTP adapter for ABAP Cloud: the HTTP service `ZXMCP` and its handler class
`ZCL_XMCP_HTTP_HANDLER` (`IF_HTTP_SERVICE_EXTENSION`). On-premise it is an alternative
to the SICF handler of `abap-xmcp-icf`.

The server is named by the path behind the service (`/sap/bc/http/sap/zxmcp/<area>/<server>`)
or by the query fields `area` and `server`.

Needs `abap-xmcp-core`.

## Main repository

Overview of all packages and the order of installation:
[abap-xmcp-core](https://github.com/abap-xmcp/abap-xmcp-core).

## Status

Early development; names and interfaces can still change.
No licence has been chosen yet.
