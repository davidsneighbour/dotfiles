#!/bin/bash
# shellcheck shell=bash

# Update the terminal title for SSH sessions without changing the background.
ssh() {
  printf '\e]0;SSH: %s\a' "$*"

  command ssh "$@"
  local exit_code=$?

  printf '\e]0;Terminal\a'

  return "${exit_code}"
}
