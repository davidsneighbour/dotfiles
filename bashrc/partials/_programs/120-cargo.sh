# shellcheck shell=bash
# Environment stage (1xx): put the Rust toolchain (rustup, cargo) on PATH.
if [[ -r "${HOME}/.cargo/env" ]]; then
  # shellcheck source=/dev/null
  . "${HOME}/.cargo/env"
fi
