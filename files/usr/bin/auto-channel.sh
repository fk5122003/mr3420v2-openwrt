#!/bin/sh
# Auto-select least congested 2.4 GHz channel (1, 6, or 11) every 30 minutes.
# Skips switching if any wireless interface is in client/STA or WDS mode.

if uci show wireless | grep -qE "\.(mode='sta'|wds='1')"; then
    exit 0
fi

IFACE="$(iw dev | awk '/Interface/{print $2; exit}')"
[ -z "$IFACE" ] && exit 0

CUR_CH="$(iw dev "$IFACE" info | awk '/channel/{print $2; exit}')"

BEST_CH="$(iw dev "$IFACE" scan 2>/dev/null | awk '
BEGIN {
    c[1]=0; c[6]=0; c[11]=0;
    ch=0; sig=-100;
}
/signal:/ {
    sig=$2+0;
}
/DS Parameter set: channel/ {
    ch=$5+0;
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
