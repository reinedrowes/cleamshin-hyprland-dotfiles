#!/usr/bin/env bash
# Restarts the island bar.
qs kill -c cleamshin >/dev/null 2>&1
sleep 0.2
qs -n -c cleamshin >/dev/null 2>&1 &
