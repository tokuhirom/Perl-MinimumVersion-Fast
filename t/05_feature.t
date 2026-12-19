use strict;
use warnings;
use Test::More;

use Perl::MinimumVersion::Fast;

for (
    ['use feature;',                          '5.010'],
    ['use feature "say";',                    '5.010'],
    ["use feature 'say';",                    '5.010'],
    ['use feature "unicode_strings";',        '5.012'],
    ['use feature "fc";',                     '5.016'],
    ["use feature 'lexical_subs';",           '5.018'],
    ["use feature 'signatures';",             '5.020'],
    ["use feature 'postderef';",              '5.020'],
    ["use feature 'bitwise';",                '5.022'],
    ["use feature 'refaliasing';",            '5.022'],
    ["use feature 'declared_refs';",          '5.026'],
    ["use feature 'isa';",                    '5.032'],
    ["use feature 'try';",                    '5.034'],
    ["use feature 'defer';",                  '5.036'],
    ["use feature 'class';",                  '5.038'],
    ["use feature 'keyword_any';",            '5.042'],
    ["use feature 'say', 'try';",             '5.034'],
    ['use feature qw(say isa state);',        '5.032'],
    ["use feature ':5.26';",                  '5.026'],
    ["use feature 'unknown_feature';",        '5.010'],
    ["use experimental 'signatures';",        '5.020'],
    ['use experimental qw(isa defer);',       '5.036'],
    ["use experimental 'regex_sets';",        '5.006'],
) {
    my ($src, $expected) = @$_;
    my $p = Perl::MinimumVersion::Fast->new(\$src);
    is($p->minimum_version, $expected, $src);
}

done_testing;
