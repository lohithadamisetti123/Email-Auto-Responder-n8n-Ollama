# Local AI Email Auto Responder with n8n and Ollama

This repository implements a fully local email auto-responder built with n8n workflow automation and Ollama local LLM inference.
It is designed to run entirely on your machine using Docker Compose, keeping all email content and AI processing private.

## What is included

- `docker-compose.yml` to run `n8n` and `ollama` in a custom bridge network.
- `Dockerfile.ollama` and `ollama-entrypoint.sh` to build the Ollama runtime container and ensure the configured model is available.
- `workflow.json` exported from n8n containing IMAP trigger, loop prevention, Ollama request, and SMTP reply.
- `.env.example` documenting all required runtime environment variables.
- `submission.json` formatted for evaluation and submission use.
- `EVALUATION_TESTING.md` with step-by-step verification and testing guidance.
- `.gitignore` to exclude secrets and runtime artifacts.

## Architecture overview

The solution runs two Docker services:

1. **n8n**
   - Hosts the workflow automation engine.
   - Exposes the UI at `http://localhost:5678`.
   - Reads incoming email from IMAP and sends replies via SMTP.

2. **Ollama**
   - Hosts the local LLM inference endpoint.
   - Accepts requests at `http://ollama:11434` from within Docker.
   - Exposes a host port via `OLLAMA_PORT` for local diagnostics.

## Repository contents

- `Dockerfile.ollama` — defines the custom Ollama image build.
- `ollama-entrypoint.sh` — starts Ollama, waits until ready, and pulls the selected model if necessary.
- `docker-compose.yml` — service orchestration, networking, and health checks.
- `workflow.json` — n8n workflow export ready for import.
- `.env.example` — environment variable template.
- `.gitignore` — ignores `.env`, data volumes, and temporary files.
- `EVALUATION_TESTING.md` — a validation checklist and testing guide.
- `submission.json` — task submission artifact.

## Prerequisites

- Docker Desktop installed and running.
- Docker Compose support.
- A valid IMAP account for incoming email polling.
- A valid SMTP account for outgoing replies.
- Sufficient memory to run the selected Ollama model.

## Configuration

1. Copy the environment template:

   ```powershell
   cp .env.example .env
   ```

2. Edit `.env` with real values for:
   - `N8N_BASIC_AUTH_USER`
   - `N8N_BASIC_AUTH_PASSWORD`
   - `IMAP_HOST`, `IMAP_PORT`, `IMAP_USER`, `IMAP_PASSWORD`
   - `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASSWORD`
   - `OLLAMA_MODEL`
   - `OLLAMA_PORT`

3. Keep `.env` local and do not commit it to git.

## Recommended runtime settings

- Default Ollama model: `llama3:8b`
- If your machine has limited RAM, use `llama3.2:3b` instead.
- Default host port mapping: `OLLAMA_PORT=11435`

### Example `.env` values

```text
N8N_HOST=0.0.0.0
N8N_PORT=5678
N8N_PROTOCOL=http
N8N_BASIC_AUTH_ACTIVE=true
N8N_BASIC_AUTH_USER=admin
N8N_BASIC_AUTH_PASSWORD=changeme

IMAP_HOST=imap.gmail.com
IMAP_PORT=993
IMAP_USER=your-email@example.com
IMAP_PASSWORD=your-app-password

SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_USER=your-email@example.com
SMTP_PASSWORD=your-app-password

OLLAMA_MODEL=llama3:8b
OLLAMA_PORT=11435
```

## Starting the system

From the repository root, run:

```powershell
docker compose up -d --build
```

Then verify the services:

```powershell
docker compose ps
```

Expected services:

- `n8n_responder` healthy on `0.0.0.0:5678`
- `ollama_responder` healthy on `0.0.0.0:11435`

## Verifying Ollama

Use the host endpoint to confirm the model list:

```powershell
curl.exe -s --ipv4 http://127.0.0.1:11435/api/tags | python -m json.tool
```

