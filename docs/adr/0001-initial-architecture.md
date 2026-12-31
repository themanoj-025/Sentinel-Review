# ADR 0001: Initial Architecture — Sentinel-Review

- **Status:** Accepted
- **Date:** 2026-12-22

## Context
Automated AI code review & security analysis service.

## Decision
Use a modular Python codebase with automated CI/CD checks (linting, testing, security audits, and deterministic lockfile validation via `requirements.lock`).

## Consequences
- Clear separation between runtime dependencies, tests, and CI workflows.
- Future major architecture changes should be recorded as numbered ADRs in `docs/adr/`.
