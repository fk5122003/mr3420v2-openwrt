#!/bin/sh
# Auto-select least congested 2.4 GHz channel (1, 6, or 11) every 30 minutes.
# Skips switching if the radio is operating in client/STA or WDS mode.

MODE="$(uci -q get wireless.default_radio0.mode)"
WDS="$(uci -q get wireless.default_radio0.wds)"
[ "$MODE" = "sta" ] || [ "$WDS" = "1" ] && exit 0

IFACE="$(iwinfo | awk '/ESSID/{print $1; exit}')"
[ -z "$IFACE" ] && exit 0

CUR_CH="$(iwinfo "$IFACE" info | sed -n 's/.*Channel: \([0-9]*\).*/\1/p')"

# Score channels 1, 6, 11 by counting nearby APs and weighting stronger signals
BEST_CH="$(iwinfo "$IFACE" scan 2>/dev/null | awk '
BEGIN {
    c[1]=0; c[6]=0; c[11]=0;
    ch=0; sig=-100;
}
/Channel:/ {
    for (i=1; i<=NF; i++) if ($i=="Channel:") ch=$(i+1)+0;
}
/Signal:/ {
    for (i=1; i<=NF; i++) if ($i=="Signal:") sig=$(i+1)+0;
    weight = 100 + sig;
    if (weight < 1) weight = 1;
    if (ch <= 3) c[1] += weight;
    else if (ch >= 4 && ch <= 8) c[6] += weight;
    else if (ch >= 9) c[11] += weight;
}
END {
    best=1; min=c[1];
    if (c[6] < min) { best=6; min=c[6]; }
    if (c[11] < min) { best=11; min=c[11]; }
    print best;
}')"

if [ -n "$BEST_CH" ] && [ "$BEST_CH" != "$CUR_CH" ]; then
    logger -t auto-channel "Switching channel from ${CUR_CH:-unknown} to $BEST_CH"
    uci set wireless.radio0.channel="$BEST_CH"
    uci commit wireless
    wifi reload
fi
