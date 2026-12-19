#!/bin/sh
# Print the project version; source of truth is the version key in metadata.json
grep -oP '(?<="version": ")[^"]+' "$(dirname "$0")/metadata.json"