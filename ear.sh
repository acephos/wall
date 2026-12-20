#!/bin/sh
# ear.sh PLAYER: what is playing, as ear.c tells it, and how long the sound
# takes from there to the speaker: {"delay": ms}. Bluetooth takes its time.
cd "$(dirname "$0")" || exit 1
while ms=$(pw-dump | jq --arg sink "$(pactl get-default-sink)" '[.[] | select(.info.props."node.name" == $sink) | .info.params.Latency[]? | select(.direction == "Input") | .minNs / 1e6] | max // 0 | round'); do
  echo "{\"delay\": ${ms:-0}}" || exit
  sleep 20
done &
pw-record --raw --rate 22050 --channels 1 --format s16 --latency 10ms -P '{ stream.capture.sink = true }' - | ./ear "$1"
