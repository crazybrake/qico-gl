#!/bin/sh
set -eu

QICO_USER=${QICO_USER:-ftn}
QICO_GROUP=${QICO_GROUP:-ftn}
QICO_OWNER=${QICO_USER}:${QICO_GROUP}
QICO_BIN=${QICO_BIN:-/usr/sbin/qico}

QICO_RUN_DIR=${QICO_RUN_DIR:-/run/qico}
QICO_SPOOL_DIR=${QICO_SPOOL_DIR:-/var/spool/ftn}
QICO_LOG_DIR=${QICO_LOG_DIR:-/var/log/qico}
QICO_SPOOL_SUBDIRS=${QICO_SPOOL_SUBDIRS:-inbound/protected inbound/unprotected nodelist outbound qstoutbound}

QICO_PASSWORD_SOURCE=${QICO_PASSWORD_SOURCE:-/run/secrets/f87-passwd}
QICO_PASSWORD_FALLBACK=${QICO_PASSWORD_FALLBACK:-/etc/qico/qico.passwd}
QICO_PASSWORD_FILE=${QICO_PASSWORD_FILE:-${QICO_RUN_DIR}/qico.passwd}
QICO_PASSWORD_PLACEHOLDER=${QICO_PASSWORD_PLACEHOLDER:-CHANGE_ME}

QICO_DIR_MODE=${QICO_DIR_MODE:-0750}
QICO_LOG_MODE=${QICO_LOG_MODE:-0640}
QICO_SECRET_MODE=${QICO_SECRET_MODE:-0600}
QICO_MASTER_LOG=${QICO_MASTER_LOG:-${QICO_LOG_DIR}/master.log}
QICO_SESSION_LOG=${QICO_SESSION_LOG:-${QICO_LOG_DIR}/qico.log}

install_owned_dir() {
    install -d -o "$QICO_USER" -g "$QICO_GROUP" -m "$QICO_DIR_MODE" "$@"
}

install_owned_dir \
    "$QICO_RUN_DIR" \
    "$QICO_LOG_DIR" \
    "$QICO_SPOOL_DIR"

for spool_subdir in $QICO_SPOOL_SUBDIRS; do
    install_owned_dir "$QICO_SPOOL_DIR/$spool_subdir"
done

password_source=$QICO_PASSWORD_FALLBACK
if [ -f "$QICO_PASSWORD_SOURCE" ]; then
    password_source=$QICO_PASSWORD_SOURCE
fi
install -o "$QICO_USER" -g "$QICO_GROUP" -m "$QICO_SECRET_MODE" \
    "$password_source" "$QICO_PASSWORD_FILE"

touch "$QICO_MASTER_LOG" "$QICO_SESSION_LOG"
chown "$QICO_OWNER" "$QICO_MASTER_LOG" "$QICO_SESSION_LOG"
chmod "$QICO_LOG_MODE" "$QICO_MASTER_LOG" "$QICO_SESSION_LOG"

if grep -Fq "$QICO_PASSWORD_PLACEHOLDER" "$QICO_PASSWORD_FILE"; then
    echo >&2 "WARNING: password placeholder found in $QICO_PASSWORD_FILE"
fi

chown -R "$QICO_OWNER" "$QICO_SPOOL_DIR" "$QICO_LOG_DIR"

chpst -u "$QICO_OWNER" "$QICO_BIN" -t
exec "$@"
