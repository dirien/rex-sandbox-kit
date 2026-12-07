# syntax=docker/dockerfile:1
# The overlay this mixin adds: the installer wrapper and a login snippet that
# opens Rex sessions in the workspace with Claude running. Rex itself is downloaded at create time by the
# install hook, so the published kit never redistributes the (commercial) Rex
# binary and always matches the workload's architecture and libc.
#
# Keep --chmod at 0755, also for non-executables: BuildKit applies the mode to
# the parent directories it creates, and they replace the workload's own. With
# 0644, /etc loses its x bit and the agent user loses DNS, passwd, everything.
FROM scratch
COPY --chown=0:0 --chmod=0755 files/opt/install-rex.sh /opt/rex-sandbox-kit/install-rex.sh
COPY --chown=0:0 --chmod=0755 files/etc/profile.d/zz-rex-sandbox-kit.sh /etc/profile.d/zz-rex-sandbox-kit.sh
