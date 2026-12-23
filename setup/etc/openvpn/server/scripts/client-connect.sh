#!/bin/bash

[[ $IV_VER == 2.4.* ]] || echo 'push "block-ipv6"' >> "$1"

./scripts/custom-client-connect.sh "$@"
