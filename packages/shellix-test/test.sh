#!/bin/sh
# Run after `apk add shellix-test` in a clean Alpine: the runner starts, and the test programs were built.
set -e
shellix-test -h
for t in misc ipc linux5 regress_syscall regress_poll_spurious; do
    test -x /usr/libexec/shellix-test/$t
done
