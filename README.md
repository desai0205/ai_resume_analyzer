# AI Resume Analyzer

A Ruby on Rails 8 application that analyzes resumes against job descriptions using **local AI** via [Ollama](https://ollama.com). Upload a PDF or DOCX resume, paste a job description, and get an instant compatibility report with skills analysis, strengths, improvements, and interview questions.

![Ruby](https://img.shields.io/badge/Ruby-3.3+-red)
![Rails](https://img.shields.io/badge/Rails-8.1-red)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16-blue)
![Ollama](https://img.shields.io/badge/Ollama-llama3.2:1b-green)

---

## Features

- **Resume upload** — PDF and DOCX support via Active Storage
- **Job description input** — paste any job posting for comparison
- **AI-powered analysis** — local Ollama integration (no API keys required)
- **Background processing** — analysis runs in a job so the browser stays responsive
- **Live status polling** — results page auto-refreshes when analysis completes
- **Results dashboard** including:
  - Match score (0–100%) with progress bar
  - Matching skills (highlighted in green)
  - Missing skills (highlighted in red)
  - Resume strengths
  - Areas for improvement
  - Suggested resume summary
  - 5 tailored interview questions

---

## Tech Stack

| Layer | Technology |
|-------|------------|
| Framework | Ruby on Rails 8.1 |
| Database | PostgreSQL |
| File storage | Active Storage |
| Styling | Tailwind CSS |
| Frontend | Hotwire (Turbo + Stimulus) |
| AI | Ollama (`llama3.2:1b` default) |
| Background jobs | Active Job (`:async` in dev) |
| Testing | RSpec, Factory Bot, WebMock |

---

## Requirements

- **Ruby** 3.3+ (see `.ruby-version`)
- **PostgreSQL** 14+
- **Ollama** installed and running
- **Node-free frontend** — uses importmap (no Node.js required)

---

## Quick Start

### 1. Clone and install

```bash
cd ai_resume_analyzer
bundle install
```

### 2. Start PostgreSQL

Using Docker (recommended):

```bash
docker compose up -d
```

Or use your own PostgreSQL instance and set the `DATABASE_*` environment variables below.

### 3. Setup the database

```bash
bin/rails db:create db:migrate
```

### 4. Install the Ollama model

```bash
ollama pull llama3.2:1b
```

> Ollama usually runs as a system service. You do **not** need to run `ollama serve` manually.
> Verify it's working: `curl http://127.0.0.1:11434/api/tags`

### 5. Run the app

```bash
bin/dev
```

Open **http://localhost:3000**

---

## Usage

1. Go to the home page and click **Analyze Resume**
2. Upload your resume (PDF or DOCX)
3. Paste the job description in the textarea
4. Click **Analyze Resume**
5. Wait on the processing page (usually 30 seconds – 2 minutes)
6. View your results dashboard when analysis completes

---

## Configuration

Environment variables (all optional):

| Variable | Default | Description |
|----------|---------|-------------|
| `OLLAMA_URL` | `http://localhost:11434` | Ollama API base URL |
| `OLLAMA_MODEL` | `llama3.2:1b` | Model used for analysis |
| `OLLAMA_READ_TIMEOUT` | `900` | Max seconds to wait for Ollama (15 min) |
| `DATABASE_HOST` | `localhost` | PostgreSQL host |
| `DATABASE_PORT` | `5433` | PostgreSQL port (Docker default) |
| `DATABASE_USERNAME` | `postgres` | PostgreSQL username |
| `DATABASE_PASSWORD` | `postgres` | PostgreSQL password |

### Using a different model

For higher quality (slower, more RAM):

```bash
ollama pull llama3
OLLAMA_MODEL=llama3 bin/dev
```

---

## Architecture

```
Upload (PDF/DOCX)
       │
       ▼
ResumeTextExtractorService   ← extracts plain text from file
       │
       ▼
AnalysisJob (background)     ← runs async, keeps UI responsive
       │
       ▼
ResumeAnalyzerService        ← sends text + job description to Ollama
       │
       ▼
Analysis record (PostgreSQL) ← stores score, skills, strengths, etc.
       │
       ▼
Results dashboard            ← Turbo + Stimulus polling UI
```

### Service objects

| Service | Responsibility |
|---------|----------------|
| `ResumeTextExtractorService` | Extracts text from PDF/DOCX uploads |
| `ResumeAnalyzerService` | Calls Ollama API and parses JSON response |
| `AnalysisProcessorService` | Orchestrates extraction + AI analysis |
| `AnalysisJob` | Runs processing in the background |

### Database model

**Analysis**

| Column | Type | Description |
|--------|------|-------------|
| `job_description` | text | Pasted job description |
| `resume_text` | text | Extracted resume text |
| `match_score` | integer | Compatibility score (0–100) |
| `matching_skills` | jsonb | Skills found in both resume and job |
| `missing_skills` | jsonb | Required skills not in resume |
| `strengths` | text | Resume strengths for this role |
| `improvements` | text | Suggested improvements |
| `interview_questions` | jsonb | 5 generated interview questions |
| `ai_response` | jsonb | Raw AI response |
| `status` | string | `pending` / `processing` / `completed` / `failed` |
| `error_message` | text | Error details if analysis failed |

Resume file is attached via **Active Storage** (`has_one_attached :resume`).

---

## Routes

| Method | Path | Description |
|--------|------|-------------|
| `GET` | `/` | Redirects to upload form |
| `GET` | `/analyses/new` | Upload form |
| `POST` | `/analyses` | Submit resume + job description |
| `GET` | `/analyses/:id` | Results dashboard |
| `GET` | `/analyses/:id/status` | JSON polling endpoint |

---

## Testing

```bash
bundle exec rspec
```

Test coverage includes:

- Model validations (`spec/models/`)
- Service objects (`spec/services/`)
- Background job (`spec/jobs/`)
- Request/integration specs (`spec/requests/`)

---

## Troubleshooting

### `address already in use` when running `ollama serve`

Ollama is already running as a system service. Check with:

```bash
curl http://127.0.0.1:11434/api/tags
ollama list
```

### `Net::ReadTimeout` / analysis failed

The model took too long. Solutions:

- Use the faster default model: `llama3.2:1b`
- Increase timeout: `OLLAMA_READ_TIMEOUT=1200 bin/dev`
- Restart Ollama: `sudo systemctl restart ollama`

### Match score shows 0% but skills are listed

This can happen with small models returning a placeholder score. The app includes a fallback that estimates the score from matched skills. Restart the app and re-run the analysis.

### PostgreSQL connection refused

Start the Docker database:

```bash
docker compose up -d
```

Or point `DATABASE_HOST` / `DATABASE_PORT` to your local PostgreSQL instance.

### Browser hangs on upload

Analysis runs in a background job. You should be redirected to a processing page immediately. If the page hangs, restart with `bin/dev`.

---

## Project Structure

```
app/
├── controllers/
│   ├── analyses_controller.rb
│   └── home_controller.rb
├── jobs/
│   └── analysis_job.rb
├── models/
│   └── analysis.rb
├── services/
│   ├── analysis_processor_service.rb
│   ├── resume_analyzer_service.rb
│   └── resume_text_extractor_service.rb
├── views/analyses/
│   ├── new.html.erb          # Upload form
│   ├── show.html.erb         # Results / processing page
│   └── _*.html.erb           # Partials (score, skills, etc.)
└── javascript/controllers/
    ├── analysis_poll_controller.js
    └── loading_controller.js
```

---

## License

MIT
