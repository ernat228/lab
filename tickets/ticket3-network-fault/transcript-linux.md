# Linux VM Diagnostic Transcript (bash)

| Command | Expected | Got | Concluded |
| :--- | :--- | :--- | :--- |
| `ip -br a` | Interface `UP` with `10.14.20.x/24` | `enp0s3 UP 10.14.20.42/24` | NIC is up and has a valid local IP |
| `ping -c 3 google.com` | Replies from Google | `Temporary failure in name resolution` | Cannot resolve names; could be DNS or routing |
| `sudo ufw status` | Inactive or allowing outbound | `Status: inactive` | Dead end: suspected firewall was blocking traffic, wasted 4 minutes checking rules |
| `systemctl status systemd-resolved` | Active (running) | `active (running)` | Dead end: local DNS stub resolver is healthy |
| `ip route` | Default route via office gateway | `default via 10.14.20.254 dev enp0s3 proto static` | A default route exists, so I assumed routing was fine at first |
| `ping -c 3 10.14.20.254` | Reply from gateway | `From 10.14.20.42 icmp_seq=1 Destination Host Unreachable` | The configured gateway `.254` does not exist on this subnet |
| `ping -c 3 10.14.20.1` | Reply from actual office router | `3 packets transmitted, 3 received, avg 0.62 ms` | Real gateway is `10.14.20.1`, not `.254` |
| `cat /etc/netplan/00-installer-config.yaml` | Gateway set to `10.14.20.1` | `via: 10.14.20.254` under `routes:` | Root cause found: typo in static netplan config |
| `sudo nano /etc/netplan/00-installer-config.yaml` | File saved with `via: 10.14.20.1` | Updated `10.14.20.254` to `10.14.20.1` and saved | Fixed persistent configuration |
| `sudo netplan apply` | No syntax errors | Applied cleanly; `ip route` now shows `default via 10.14.20.1` | New gateway active |
| `sudo reboot` (then `ping -c 3 google.com`) | Replies after reboot | `3 received, 0% packet loss, avg 24.3 ms` | Fix verified and survives reboot |
