# Windows VM Diagnostic Transcript (CMD)

| Command | Expected | Got | Concluded |
| :--- | :--- | :--- | :--- |
| `net use \\srv-acct.office.local\reports` | Shared folder mounts | `System error 53 has occurred. The network path was not found.` | Reproduced the intern's exact problem |
| `ipconfig /renew` | Fresh DHCP lease | `No operation can be performed on Ethernet while it has its media disconnected` / DHCP not enabled | Dead end: assumed the PC used DHCP; wasted 3 minutes before checking static config |
| `ipconfig /all` | Static IP `10.14.20.x`, gateway `10.14.20.1`, DNS `10.14.20.1` | IP `10.14.20.43`, gateway `10.14.20.1`, DNS `10.14.20.99` | IP and gateway are correct, but DNS points to `10.14.20.99` |
| `ping -n 3 1.1.1.1` | 3 replies | `Reply from 1.1.1.1: time=22ms` (0% loss) | Internet routing works fine; fault is strictly DNS |
| `nslookup srv-acct.office.local` | Resolves to `10.14.20.10` | `DNS request timed out` (Server: `10.14.20.99`) | Root cause confirmed: wrong static DNS server breaks both internet names and the shared folder |
| `netsh interface ipv4 set dnsservers "Ethernet" static 10.14.20.1 primary` | Command succeeds | No error output (exit code 0) | Set primary DNS to office DNS server |
| `netsh interface ipv4 add dnsservers "Ethernet" 1.1.1.1 index=2` | Command succeeds | No error output (exit code 0) | Added secondary fallback DNS |
| `ipconfig /flushdns` | Cache cleared | `Successfully flushed the DNS Resolver Cache.` | Removed cached failed lookups |
| `net use \\srv-acct.office.local\reports` | Shared folder connects | `The command completed successfully.` | Shared folder access restored |
| `shutdown /r /t 0` (then `ping -n 3 google.com` and `net use`) | Works after reboot | `google.com` avg `23ms` (0% loss); shared folder accessible | Fix verified and persists after reboot |
