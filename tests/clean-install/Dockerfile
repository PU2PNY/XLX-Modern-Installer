# Disposable Debian 12 with systemd, as close as CI gets to a new VPS.
FROM debian:12
RUN apt-get update && apt-get install -y --no-install-recommends systemd systemd-sysv dbus cron git ca-certificates procps iproute2 && apt-get clean
STOPSIGNAL SIGRTMIN+3
CMD ["/sbin/init"]
