# APISentry - REPORT FACTS (single source of truth for all submission documents)

Everything below was measured or read from this repository on 2026-10-31. Nothing here is estimated unless marked.

## 1. Identity
- Product: **APISentry**; Project: **API Security Platform for Payment Applications**
- Batch CSDS-B-B13, Dept. of Computer Science and Engineering (Data Science), Section B
- Students: KAPARTHI SRIPAD (23K91A6780), NUTHANAGANTI DIVYAJYOTHI (23K91A67C8), NAGUNOORI SIDHARTHA (24K95A6710), KODURU SATHISH (23K91A6792)
- Guide: MRS. T. JYOTHI (designation not stated in batch files -> placeholder)
- Unknown (left as placeholders): college name, principal, HOD, academic year, department/college/city/email for IEEE paper
- Base paper: *LLM-Driven, Self-Improving Framework for Security Test Automation: Leveraging Karate DSL for Augmented API Resilience*, IEEE Access, 2025, DOI 10.1109/access.2025.3554960
- Literature-survey list from batch doc 5: base paper; Fuzzing in mobile healthcare app X on OWASP API Top 10 (Telematika, 2026); Analytical assessment of AI for detecting OWASP API Top 10 (Computer systems and network, 2026); SSRF detection in REST API fuzz testing (19th ACM/IEEE Intl. Workshop on Search-Based and Fuzz Testing, 2026); Development of REST API using OWASP Top 10 rules (IJFMR, 2026)

## 2. What the system is (and is not)
- Automated REST-API security scanner for payment APIs: imports OpenAPI/Swagger/Postman, runs OWASP API Security Top 10 (2023) checks live over HTTP, adds AI-generated business-logic abuse tests, scores 0-100 with grade, produces findings with evidence + curl + fix, HTML/PDF reports, CLI for CI (`--fail-on`), and validates against a known-vulnerability list.
- **There is no trained ML model and no dataset.** Rule engine (deterministic checks) + pretrained LLM (Gemini) via API for test proposals, with a deterministic built-in generator fallback. No train/val/test split, no accuracy/F1/confusion-matrix in the ML sense. Evaluation = detection rate against known-vulnerability lists of two purpose-built vulnerable targets.
- Hardware measured on: Intel Core i5-1135G7 @ 2.40 GHz (4C/8T), 7.8 GB RAM, Windows 11 Home; Python 3.11.6; Node.js LTS; Chromium via Playwright.

## 3. Real metrics (`experiments/eval/metrics.json`, re-run 2026-10-31 via `ml/eval.py`, reproduced identically)
| Target | Endpoints | Score | Grade | Findings | Known vulns | Detected | Detection rate | False positives | AI tests (vulnerable) |
|---|---|---|---|---|---|---|---|---|---|
| DemoPay | 11 | 38/100 | D | 12 (3 critical, 5 high, 4 medium) | 12 | 12 | 100.0% | 0 | 3 (3) |
| VulnBank | 5 | 80/100 | B | 3 | 4 | 3 | 75.0% | 0 | 0 (0) |
| Overall | 16 | - | - | 15 | 16 | 15 | **93.8%** | **0** | 3 (3) |
- Miss: `bola:/statements/{ref}` (BOLA on an unguessable id; the scanner probes a bounded integer id space - 29 candidate ids: 1-5, 100-105, 1000-1005, 2000-2005, 9000-9005).
- AI generator in eval run: `builtin` (deterministic). Gemini-generated tests were also exercised in the live app on other runs (8 vulnerable test records in the app DB) but no Gemini-specific accuracy metric was measured.
- Eval wall-clock for both targets (scan + AI tests): ~12 s total.
- Scan duration from `scans` table (created_at -> finished_at): DemoPay mean 2.89 s (n=15, min 1.31, max 8.59); VulnBank mean 2.57 s (n=6, min 2.16, max 3.62). Includes repeated smoke/screenshot runs on a local loopback target.
- **Not measured:** comparison against Burp/ZAP on the same targets; performance on third-party/real payment APIs; Gemini-vs-builtin quality comparison; load/concurrency testing; multi-user usability study. State as gaps.
- Base paper (Karate DSL + LLM + RAG, BOLA focus): no numeric comparison is possible - different artefacts, different targets. Compare qualitatively only (state datasets differ).

## 4. Tests
- `scripts/smoke_test.py` end-to-end against the running API: **19/19 checks PASS, 0 FAIL** (health, auth, seeding, spec import, scope guard, scan completes, score D ~38, BOLA on /accounts/{id}, missing rate limit on /login, curl+recommendation present, AI tests, validation >= high, HTML report, PDF report).
- There is no pytest unit-test suite in the repo (state as a limitation).
- Frontend production build exists (`frontend/dist`).

