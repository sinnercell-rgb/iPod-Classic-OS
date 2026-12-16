# SPDX-License-Identifier: GPL-2.0-or-later
# Read-only Apple database importer for uncompressed iPod Video iTunesDB.
use strict;
use warnings;
use Encode qw(decode encode FB_CROAK);
use Fcntl qw(O_WRONLY O_CREAT O_EXCL);
my ($src,$dst)=@ARGV;
die "Expected iTunesDB and new output path\n" unless @ARGV==2;
open my $in,'<:raw',$src or die "Cannot open iTunesDB: $!\n";
my $size=-s $in;
die "Unsupported database size\n" unless $size>=24 && $size<=268435456;
my $db;
read($in,$db,$size)==$size or die "Short database read\n";
close $in;
sub u32 { unpack('V',substr($db,$_[0],4)) }
sub chunk {
    my ($p,$limit,$id,$min)=@_;
    die "Unsupported or incomplete $id at $p\n"
        if $p+$min>$limit || substr($db,$p,4) ne $id;
    my ($h,$len)=(u32($p+4),u32($p+8));
    die "Invalid $id length\n" if $h<$min || $len<$h || $p+$len>$limit;
    return ($p+$h,$p+$len);
}
sub field {
    my ($s,$limit)=@_;
    my $b=encode('UTF-8',$s//'');
    if(length($b)>=$limit) {
        my $n=$limit-1;
        --$n while $n && (ord(substr($b,$n,1))&192)==128;
        $b=substr($b,0,$n);
    }
    return pack("a$limit",$b);
}
my ($p,$end)=chunk(0,$size,'mhbd',24);
my $sections=u32(20);
die "Invalid section count\n" if $sections>1024;
my (%records,%ambiguous);
for (1..$sections) {
    my ($q,$stop)=chunk($p,$end,'mhsd',16);
    my $section=u32($p+12);
    $p=$stop;
    next unless $section==1;
    die "Missing music list\n" unless $q+12<=$stop && substr($db,$q,4) eq 'mhlt';
    my ($head,$count)=(u32($q+4),u32($q+8));
    die "Invalid music list\n" if $head<12 || $q+$head>$stop || $count>100000;
    $q+=$head;
    for (1..$count) {
        my ($r,$next)=chunk($q,$stop,'mhit',40);
        my ($tags,$bytes)=(u32($q+12),u32($q+36));
        $q=$next;
        die "Bad field count\n" if $tags>4096;
        my %tag;
        for (1..$tags) {
            my ($value,$after)=chunk($r,$next,'mhod',16);
            my $type=u32($r+12);
            $r=$after;
            next unless ($type>=1 && $type<=4) || $type==22;
            die "Truncated text\n" if $value+16>$after;
            my ($kind,$len)=(u32($value),u32($value+4));
            die "Invalid text length\n" if $len>$after-$value-16 || $len>1048576;
            my $raw=substr($db,$value+16,$len);
            my $s=eval {decode($kind==2?'UTF-8':'UTF-16LE',$raw,FB_CROAK)};
            next unless defined $s;
            $s=~s/^\x{feff}//;
            $s=~s/\0+$//;
            $s=~s/[\x00-\x1f]/ /g;
            $s=~s/^\s+|\s+$//g;
            $tag{$type}=$s if length $s;
        }
        my $path=lc($tag{2}//'');
        $path=~tr|:|/|;
        $path="/$path" unless $path=~m{^/};
        next unless $path=~m{\A/ipod_control/music/f[0-9]+/[a-z0-9_-]+\.[a-z0-9]+\z} && length($path)<100;
        next unless defined $tag{1} || defined $tag{3} || defined $tag{4};
        # Pack a distinct album artist after the artist's NUL when it fits.
        my $artists=field($tag{4},96);
        my $used=index($artists,"\0")+1;
        if ($used<95 && defined $tag{22} && $tag{22} ne ($tag{4}//'')) {
            substr($artists,$used)=field($tag{22},96-$used);
        }
        my $row=pack('a8Va100','COS6NAM2',$bytes,$path).field($tag{1},176).$artists.field($tag{3},128);
        $ambiguous{$path}=1 if exists $records{$path} && $records{$path} ne $row;
        $records{$path}=$row;
    }
}
delete @records{keys %ambiguous};
my $total=scalar keys %records;
die "No usable Apple track records. No firmware changed.\n" unless $total;
my $slots=2*$total+1;
my @table;
for my $path (sort keys %records) {
    my $hash=5381;
    $hash=($hash*33+$_)&0xffffffff for unpack('C*',$path);
    my $idx=$hash%$slots;
    my $probe=0;
    while (defined $table[$idx]) {
        die "Too many index collisions\n" if ++$probe>=32;
        $idx=($idx+1)%$slots;
    }
    $table[$idx]=$records{$path};
}
sysopen(my $out,$dst,O_WRONLY|O_CREAT|O_EXCL,0600) or die "Cannot create index: $!\n";
binmode $out;
for (0..$slots-1) { print $out ($table[$_]//("\0"x512)) or die "Write failed\n"; }
close $out or die "Index incomplete\n";
die "Incorrect index length\n" unless -s $dst == $slots*512;
print "$total Apple track paths indexed. ",scalar(keys %ambiguous)," conflicting paths skipped.\n";
