#!/usr/bin/env bash
systemctl --user restart fetchi
sleep 1
echo "Fetchi daemon status: $(systemctl --user is-active fetchi)"
