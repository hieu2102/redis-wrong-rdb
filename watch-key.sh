#!/bin/bash

node="${1:?}"
key="${2:?}"
asking="${3}"

cmd="GET ${key}"

if [ -n "${asking}" ]; then
    cmd="ASKING\\r\\n${cmd}"
fi

watch -n 2 "printf '${cmd}' | redis-cli -p ${node}"
