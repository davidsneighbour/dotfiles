# shellcheck shell=bash
# Environment stage (1xx): default Ollama client endpoint.
# Keep explicit caller overrides and use loopback on the inference host.
if [[ -z "${OLLAMA_HOST:-}" ]]; then
  case "${HOSTNAME%%.*}" in
  anansi) OLLAMA_HOST=http://127.0.0.1:11434 ;;
  *) OLLAMA_HOST=http://192.168.1.201:11434 ;;
  esac
fi
export OLLAMA_HOST
