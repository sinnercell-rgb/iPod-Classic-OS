#!/bin/bash
# Fetch a single Athens forecast. Only the matching iPod snapshot is written.
set -eu
shopt -s nullglob
targets=()
for info in /Volumes/*/.rockbox/rockbox-info.txt; do
    if [[ $# -gt 0 && "${info%/.rockbox/*}" != "$1" ]]; then continue; fi
    if grep -qx 'Target: ipodvideo' "$info" && [[ -f "${info%/*}/rocks/apps/weather.rock" ]]; then
        targets+=("${info%/*}")
    fi
done
if [[ ${#targets[@]} != 1 ]]; then
    echo "Connect exactly one iPod Video with Classic Weather installed. No data changed."
    exit 1
fi
root=${targets[0]}
echo "Updating Athens on ${root%/*}"
url='https://api.open-meteo.com/v1/forecast?latitude=37.9838&longitude=23.7275&timezone=Europe%2FAthens&forecast_days=5&current=temperature_2m,weather_code&daily=temperature_2m_max,temperature_2m_min,weather_code'
data=$(/usr/bin/curl --fail --silent --show-error --max-time 25 --retry 1 "$url")
forecast=$(/usr/bin/osascript -l JavaScript - "$data" <<'JS'
function run(argv) {
    var a=JSON.parse(argv[0]), c=a.current, d=a.daily;
    function temp(t){
        if(typeof t!=="number" || t < -90 || t > 70) throw Error("Incomplete temperature");
        return Math.round(t);
    }
    function label(n){
        if(typeof n!=="number" || n<0 || n>99) throw Error("Incomplete weather code");
        if(n<4) return ["Clear","Mostly clear","Partly cloudy","Overcast"][n];
        if(n<50)return "Fog";
        if(n<60)return "Drizzle";
        if(n<70)return "Rain";
        if(n<80)return "Snow";
        if(n<85)return "Showers";
        if(n<90)return "Snow";
        return "Storms";
    }
    if(!/^\d{4}-\d\d-\d\dT\d\d:\d\d$/.test(c.time) || d.time[0]!==c.time.slice(0,10)) throw Error("Missing date");
    var rows=["CLASSIC-ATHENS-1","As of "+c.time.replace("T","  "),temp(c.temperature_2m)+" C    "+label(c.weather_code)];
    for(var i=0;i<5;i++){
        var dt=d.time[i];
        if(!/^\d{4}-\d\d-\d\d$/.test(dt)) throw Error("Missing day");
        rows.push(dt.slice(8)+"/"+dt.slice(5,7)+"   "+label(d.weather_code[i])+"   "+temp(d.temperature_2m_max[i])+" / "+temp(d.temperature_2m_min[i])+" C");
    }
    rows.push("Open-Meteo.com   High / Low");
    return rows.join("\n");
}
JS
)
[[ "$forecast" == CLASSIC-ATHENS-1* ]]
tmp=$(mktemp "$root/athens-weather.XXXXXX")
trap 'rm -f "$tmp"' EXIT
printf '%s\n' "$forecast" > "$tmp"
mv -f "$tmp" "$root/athens-weather.txt"
echo "Forecast saved. Eject your iPod and open Weather."
