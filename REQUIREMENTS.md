# Requirements (approved by the user, 2026-12-25)
Status: A = base project reports it working with the same part; B = needs our work; C = uncertain.

## Must have (not finished until all of these work)
1. A  Boots straight into Ubuntu, no Android
2. A  Screen 1080x2400, right colours, 60 Hz at least
3. B  Touch: tap, drag, multi-touch, aligned in every orientation (Novatek)
4. B  Brightness slider (KTD3137)
5. A  Auto-rotate with a lock switch (ICM-40607)
6. A  Power and volume buttons; screen off/on and lock with the power button
7. B  On-screen keyboard that opens for text fields, incl. terminal
8. A  Internal storage: Ubuntu installed on it, survives restarts, all free space usable
9. A  Wi-Fi: scan, connect, reconnect after restart, menu in the top bar
10. B Sound from the speaker, volume control (AW87559)
11. A Battery percentage and charging
12. B Docker: hello-world, a web server with port mapping, limits
13. B Snaps: snapd, install and run one app, AppArmor on
14. A systemd, apt, normal non-root user with sudo
15. B Safe shutdown/restart; documented way back to MIUI

## Should have
16. A Graphics chip (Panfrost) for desktop and Firefox
17. A 90 Hz
18. A Bluetooth (audio, keyboard, mouse)
19. C Headphone jack and microphone
20. A USB: keyboard/mouse/drives through an adapter C, login from laptop A
21. C Real sleep with decent standby battery life
22. C Auto brightness (STK3A5x), vibration
23. A Flashlight, rear camera

## Out of scope for now
Calls, SMS, mobile data, GPS, fingerprint, front camera, FM radio, IR blaster, Android apps,
casting to the TV, KVM virtual machines, hardware video decoding.
