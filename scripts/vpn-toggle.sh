#!/bin/bash
# VPN Toggle — toggles v2ray systemd user service
# Requires: systemd user service at ~/.config/systemd/user/v2ray.service
# Configure your VLESS/V2Ray config in ~/.config/v2ray/config.json

SERVICE="v2ray.service"
NOTIFY_ID=69420

if systemctl --user is-active --quiet "$SERVICE"; then
    systemctl --user stop "$SERVICE"
    notify-send -r $NOTIFY_ID -i network-vpn-offline "VPN OFF" "v2ray stopped" -t 2000
else
    systemctl --user start "$SERVICE"
    notify-send -r $NOTIFY_ID -i network-vpn "VPN ON" "v2ray started" -t 2000
fi
