#!/bin/bash
# Plex SMB Mount Keeper - Ensures syn2.local:/Plex stays mounted at /Volumes/Plex

set -euo pipefail

readonly NAS_HOST="syn2.local"
readonly SHARE_NAME="Plex"
readonly MOUNT_POINT="/Volumes/Plex"
readonly SMB_PORT=445
readonly CHECK_INTERVAL=60
readonly CONNECT_TIMEOUT=5
readonly IO_TIMEOUT=10
readonly MAX_RETRY_BACKOFF=300

CONSECUTIVE_FAILURES=0
LAST_STATE=""
NAS_WAS_REACHABLE=true
LAST_NOTIFICATION=0

log_info() {
    local msg="$1"
    logger -t "plex-mount-keeper" -p user.info "$msg"
    echo "$(date '+%Y-%m-%d %H:%M:%S') [INFO] $msg"
}

log_error() {
    local msg="$1"
    logger -t "plex-mount-keeper" -p user.error "$msg"
    echo "$(date '+%Y-%m-%d %H:%M:%S') [ERROR] $msg" >&2
}

# macOS Native: System notification for persistent failures
notify_user() {
    local title="$1"
    local message="$2"
    
    # Throttle notifications to once per hour
    local now
    now=$(date +%s)
    if (( now - LAST_NOTIFICATION < 3600 )); then
        return
    fi
    LAST_NOTIFICATION=$now
    
    osascript -e "display notification \"$message\" with title \"$title\" subtitle \"Plex SMB Mount Keeper\"" 2>/dev/null || true
}

is_nas_reachable() {
    dscacheutil -q host -a name "$NAS_HOST" >/dev/null 2>&1 || return 1
    nc -z -w "$CONNECT_TIMEOUT" "$NAS_HOST" "$SMB_PORT" >/dev/null 2>&1 || return 1
    return 0
}

is_mount_usable() {
    timeout "$IO_TIMEOUT" ls "$MOUNT_POINT" >/dev/null 2>&1
}

get_mount_state() {
    local mount_info
    mount_info=$(mount | grep " ${MOUNT_POINT} " 2>/dev/null || true)
    
    if [[ -z "$mount_info" ]]; then
        echo "missing"
        return
    fi
    
    if ! echo "$mount_info" | grep -q "smbfs"; then
        echo "incorrect"
        return
    fi
    
    # Match: //user@SYN2._smb._tcp.local/Plex or //user@syn2.local/Plex
    if ! echo "$mount_info" | grep -qi "syn2.*/${SHARE_NAME} "; then
        echo "incorrect"
        return
    fi
    
    if ! is_mount_usable; then
        echo "broken"
        return
    fi
    
    echo "healthy"
}

mount_share() {
    log_info "Mounting ${NAS_HOST}:/${SHARE_NAME} to ${MOUNT_POINT}"
    
    if [[ ! -d "$MOUNT_POINT" ]]; then
        if ! mkdir -p "$MOUNT_POINT" 2>/dev/null; then
            log_error "Failed to create mount point $MOUNT_POINT"
            return 1
        fi
    fi
    
    # soft mount: faster timeout recovery on stale connections
    local mount_output
    if mount_output=$(mount -t smbfs -o soft "//${NAS_HOST}/${SHARE_NAME}" "$MOUNT_POINT" 2>&1); then
        log_info "Successfully mounted $MOUNT_POINT"
        return 0
    else
        log_error "Failed to mount $MOUNT_POINT: $mount_output"
        return 1
    fi
}

safe_unmount() {
    log_info "Unmounting $MOUNT_POINT"
    
    if diskutil unmount "$MOUNT_POINT" >/dev/null 2>&1; then
        log_info "Unmount successful"
        sleep 1
        return 0
    fi
    
    log_info "Gentle unmount failed, trying force unmount"
    
    if diskutil unmount force "$MOUNT_POINT" >/dev/null 2>&1; then
        log_info "Force unmount successful"
        sleep 1
        return 0
    fi
    
    log_error "All unmount attempts failed for $MOUNT_POINT"
    return 1
}

handle_mount_failure() {
    ((CONSECUTIVE_FAILURES++))
    
    local backoff=$((CHECK_INTERVAL * CONSECUTIVE_FAILURES))
    if ((backoff > MAX_RETRY_BACKOFF)); then
        backoff=$MAX_RETRY_BACKOFF
    fi
    
    # Notify user after 5 consecutive failures
    if (( CONSECUTIVE_FAILURES >= 5 )); then
        notify_user "Plex Mount Issues" "Failed to mount Plex share after $CONSECUTIVE_FAILURES attempts"
    fi
    
    log_info "Mount operation failed, backing off for ${backoff}s (failure #$CONSECUTIVE_FAILURES)"
    sleep "$backoff"
}

reset_backoff() {
    if ((CONSECUTIVE_FAILURES > 0)); then
        log_info "Mount recovered after $CONSECUTIVE_FAILURES consecutive failures"
        # Notify recovery if it was failing before
        if (( CONSECUTIVE_FAILURES >= 5 )); then
            notify_user "Plex Mount Recovered" "Plex share is now accessible"
        fi
    fi
    CONSECUTIVE_FAILURES=0
}

check_for_duplicates() {
    local duplicates
    duplicates=$(ls -d /Volumes/Plex[-\ ][0-9]* 2>/dev/null || true)
    
    if [[ -n "$duplicates" ]]; then
        log_info "WARNING: Duplicate mounts detected (ignoring): $duplicates"
    fi
}

handle_state() {
    local state="$1"
    
    if [[ "$state" != "$LAST_STATE" ]]; then
        log_info "Mount state changed: ${LAST_STATE:-initial} -> $state"
        LAST_STATE="$state"
    fi
    
    case "$state" in
        healthy)
            reset_backoff
            ;;
        missing)
            if mount_share; then
                reset_backoff
            else
                handle_mount_failure
            fi
            ;;
        incorrect)
            log_info "Incorrect mount detected, remounting"
            if safe_unmount && mount_share; then
                reset_backoff
            else
                handle_mount_failure
            fi
            ;;
        broken)
            log_info "Broken mount detected, forcing recovery"
            if safe_unmount && mount_share; then
                reset_backoff
            else
                handle_mount_failure
            fi
            ;;
        *)
            log_error "Unknown state: $state"
            ;;
    esac
}

main_loop() {
    log_info "Plex Mount Keeper started - macOS Native Tool"
    log_info "Monitoring ${NAS_HOST}:/${SHARE_NAME} -> ${MOUNT_POINT}"
    
    while true; do
        check_for_duplicates
        
        if is_nas_reachable; then
            if [[ "$NAS_WAS_REACHABLE" == false ]]; then
                log_info "NAS is now reachable"
                NAS_WAS_REACHABLE=true
            fi
            
            local state
            state=$(get_mount_state)
            handle_state "$state"
        else
            if [[ "$NAS_WAS_REACHABLE" == true ]]; then
                log_info "NAS is unreachable, waiting..."
                NAS_WAS_REACHABLE=false
            fi
        fi
        
        sleep "$CHECK_INTERVAL"
    done
}

cleanup() {
    log_info "Plex Mount Keeper shutting down"
    exit 0
}

trap cleanup SIGTERM SIGINT SIGHUP

main_loop