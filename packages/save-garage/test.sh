#!/bin/sh
# Run after `apk add save-garage` in a clean Alpine: the launcher starts and the engine's modules import.
set -e
save-garage --help
python3 -c "import sys; sys.path[:0] = ['/usr/share/save-garage/engine', '/usr/share/save-garage/vendor']; import cryptography, psutil, poc.dt_pair, poc.dt_discovery"