## 5. Score formula
score = clamp(100 - sum(weight[severity]) , 0, 100); weights critical 8, high 6, medium 2, low 1, info 0; grade A>=85, B>=70, C>=55, D>=35, F<35. DemoPay: 3x8 + 5x6 + 4x2 = 62 -> 38 (D). Info findings excluded from score.
Detection rate = |known ∩ found| / |known| x 100; false positives = found(non-info) - known.

## 6. Architecture
React 19 + Vite (5213) -> axios `/api` proxy -> FastAPI + Uvicorn (8213) -> SQLite (`data/app.db`) via SQLAlchemy 2; JWT (PyJWT) + bcrypt auth; httpx async client to live targets; Jinja2 (HTML) + ReportLab (PDF) reports; Typer CLI (`apisentry.py`); Gemini (`gemini-flash-latest`, fallback `gemini-flash-lite-latest`) for AI tests; practice targets DemoPay (12130) and VulnBank (12131) (stdlib/Flask-like servers in `targets/`).
Modules (backend/app): `main.py`, `config.py`, `db.py`, `auth.py`, `schemas.py`, `seed.py`, `cli.py`; routes: `auth_routes`, `target_routes`, `scan_routes`, `catalog_routes`; services: `spec_parser`, `scope`, `authprofile`, `scanner` (556 lines), `owasp`, `payloads`, `ai_tests`, `validation`, `reports`, `engine`.
Backend Python ~2,167 lines (app); frontend pages ~1,368 lines; scripts: smoke_test.py, gen_specs.py, capture_screens.py, capture_extra.py; ml/eval.py.
Scan pipeline: scope check -> auth resolution (two users) -> id discovery -> 8 check modules in sequence (BOLA, excessive data, mass assignment, function-level auth, injection, rate limit, broken auth, misconfiguration) -> severity-weighted score -> persist findings -> (optional) AI tests -> validation -> report. A failing check is isolated (reported as an info finding) and cannot abort the scan.
Checks: BOLA (API1, critical); broken auth - unverified/forged JWT (API2, critical) and weak JWT secret from 12-secret list (API2, medium); excessive data exposure (API3, high; sensitive names cvv, ssn, card_number, full_card, pin, secret); mass assignment (API3, high); missing rate limit - 12 rapid wrong-credential POSTs to login with no 429 (API4, high); function-level auth (API5, high); SQL injection - 5 payloads (API8, high); insecure CORS, missing security headers (X-Content-Type-Options, X-Frame-Options, CSP, HSTS), verbose errors (API8, medium).
Scope guard: allow-list `SCOPE_ALLOWLIST=localhost,127.0.0.1` + explicit "authorised" confirmation (HTTP 400 if absent, 403 if out of scope).

## 7. Database (SQLite, 5 tables)
users(id, email*, password_hash, created_at) 1-N targets(id, owner_id FK, name, base_url, endpoints_json, auth_json, known_vulns_json, created_at) 1-N scans(id, target_id FK, owner_id FK, status, progress, current_step, score, grade, ai_generated, error, created_at, finished_at) 1-N findings(id, scan_id FK, check_id, title, severity, owasp_id, owasp_name, endpoint, description, evidence_json, curl, recommendation, fix_snippet, vuln_key, source, created_at); scans 1-N ai_tests(id, scan_id, name, category, endpoint, rationale, spec_json, result, detail, generator, created_at).

## 8. Endpoints (backend, port 8213)
GET /api/health; POST /api/auth/register; POST /api/auth/login; GET /api/auth/me; GET /api/owasp; GET /api/config; GET /api/targets; POST /api/targets; POST /api/targets/import-spec; GET /api/targets/{id}; DELETE /api/targets/{id}; POST /api/scans; GET /api/scans; GET /api/scans/{id}; GET /api/scans/{id}/findings; POST /api/scans/{id}/ai-tests; GET /api/scans/{id}/ai-tests; GET /api/scans/{id}/validation; GET /api/scans/{id}/report.html; GET /api/scans/{id}/report.pdf. (25-line catalog: confirm exact paths /api/owasp, /api/config.)
DemoPay target endpoints (11): GET /, GET /health, POST /login, GET /me, GET/POST /accounts, GET /accounts/search, GET /accounts/{account_id}, GET /transactions/{tx_id}, POST /payments, GET /admin/users. VulnBank (5): /, /health, POST /login, /loans/{loan_id}, /statements/{ref}.
Known vulns: DemoPay 12 (bola x2, broken_auth /me, excessive_data, mass_assignment, function_auth /admin/users, injection /accounts/search, rate_limit /login, cors, security_headers, verbose_errors, weak_jwt); VulnBank 4 (bola loans, excessive_data loans, rate_limit login, bola statements-unguessable).
AI tests (business logic): negative_amount, foreign_account, replay -> all 3 vulnerable on DemoPay (e.g. POST /payments amount -500 accepted, status 200).

