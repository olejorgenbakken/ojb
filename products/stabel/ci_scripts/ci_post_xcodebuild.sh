#!/bin/sh
# Xcode Cloud runs this after the build, also when that failed. It is red when ci_post_clone.sh was.
[ ! -e "$(dirname "$0")/failed" ]
