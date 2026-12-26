#!/bin/bash
# From the laptop: sends the recogniser to the Mac and tests it there
cd "$(dirname "$0")/../.."; S=source/GMChiptune_gml/extensions/GMChiptune/source/src/core
tar cf - tests $S | ssh macmini 'mkdir -p ~/Github/GMChiptune && cd ~/Github/GMChiptune && rm -rf '$S' && tar xf -' && ssh macmini "SAN=$SAN bash ~/Github/GMChiptune/tests/run.sh $*"
