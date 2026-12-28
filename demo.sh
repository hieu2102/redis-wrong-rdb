#!/bin/bash
source utils.sh

TMUX_SESSION=demo
## Start tmux
## tmux new-session -d -s "${TMUX_SESSION}" -n "editor"
## tmux attach-session -t "${TMUX_SESSION}"

# Show cluster info
section "Cluster Status"
narrate "3 node, 0 key"
run_cmd "redis-cli -p 30001 CLUSTER NODES"

run_cmd "redis-cli --cluster check 127.0.0.1:30001"

section "Issue Reproduction"

narrate "Create a random key"
tmux split-window -h -t "${TMUX_SESSION}:0"
tmux split-window -v -t "${TMUX_SESSION}:0.1"

tmux send-keys -t ${TMUX_SESSION}:0 "bash watch-key.sh 30001 000 1"
tmux send-keys -t ${TMUX_SESSION}:0.1 "bash watch-key.sh 30003 000"

run_cmd "redis-cli -c -p 30001 SET 000 000"

narrate "Set slot ${RED}13923${CYAN} to ${RED}MIGRATING${CYAN}"
slot="$(redis-cli -p 30001 -c CLUSTER KEYSLOT 000)"
src_id="$(redis-cli -p 30003 CLUSTER MYID)"
target_id="$(redis-cli -p 30001 CLUSTER MYID)"

run_cmd "redis-cli -p 30001 CLUSTER SETSLOT $slot IMPORTING $src_id"
run_cmd "redis-cli -p 30003 CLUSTER SETSLOT $slot MIGRATING $target_id"

narrate "Update key 000"
run_cmd "redis-cli -c -p 30001 SET 000 new-value-during-migration"

narrate "Execute ${RED}MIGRATE${CYAN}"
run_cmd "redis-cli -c -p 30003 MIGRATE 127.0.0.1 30001 '' 0 5000 KEYS 000"

narrate "Update key 000"
run_cmd "redis-cli -c -p 30001 SET 000 value-after-MIGRATE"

narrate "Abort Slot Migration"

run_cmd "redis-cli -p 30001 CLUSTER SETSLOT $slot STABLE"
run_cmd "redis-cli -p 30003 CLUSTER SETSLOT $slot STABLE"

narrate "Update key 000"
run_cmd "redis-cli -p 30001 -c SET 000 value-after-abort"

narrate "${RED}SCAN${CYAN} shows key 000 exists on both nodes"

run_cmd "redis-cli -p 30001 --scan --pattern 000"

run_cmd "redis-cli -p 30003 --scan --pattern 000"

narrate "${RED}redis-cli --cluster check${CYAN} shows cluster is healthy"

run_cmd "redis-cli --cluster check 127.0.0.1:30001"

narrate "Can only read the key on ${RED}127.0.0.1:30001${CYAN} by accessing RAM directly"
ps -ef | grep watch-key | grep 30003 | awk '{print $2}' | xargs kill

pid_01="$(ps -ef | grep redis-server | grep 30001 | awk '{print $2}')"
tmux send-keys -t ${TMUX_SESSION}:0.1 "gdb -p ${pid_01}" Enter
proceed
tmux send-keys -t ${TMUX_SESSION}:0.1 'p (char *)dictGetKey(kvstoreIteratorNext(kvstoreIteratorInit(server.db[0].keys)))' Enter
proceed
tmux send-keys -t ${TMUX_SESSION}:0.1 'p (char *)((robj *)dictGetVal(kvstoreIteratorNext(kvstoreIteratorInit(server.db[0].keys))))->ptr' Enter
proceed
