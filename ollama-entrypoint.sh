#!/bin/sh
set -e

MODEL="${OLLAMA_MODEL:-llama3:8b}"
MODEL_ID="$(printf '%s' "$MODEL" | tr ':' '-')"
MODEL_PATH="/root/.ollama/models/$MODEL_ID"

echo "Starting Ollama server in the background..."
export OLLAMA_HOST=0.0.0.0:11434
ollama serve &
SERVER_PID=$!

echo "Using Ollama model: ${MODEL}"
for i in 1 2 3 4 5 6 7 8 9 10; do
  if ollama ps >/dev/null 2>&1; then
    echo "Ollama server is ready"
    break
  fi
  echo "Waiting for Ollama server... ($i)"
  sleep 1
done

if ! ollama list | grep -q "${MODEL}"; then
  echo "Pulling Ollama model ${MODEL}..."
  ollama pull "${MODEL}"
fi

wait "$SERVER_PID"
