# Incident Root Cause Analysis

Assessment: GenX Leadership Academy System Administrator  
Module: 2 - Incident Triage and Resource Containment  
Date: 3 December 2026

## 1. Incident Summary

The simulated n8n payload worker encountered a serialization-related failure while processing a large data injection payload. The worker subsequently reported a 300-second task timeout and exited with status code 1.

Docker inspection confirmed that the worker was not terminated by the operating system's out-of-memory mechanism.

## 2. Evidence Collected

### Worker logs

The worker produced the following simulated log entries:

```text
2026-11-30T10:00:01Z INFO Starting Data Injection for PG DB batch=all
2026-11-30T10:00:04Z ERROR RangeError: Invalid string length at JSON.stringify (payload_bytes=115343360)
2026-11-30T10:05:04Z ERROR Task execution timed out after 300 seconds
```

### Docker inspection

```text
Status=exited
ExitCode=1
OOMKilled=false
MemoryLimitBytes=268435456
```

The worker was configured with a 256 MiB memory limit.

### Resource observation

An earlier Docker statistics sample showed:

```text
MEM USAGE: 114.6MiB
MEM LIMIT: 1.837GiB
```

This observation was taken before the container-level memory limit was applied.

### PostgreSQL

PostgreSQL logs confirmed successful database initialization and readiness.

```text
database system is ready to accept connections
```

Docker inspection:

```text
Status=running
ExitCode=0
OOMKilled=false
```

### Reverse proxy

The Nginx container completed its startup configuration without reported errors.

Docker inspection:

```text
Status=running
ExitCode=0
OOMKilled=false
```

## 3. Root Cause

The primary failure represented in the worker simulation is a serialization error involving a payload reported as 115,343,360 bytes.

The worker then reports a task execution timeout after 300 seconds.

The timeout is treated as a secondary symptom following the serialization failure.

The available evidence does not establish an out-of-memory termination. Docker explicitly reported `OOMKilled=false`.

Evidence limitation: The assessment worker is a Python simulation. It prints the serialization and timeout error messages rather than executing an actual JSON serialization operation or implementing a real task timeout mechanism. The reported timestamps are fixed values in the simulation script, not independently measured event timestamps.

## 4. Corrective Actions

The following resource limits were added to the Docker Compose configurations:

| Service            | Memory limit |
| ------------------ | -----------: |
| authentik-mock     |      128 MiB |
| edge-proxy         |       64 MiB |
| grafana            |      512 MiB |
| prometheus         |      256 MiB |
| loki               |      256 MiB |
| pgvector           |      512 MiB |
| n8n-mock           |      256 MiB |
| n8n-payload-worker |      256 MiB |

The worker's 256 MiB limit was verified using Docker inspection.

The PostgreSQL, n8n mock, and operations containers were recreated to apply their configured limits.

All three Compose files passed combined configuration validation.

## 5. Preventive Recommendations

1. Split large payloads into smaller batches before serialization.
2. Validate payload size before processing.
3. Apply bounded memory limits to application containers.
4. Use task timeouts and retry policies with appropriate failure handling.
5. Monitor container memory consumption and restart counts.
6. Investigate serialization failures separately from timeout symptoms.

## 6. Validation Status

- [x] Worker logs collected.
- [x] Worker exit code and OOM status inspected.
- [x] PostgreSQL logs and state inspected.
- [x] Reverse proxy logs and state inspected.
- [x] Memory limits configured across all Compose services.
- [x] AI and operations container limits verified at runtime.
- [x] Prometheus alert rules validated.
- [x] Prometheus alert unit test passed.
- [x] Combined Compose configuration validated.

Outstanding: Runtime memory-limit verification for Grafana, Prometheus, and Loki has not yet been performed. The simulation does not establish a real serialization failure or actual OOM event.
