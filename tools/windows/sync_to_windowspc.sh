#!/bin/bash
# Copies the repo (with extgen's generated CMake files, without build outputs) from this laptop to the Windows PC
# (C:\gmwork\gmchiptune\GMChiptune). Run tools/mac/pull_generated.sh first after an extgen run. It leaves out the libraries:
# build GMChiptune.dll and libgme.dll there with tools/windows/ct_build.ps1 before ct_task.ps1.
set -e
cd "$(dirname "$0")/../../.."
tar cf - --exclude=out --exclude='_work*' --exclude='*.dll' --exclude='*.dylib' --exclude='*.so' --exclude='*.zip' \
  --exclude='*.xcframework' --exclude=.git GMChiptune \
  | ssh windowspc "(if not exist C:\gmwork\gmchiptune mkdir C:\gmwork\gmchiptune) & cd /d C:\gmwork\gmchiptune && tar xf -"