Expected output should include the selected model name, for example:

```json
{
  "models": [
    {
      "name": "llama3:8b",
      "model": "llama3:8b",
      "modified_at": "...",
      "size": ...
    }
  ]
}
```

## Verifying n8n

Confirm n8n health:

```powershell
curl.exe -s --ipv4 http://127.0.0.1:5678/healthz
```

Expected response:

```json
{"status":"ok"}
```

## Importing the workflow into n8n

1. Open `http://localhost:5678` in your browser.
2. Log in with credentials from `.env`.
3. Create a new workflow.
4. Use the workflow menu and choose `Import from file`.
5. Select `workflow.json`.
6. Configure IMAP and SMTP credentials inside n8n.
7. Activate the workflow.

## Workflow behavior

- `Email Trigger` polls new unread messages from the IMAP inbox.
- `Loop Prevention` blocks replies to messages already marked with `Re: AI Auto-Reply:`.
- `Generate Reply` sends a request to the local Ollama API.
- `Send Reply` sends the generated text back to the original sender.

## Ollama API details

The `Generate Reply` node posts JSON containing:
- `model` sourced from `{{$env["OLLAMA_MODEL"]}}`
- `prompt` built from the incoming email subject, sender, and body
- `stream` set to `false`

The request is directed to the internal service URL `http://ollama:11434/api/generate` inside Docker.

## Memory and model guidance

- `llama3:8b` may require more than 4GB of available RAM.
- If the host reports insufficient memory, switch to `llama3.2:3b`.
- Update `.env` and restart the stack to change models.

## Port conflict handling

If another local Ollama instance is listening on port `11434`, configure:

```text
OLLAMA_PORT=11435
```

Then restart the Docker stack.

## Troubleshooting

### Ollama host access fails

- Use `curl.exe` with `--ipv4` for Windows.
- Verify the host port `11435` matches `OLLAMA_PORT`.
- Inside Docker, the internal URL remains `http://ollama:11434`.

### Model not found

- Ensure `.env` contains the correct `OLLAMA_MODEL` value.
- Confirm the model list from `/api/tags`.
- Ollama startup will pull the model if it is not found.

### n8n credential issues

- For Gmail, use app passwords if two-factor authentication is enabled.
- Verify IMAP and SMTP host, port, and auth settings.

## Testing checklist

1. Start the compose stack.
2. Confirm `n8n` and `ollama` are healthy.
3. Confirm Ollama model list includes the configured model.
4. Import `workflow.json` into n8n.
5. Configure IMAP and SMTP credentials.
6. Activate the workflow.
7. Send an external test email.
8. Confirm a generated reply is received.

## Evaluation checklist

- [x] `docker-compose.yml` defines both services.
- [x] `n8n` and `ollama` run on the same bridge network.
- [x] Ollama service is available internally at `http://ollama:11434`.
- [x] `workflow.json` includes `emailReadImap`, `httpRequest`, `if`, and `emailSend`.
- [x] Loop prevention is implemented.
- [x] Ollama model selection is environment-driven.
- [x] Documentation includes setup and verification steps.
- [x] `.env.example` covers all required variables.
- [x] `submission.json` is included.
- [x] `.gitignore` protects local secrets.

## File summary

- `docker-compose.yml` — container orchestration
- `Dockerfile.ollama` — custom Ollama build
- `ollama-entrypoint.sh` — Ollama startup script
- `workflow.json` — n8n workflow export
- `.env.example` — environment variable template
- `.gitignore` — local ignores
- `README.md` — comprehensive documentation
- `EVALUATION_TESTING.md` — test and validation guide
- `submission.json` — evaluation artifact

## Submission notes

This project is intended to run locally and keep email content private.
All required evaluation artifacts are provided, and the system is configured to support both default and low-memory models.

To submit the task, ensure `.env` contains valid email credentials, then push this repository to GitHub.

---

Thank you for reviewing this local AI email auto-responder project.
