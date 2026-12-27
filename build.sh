#!/bin/sh
set -eu
mkdir -p bin
odin build src -out:bin/machino -o:speed
