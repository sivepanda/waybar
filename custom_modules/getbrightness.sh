#!/bin/bash

# While lock-blank has the monitor powered down, skip the DDC query: polling
# the monitor every second wakes it from standby.
[[ -e ${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/lock-blank.active ]] && exit 0

ddcutil getvcp 10 \
  | sed -n 's/.*current value = *\([0-9]\+\).*/\1/p'

