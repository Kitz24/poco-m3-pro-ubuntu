#!/bin/bash
# Tests charge-guard against a pretend battery and charger. Runs on any computer; dash = the phone's sh.
G=$(dirname "$0")/../../rootfs/overlay/usr/lib/poco/charge-guard; T=$(mktemp -d); trap 'rm -rf -- "$T"' EXIT
mkdir -p "$T/battery" "$T/mt6360-chg.4.auto"; B=$T/battery; I=$T/iio/d1; mkdir -p "$I"; echo vbat > "$I/in_voltage4_label"; echo 0 > "$I/in_voltage4_offset"; echo 1250 > "$I/in_voltage4_scale"; export POCO_IIO=$T/iio POCO_PAUSE=0
mv() { echo $(($1 * 1000 / 1250)) > "$I/in_voltage4_raw"; }; mv 4000; S=$T/mt6360-chg.4.auto/charge_behaviour; bad=0 n=0
good() { cp "$(dirname "$G")/../../../etc/poco/charging.conf" "$T/conf"; }
# t NAME PERCENT TEMP(tenths, - = unreadable) NOW EXPECTED
t() { n=$((n+1)); [ "$2" = - ] && rm -f "$B/capacity" || echo "$2" > "$B/capacity"; [ "$3" = - ] && rm -f "$B/temp" || echo "$3" > "$B/temp"
  if [ "$4" = auto ]; then echo '[auto] inhibit-charge' > "$S"; else echo 'auto [inhibit-charge]' > "$S"; fi
  out=$(POCO_PS=$T POCO_CONF=$T/conf ${SH_UNDER_TEST:-dash} "$G" once 2>&1); r=$(cat "$S")
  case $r in '[auto]'*|auto) r=auto;; *) r=paused;; esac
  [ "$r" = "$5" ] && echo "ok   $1" || { echo "FAIL $1: $r instead of $5 | $out"; bad=1; }; }
good
t "61 % charges" 61 350 auto auto;            t "79 % still charges" 79 350 auto auto
t "80 % stops" 80 350 auto paused;            t "95 % stops" 95 350 auto paused
t "79 % after a stop stays paused" 79 350 paused paused; t "76 % stays paused" 76 350 paused paused
t "75 % starts again" 75 350 paused auto;     t "57.9 C charges" 50 579 auto auto
t "58 C stops" 50 580 auto paused;            t "50 C stays paused" 50 500 paused paused
t "48 C stays paused" 50 480 paused paused;   t "47.9 C starts again" 50 479 paused auto
t "0 C stops" 50 0 auto paused;               t "-5 C stops" 50 -50 auto paused
t "2 C stays paused" 50 20 paused paused;     t "3.1 C starts again" 50 31 paused auto
t "no temperature stops" 50 - auto paused;    t "no percentage stops" - 350 auto paused
t "nonsense temperature stops" 50 abc auto paused; t "hot and full stays paused" 90 500 paused paused
sed -i 's/^STOP_AT=.*/STOP_AT=60 # test/; s/^START_AT=.*/ START_AT = 50/' "$T/conf"
t "own limit 60 stops at 60" 60 350 auto paused; t "own limit: 55 stays paused" 55 350 paused paused; t "own limit: 50 starts" 50 350 paused auto
good; sed -i 's/^STOP_AT=.*/STOP_AT=100/' "$T/conf"; t "100: 99 % charges" 99 350 auto auto
for x in 's/^STOP_AT=.*/STOP_AT=abc/' 's/^STOP_AT=.*/STOP_AT=70/' 's/^STOP_AT=.*/STOP_AT=/' 's/^HOT_STOP=.*/HOT_STOP=90/' '/^HOT_START/d' 's/^STOP_AT=.*/STOP_AT=101/' 's/^HOT_START=.*/HOT_START=08/' '/^LOW_MV/d'; do
  good; sed -i "$x" "$T/conf"; t "wrong file ($x): standard limits charge" 50 350 paused auto; t "  and still stop at 80" 80 350 auto paused; done
rm "$T/conf"; t "missing file: standard limits charge" 50 350 paused auto; t "missing file: hot stops" 50 590 auto paused
POCO_DEFAULT=/none t "no limits at all stops" 50 350 auto paused; good
t "blind but 20 % charges" 20 - paused auto; t "blind at 21 % stays paused" 21 - paused paused; t "blind, charging on to 30 %" 30 - auto auto; t "blind, 31 % stops" 31 - auto paused
mv 3650; t "battery driver gone, 3.65 V charges" - - paused auto; t "percentage stuck at 90, 3.65 V charges" 90 350 paused auto; t "empty but hot stays paused" 90 500 paused paused
mv 3850; t "driver gone, 3.85 V keeps charging" - - auto auto; t "driver gone, 3.85 V does not start" - - paused paused; mv 3950; t "driver gone, 3.95 V stops" - - auto paused
echo 0 > "$I/in_voltage4_raw"; t "broken voltage does not count as empty" - - paused paused; mv 4000
H=$T/mt6360-chg.4.auto/health; echo "Safety timer expire" > "$H"; t "time limit reached: goes on" 50 350 auto auto; case $out in *"started again"*) echo "ok   time limit: restarted";; *) echo "FAIL time limit: $out"; bad=1;; esac
t "time limit but blind: not restarted" 15 - auto auto; case $out in *"started again"*) echo "FAIL blind restart"; bad=1;; *) echo "ok   blind: chip's limit stays";; esac; echo Good > "$H"
cmp -s "$(dirname "$G")/charging.default" "$(dirname "$G")/../../../etc/poco/charging.conf" && echo "ok   both limit files are the same" || { echo "FAIL default file differs"; bad=1; }
# running for a while: a file broken later keeps the last good limits; the log says each thing once
good; echo '[auto] inhibit-charge' > "$S"; echo 50 > "$B/capacity"; echo 350 > "$B/temp"
POCO_PS=$T POCO_CONF=$T/conf POCO_EVERY=0.1 ${SH_UNDER_TEST:-dash} "$G" > "$T/log" 2>&1 & p=$!; sleep .6; echo STOP_AT=x > "$T/conf"; sleep .6; n1=$(cat "$S"); echo 85 > "$B/capacity"; sleep .6; n2=$(cat "$S"); kill $p
[ "$n1" = '[auto] inhibit-charge' ] && [ "$n2" = inhibit-charge ] && echo "ok   broken later: last good limits" || { echo "FAIL broken later: $n1 / $n2"; bad=1; }
[ "$(grep -c 'allowed up to' "$T/log")" = 2 ] && echo "ok   log is short" || { echo "FAIL log"; bad=1; }; cat "$T/log"
echo 'auto [inhibit-charge]' > "$S"; SERVICE_RESULT=signal POCO_PS=$T ${SH_UNDER_TEST:-dash} "$G" off; grep -q '\[inh' "$S" && echo "ok   a crash does not start charging" || { echo "FAIL crash"; bad=1; }
POCO_PS=$T ${SH_UNDER_TEST:-dash} "$G" off; [ "$(cat "$S")" = auto ] && echo "ok   off gives charging back" || { echo "FAIL off"; bad=1; }
echo "$n single cases, bad=$bad"; exit $bad
