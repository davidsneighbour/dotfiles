# shellcheck shell=bash
# Environment stage (1xx): put the Rust toolchain (rustup, cargo) on PATH.
if dnb_optional --name rust --file "${HOME}/.cargo/env" --purpose 'rustup and cargo on PATH'; then
  # shellcheck source=/dev/null disable=SC2154 # set by dnb_optional
  . "${DNB_OPTIONAL_PATH}"
fi
