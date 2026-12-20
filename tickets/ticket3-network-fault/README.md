# Ticket 3 — Network Fault Diagnosis

## 1. Request Summary
Madina S. (Accounts) reported that the intern cannot open the shared folder and that "the internet is broken" on both newly deployed machines (one Linux, one Windows). Her own workstation works fine, the new machines worked on Friday, and both need to be fixed today for reporting.

## 2. The Real Request
* **What the request left out:** The email did not include the operating systems, hostnames, IP addresses, the UNC path of the shared folder, or what happened between Friday and Monday (such as a weekend reboot or manual network setup).
* **What was assumed instead:** I assumed both machines sit on the office VLAN (`10.14.20.0/24`) with default gateway `10.14.20.1`, that the accounting share is hosted on `srv-acct.office.local` (`10.14.20.10`), and that all fixes must persist across reboots.
* **Where the request itself was wrong:** Madina assumed a single "internet outage" was affecting both new computers. The internet uplink was fine (her own machine worked), and the two new machines actually had **two unrelated local configuration errors**: the Linux VM had a typo in its static gateway (`10.14.20.254` instead of `10.14.20.1`), while the Windows VM had a bad static DNS server (`10.14.20.99`) that broke both website lookups and internal hostname resolution for the shared folder.

## 3. Solution and Verification
Both machines were diagnosed and repaired strictly via CLI (`bash` on Linux, `CMD` on Windows).

* **Linux VM (`ubuntu-acct-02`):** Located the gateway typo (`10.14.20.254`) in `/etc/netplan/00-installer-config.yaml`, corrected it to `10.14.20.1` using `nano`, validated and applied it with `sudo netplan apply`, and rebooted. Full log in `transcript-linux.md`.
* **Windows VM (`WIN-ACCT-03`):** Replaced the unreachable static DNS (`10.14.20.99`) with `10.14.20.1` (and secondary `1.1.1.1`) using `netsh interface ipv4 set dnsservers`, flushed the resolver cache, and rebooted. Full log in `transcript-windows.md`.
* **Reproducibility:** After rebooting both machines, external connectivity (`1.1.1.1`, `google.com`) and shared folder access (`\\srv-acct.office.local\reports`) worked. A classmate repeated the exact steps from both transcripts on freshly reverted snapshots of the two VMs and confirmed the fix survived reboot (`evidence/repro-verification.txt`).

## 4. Decisions and Shell Comparison
* **Editing netplan vs. `ip route replace` (Linux):** I could have run `sudo ip route replace default via 10.14.20.1` and finished faster. The trade-off is that runtime route changes are wiped on reboot, so the intern would hit the same issue tomorrow. Editing `/etc/netplan/00-installer-config.yaml` and running `netplan apply` took slightly longer but made the fix permanent.
* **Updating static DNS vs. switching to DHCP (Windows):** An alternative was switching the Windows adapter to DHCP (`netsh interface ipv4 set address "Ethernet" dhcp`). The trade-off is that DHCP could assign a different IP address and break static firewall/accounting access rules. Updating only the DNS server via `netsh` kept the static IP intact.
* **Shell comparison (bash vs. CMD):** `bash` made troubleshooting noticeably easier. Commands like `ip -br a` and `ip route` return concise, single-line summaries that are easy to scan, whereas Windows `ipconfig /all` and `route print` print long multi-screen blocks where a single wrong IP address takes longer to spot.

## 5. What I Would Do Differently
On the Linux VM, I saw `default via 10.14.20.254` in `ip route` and assumed `.254` was the real gateway, wasting time checking `ufw` and `systemd-resolved` before pinging the gateway itself. Next time, I will ping the listed gateway immediately before assuming it is valid, and capture the initial `ip addr` / `ipconfig /all` output to a file right at the start.
