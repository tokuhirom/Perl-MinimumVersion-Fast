use strict;
use warnings;
use Test::More;

use Perl::MinimumVersion::Fast;

my @chained = (
    '10 < $a < 40 and exit 0',
    '$a <= $b < $c',
    '$x lt $y le $z',
    '$x == $y != $z',
    '$x eq $y ne $z',
    '0 < f($x) < 10',
    '0 < $h{a}[1] + 1 < $o->size',
    'if ($min < $x < $max) { 1 }',
);
for my $src (@chained) {
    my $p = Perl::MinimumVersion::Fast->new(\$src);
    is($p->minimum_version, '5.032', "chained: $src");
}

my @not_chained = (
    '$a < $b && $b < $c',
    '$a < $b == $c',
    '$a == $b < $c',
    '($a < $b) < $c',
    '$a < $b ? 1 : $c < $d',
    '$a < $b, $c < $d',
    '[$a < $b], $c < $d',
    '$a < $b; $c < $d',
    '$a <=> $b',
    'my $line = scalar <$fh>;',
    'return <$fh>;',
    '$a eq "x" || $a eq "y"',
    '$x == 1; die "oops" if $x == 2',
);
for my $src (@not_chained) {
    my $p = Perl::MinimumVersion::Fast->new(\$src);
    is($p->minimum_version, '5.006', "not chained: $src");
}

done_testing;
