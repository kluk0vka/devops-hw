import logging
from time import perf_counter

from fastapi import FastAPI, HTTPException, Response
from opentelemetry import trace
from opentelemetry.exporter.otlp.proto.http._log_exporter import OTLPLogExporter
from opentelemetry.exporter.otlp.proto.http.trace_exporter import OTLPSpanExporter
from opentelemetry.sdk._logs import LoggerProvider, LoggingHandler
from opentelemetry.sdk._logs.export import BatchLogRecordProcessor
from opentelemetry.sdk.resources import Resource
from opentelemetry.sdk.trace import TracerProvider
from opentelemetry.sdk.trace.export import BatchSpanProcessor
from prometheus_client import CONTENT_TYPE_LATEST, Counter, Histogram, generate_latest

resource = Resource.create({"service.name": "cats-api"})
provider = TracerProvider(resource=resource)
provider.add_span_processor(BatchSpanProcessor(
    OTLPSpanExporter(endpoint="http://jaeger:4318/v1/traces")
))
tracer = provider.get_tracer("cats")

logs = LoggerProvider(resource=resource)
logs.add_log_record_processor(BatchLogRecordProcessor(
    OTLPLogExporter(endpoint="http://loki:3100/otlp/v1/logs")
))
logger = logging.getLogger("cats")
logger.setLevel(logging.INFO)
logger.addHandler(LoggingHandler(logger_provider=logs))

requests = Counter("cats_requests", "HTTP requests", ["route", "status"])
latency = Histogram("cats_duration_seconds", "Response time", ["route"],
                    buckets=(.0005, .001, .002, .005, .01, .025, .05, .1, .5, 1))
cats = {1: "Луна", 2: "Персик", 3: "Мята"}
app = FastAPI(title="Cats API")


@app.middleware("http")
async def observe(request, call_next):
    if request.url.path == "/metrics":
        return await call_next(request)
    start = perf_counter()
    status = 500
    with tracer.start_as_current_span("request", kind=trace.SpanKind.SERVER) as span:
        try:
            response = await call_next(request)
            status = response.status_code
            return response
        finally:
            elapsed = perf_counter() - start
            route = getattr(request.scope.get("route"), "path", "unknown")
            span.update_name(f"{request.method} {route}")
            span.set_attribute("http.route", route)
            span.set_attribute("http.response.status_code", status)
            requests.labels(route, str(status)).inc()
            latency.labels(route).observe(elapsed)
            logger.log(logging.WARNING if status >= 400 else logging.INFO,
                       "%s %s %d %.2fms trace=%032x", request.method,
                       request.url.path, status, elapsed * 1000,
                       span.get_span_context().trace_id)


@app.get("/")
async def list_cats():
    with tracer.start_as_current_span("list cats"):
        return [{"id": key, "name": name} for key, name in cats.items()]


@app.get("/cats/{cat_id}")
async def get_cat(cat_id: int):
    with tracer.start_as_current_span("find cat") as span:
        span.set_attribute("cat.id", cat_id)
        if cat_id not in cats:
            raise HTTPException(404, "Кот не найден")
        return {"id": cat_id, "name": cats[cat_id]}


@app.get("/metrics", include_in_schema=False)
async def metrics():
    return Response(generate_latest(), headers={"Content-Type": CONTENT_TYPE_LATEST})
