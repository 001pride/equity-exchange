Fastify's setErrorHandler must be registered before app.register() calls for route plugins, since plugins snapshot the parent's error handler at registration time (encapsulation model). Registering it after caused all EXSError throws inside orderRoutes/instrumentRoutes to silently fall through to Fastify's default serializer, producing wrong status codes. Fixed by moving setErrorHandler to the top of app.ts, before plugin registration

Read routes intermittently showing 2-4s response times (instruments/:symbol, portfolio/positions) — cause not yet diagnosed. Candidates: DB connection pool warmup per-request, missing indexes, Docker/Windows Postgres networking. Revisit before load testing or demo



registering second account
{
    "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VySWQiOiI1MDYxMTk1MC00ZTMyLTQ5ZDYtYWFmMy0wNzg2MzJjMDYzZmQiLCJhY2NvdW50SWQiOiIwNmM3YTU4ZC03ZjQxLTRkMzYtYjFkZi1lYTEwMDc3YTg4ZGEiLCJpYXQiOjE3ODYwNTA4NDEsImV4cCI6MTc4NjA1MTc0MX0.7he8XsXb06oGNBrUySSsJUd9VaCPAJ31X6DhjkEASWo",
    "userId": "50611950-4e32-49d6-aaf3-078632c063fd",
    "accountId": "06c7a58d-7f41-4d36-b1df-ea10077a88da"
}

login second account

eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VySWQiOiI1MDYxMTk1MC00ZTMyLTQ5ZDYtYWFmMy0wNzg2MzJjMDYzZmQiLCJhY2NvdW50SWQiOiIwNmM3YTU4ZC03ZjQxLTRkMzYtYjFkZi1lYTEwMDc3YTg4ZGEiLCJpYXQiOjE3ODYxMDk3MTksImV4cCI6MTc4NjExMDYxOX0.8m6CMhk4roMZanS3wKwjh-YE4j46LFn7OAOltKHwwjs
