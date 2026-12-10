#!/usr/bin/env bash
if [ -z "${ZK_HOST:-}" ]; then
    # Standalone mode (development and tests): a single core "current" with the Goobi viewer configset, no ZooKeeper
    precreate-core current /opt/goobiviewer
else
    bash /initial_setup.sh &
fi
