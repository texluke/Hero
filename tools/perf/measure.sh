#!/bin/bash
# measure.sh <prg> <port> : run VICE warp, after 12s read $02A7 via remote monitor
prg=$1; port=$2
x64sc -default -silent -sounddev dummy -warp -remotemonitor -remotemonitoraddress ip4://127.0.0.1:$port -autostartprgmode 1 -autostart $prg >/dev/null 2>&1 &
pid=$!
sleep 12
out=$( (printf 'm 02a7 02ac\n'; sleep 1; printf 'quit\n') | timeout 5 nc 127.0.0.1 $port 2>/dev/null)
kill $pid 2>/dev/null; wait $pid 2>/dev/null
echo "$out" | grep -o '>C:02a7.*'