## 9. Dataset facts
No external dataset. Authored artefacts: payload lists + recommendations (`payloads.py`), DemoPay/VulnBank targets + OpenAPI specs + known-vuln lists (`targets/`). No download, no licence constraints; no split.

## 10. Screenshot inventory (`docs/screenshots/`, 1440x900, real scan data from DemoPay scan #19 / VulnBank scan #20)
01_landing, 02_login, 03_targets (DemoPay + VulnBank cards with last scan scores), 04_scan_confirm (authorisation dialog), 05_import_target, 06_scans_list, 07_demopay_findings (score 38/D + counts + per-endpoint chart), 07b_demopay_findings_full (full page incl. 12 findings), 08_ai_tests (negative payment amount - vulnerable), 09_validation, 10_report_tab, 11_vulnbank_findings (80/B), 12_vulnbank_validation, 13_finding_detail (BOLA with curl + evidence), 14_html_report, 14b_html_report_full.

## 11. Known gaps (state plainly in documents)
- No trained ML model; no accuracy/F1; "detection rate" on two author-built targets only (self-evaluation, optimistic).
- Only 2 practice targets, 16 known vulns total; one realistic miss (unguessable-id BOLA).
- Not implemented: API6 (business-flow), API7 (SSRF), API9 (inventory), API10 (unsafe consumption) as dedicated checks; SSRF is in the related literature but not in the scanner.
- No pytest unit suite; smoke test is end-to-end only; no load test; no real-world payment API tested; no user study.
- Scanner restricted to allow-listed localhost hosts by default (deliberate safety scope).
- Gemini depends on an external API key/network; built-in generator is the fallback.
- The `venv` shipped in the repo points to a different machine's Python (not portable) - rebuild via setup.bat.

## 12. Documentation build inventory (added after Step 1)
- Diagrams (`docs/diagrams/`, generated by `scripts/gen_diagrams.py`): 01 architecture, 02 high-level workflow, 03-05 DFD 0/1/2, 06 UML class, 07 sequence, 08 use case, 09 ER, 10 core-algorithm flowchart, 11 results chart, 12 detection matrix, 13 score breakdown, 14 scoring-weight sensitivity, 15 OWASP coverage map, 16 future roadmap, 17 paper results chart.
- Extra measured/derived numbers used in the documents: DemoPay / VulnBank scans stored in the app database are all identical (15 DemoPay scans = 38 D, 6 VulnBank scans = 80 B); scoring sensitivity (arithmetic on the same findings): uniform 5/5/5/5 -> 40 (D) and 85 (A); 10/7/4/1 -> 19 (F) and 76 (B).
- Base-paper facts used (from its PDF): Karate-BOLA-Guard; LLM + RAG; VAmPI, crAPI, Juice Shop + 15 production APIs; Llama 3 8B accuracy 3.1-3.4, interoperability 3.7-4.3, 143.76 s on GPU; Phi-3 Mini 69.58 s; Mistral 72.14 s; GPU 20-25x faster than CPU; tokens/session 36,591 / 25,225 / 31,007; IEEE Access vol. 13, pp. 56861-56886, 2025.
- Deliverables at the batch root: 7, 9, 10, 11, 12, 13, 14, 15, 16, 17, 19 (docx/pptx) and 19.IEEE_Paper.pdf (Word export, 6 pages). Build scripts: `scripts/build_decks.py`, `build_docs.py`, `build_ieee.py` (+ `content_a..d.py`, `pptx_engine.py`); check with `scripts/verify_docs.py`.
- Final report length: 83 pages (Word page count after field update); IEEE paper: 6 pages, last page about two thirds full.
- Placeholders left on purpose: [COLLEGE NAME], [ACADEMIC YEAR], [DESIGNATION], [HOD NAME], [PRINCIPAL NAME], [CITY], [EMAIL]. The Final_PPT template header banner contains a college logo and name from the template; it was kept as part of the template design.
