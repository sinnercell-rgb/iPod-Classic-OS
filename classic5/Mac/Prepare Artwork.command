#!/bin/bash
# Create a separate personalized copy on the Mac. Never write to the iPod.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
umask 077
cd "$(dirname "$0")/.."
[[ "$(pwd -P)" != /Volumes/* && "$HOME" != /Volumes/* ]] || exit 1
shasum -a 256 -c Firmware.sha256 >/dev/null
folder=$(osascript -e 'POSIX path of (choose folder with prompt "Choose a folder containing 1.jpg, 2.jpg, 3.jpg and 4.jpg")')
work=$(mktemp -d "$HOME/Classic6-Art-XXXXXX")
for n in 1 2 3 4; do
    sips -z 240 240 -s format bmp "$folder/$n.jpg" --out "$work/$n.bmp" >/dev/null
done
/usr/bin/perl - "$work" <<'PERL'
use strict;
use warnings;
my $dir=shift;
my $pixels='';
for my $n (reverse 1..4) {
    open my $in,'<:raw',"$dir/$n.bmp" or die $!;
    local $/;
    my $b=<$in>;
    my ($off,$dib,$w,$h,$planes,$bits,$compression)=unpack('x10 V V V l< v v V',$b);
    die "Unsupported BMP" unless substr($b,0,2) eq 'BM' && $dib>=40 && $w==240 && abs($h)==240 && $planes==1 && ($bits==24 || $bits==32) && !$compression;
    my $stride=$w*$bits/8;
    die "Short BMP" if length($b)<$off+240*$stride;
    for my $i (0..239) {
        my $r=substr($b,$off+($h<0?239-$i:$i)*$stride,$stride);
        $r =~ s/(...)./$1/gs if $bits==32;
        $pixels.=$r;
    }
}
open my $out,'>:raw',"$dir/carousel.bmp" or die $!;
print $out pack('a2 V v v V V V V v v V6','BM',54+length($pixels),0,0,54,40,240,960,1,24,0,length($pixels),0,0,0,0),$pixels;
close $out or die $!;
PERL
[[ $(wc -c <"$work/carousel.bmp") -eq 691254 ]]
ditto .rockbox "$work/.rockbox"
mv "$work/carousel.bmp" "$work/.rockbox/wps/Classic6/carousel.bmp"
echo "Use the .rockbox in $work as the source for step 3. The original package is unchanged."
open "$work"
