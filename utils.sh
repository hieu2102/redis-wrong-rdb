#!/bin/bash
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
BOLD='\033[1m'
DIM='\033[2m'
NC='\033[0m'
narrate() {
    printf "\n${CYAN}${BOLD}  $*${NC}\n"
}
show_cmd() {
    printf "\n${DIM}  \$${NC} ${BOLD}$*${NC}\n"
}

# Print a command before running it
run_cmd() {
    if [[ "${SHOW_CMD}" != "no" ]]; then
        show_cmd "$@"
    fi
    proceed
    eval "$*"
}

run_cmd_sub_pane() {
    SESSION="vproxy_demo"
    pane_id=${1:?}
    shift
    tmux send-keys -t "${SESSION}:0.${pane_id}" "${*}" C-m
}
section() {
    local title="$1"
    local width=60
    local line
    line=$(printf '━%.0s' $(seq 1 $width))
    printf "\n${BOLD}${BLUE}${line}${NC}\n"
    printf "${BOLD}${BLUE}  $title${NC}\n"
    printf "${BOLD}${BLUE}${line}${NC}\n"
}

# Wait for user to press enter
proceed() {
    local msg="Press Enter to continue..."
    printf "\n${YELLOW}  ▶ $msg${NC}\n"
    read -r
}

# Print a result line
result() {
    printf "  ${GREEN}✓${NC} $*\n"
}
