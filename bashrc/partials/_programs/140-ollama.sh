# shellcheck shell=bash
# Environment stage (1xx): default Ollama client endpoint.
# Only the Anansi workstation runs Ollama, on loopback. Keep explicit overrides.
if [[ -z "${OLLAMA_HOST:-}" && "${HOSTNAME%%.*}" == "anansi" ]]; then
  export OLLAMA_HOST=http://127.0.0.1:11434
fi
