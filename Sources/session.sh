set -u
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
umask 077
cd / || exit 1
tunnel() {
  local a b
  a="$(route -n get 1.1.1.1 2>/dev/null | awk '/interface:/ {print $2; exit}')"
  b="$(route -n get 208.67.222.222 2>/dev/null | awk '/interface:/ {print $2; exit}')"
  [[ "$a" == utun* && "$a" == "$b" ]]
}
dns() {
  local id key server gateway current out localip remoteip
  id="$(ipconfig getsummary feth0 2>/dev/null | awk '$1=="ServiceID" && $3 !~ /^LINKLOCAL-/ {print $3; exit}')"
  [[ "$id" =~ ^[0-9A-Fa-f-]{36}$ || "$id" == DHCP-feth0 ]] || return 1
  key="State:/Network/Service/$id"
  echo "show $key/IPv4" | scutil | grep -Eq '^[[:space:]]*InterfaceName : feth0$' || return 1
  server=198.18.0.2
  current="$(echo "show $key/DNS" | scutil | awk '$1=="0" && $2==":" {print $3; exit}')"
  [[ "$current" != "$server" ]] || return 0
  gateway="$(ipconfig getoption feth0 router 2>/dev/null | head -1)"
  [[ "$gateway" =~ ^[0-9.]+$ && "$gateway" == "$current" ]] || return 1
  tunnel && route -n get "$server" | grep -q 'interface: utun' || return 1
  localip="$(dig @127.0.0.1 -p 1053 +time=2 +tries=1 +short www.youtube.com A | head -1)"
  [[ "$localip" == 198.18.* ]] || return 1
  remoteip="$(dig @"$server" +time=2 +tries=1 +short www.youtube.com A | head -1)"
  [[ "$remoteip" == "$localip" ]] || return 1
  echo "show $key/IPv4" | scutil | grep -Eq '^[[:space:]]*InterfaceName : feth0$' || return 1
  scutil >/dev/null <<SC
get $key/DNS
d.remove ServerAddresses
d.add ServerAddresses * $server
set $key/DNS
quit
SC
  echo "show $key/DNS" | scutil | grep -Fq "0 : $server"
}
hashOk() { [[ "$(shasum -a 256 "$1" | awk '{print $1}')" == "$2" ]]; }
if [[ "$1" == verify ]]; then
  hashOk "$2" "$4" && hashOk "$3" "$5" && echo VERIFIED
  exit
fi
[[ "$1" == start && "$6" =~ ^[1-9][0-9]+$ ]] || exit 1
owner="$6"
token="$7"
alive() { [[ -f "$token" ]] && kill -0 "$owner" 2>/dev/null; }
alive || { echo STOP; exit; }
# Stage private copies before verification. Do not execute code from a writable app directory as root.
stage="$(mktemp -d /private/tmp/oppo-usb.XXXXXXXX)" || exit 1
driver="$stage/Helpers/tetherkit-usb"
lib="$stage/Frameworks/libusb-1.0.0.dylib"
cleanup() {
  /bin/rm -f "$driver" "$lib"
  /bin/rmdir "$stage/Helpers" "$stage/Frameworks" "$stage" 2>/dev/null || true
}
trap cleanup EXIT
mkdir "$stage/Helpers" "$stage/Frameworks" || exit 1
/bin/cat "$2" > "$driver" && /bin/cat "$3" > "$lib" || exit 1
hashOk "$driver" "$4" && hashOk "$lib" "$5" || { echo HASH; exit; }
chmod 500 "$driver" "$lib" || exit 1

if ifconfig feth0 >/dev/null 2>&1 || pgrep -x droidtether >/dev/null; then echo BUSY; exit; fi
if [[ "$8" == tun ]]; then tunnel || { echo TUN; exit; }; fi
"$driver" --list --vid 22d9 --lang en 2>&1 | grep -qi '22d9:' || { echo PHONE; exit; }
"$driver" --lang en --vid 22d9 --no-color --max-tx-packets 1 --stats 0 >/dev/null 2>&1 &
child=$!
stop_usb() {
  trap - EXIT INT TERM HUP
  if kill -0 "$child" 2>/dev/null; then kill -TERM "$child" 2>/dev/null; fi
  wait "$child" 2>/dev/null || true
  cleanup
}
trap stop_usb EXIT
trap 'exit 0' INT TERM HUP
seen=0
next=0
while alive && kill -0 "$child" 2>/dev/null; do
  if (( SECONDS >= next )); then
    ip="$(ipconfig getifaddr feth0 2>/dev/null)"
    if [[ -n "$ip" && "$ip" != 169.254.* ]]; then
      seen=1
      if [[ "$8" != tun ]] || dns; then next=$((SECONDS+30)); else next=$((SECONDS+6)); fi
    elif (( SECONDS > 40 && seen == 0 )); then echo DHCP; exit; fi
  fi
  sleep 1
done
if alive; then echo ENDED; else echo STOP; fi
