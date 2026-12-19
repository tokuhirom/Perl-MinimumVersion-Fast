use strict;
use warnings;
use Test::More;

use Perl::MinimumVersion::Fast;

for (
    # signatures
    ['sub f ($x, $y) { }',                            '5.020'],
    ['sub f ($x = 5, @rest) { }',                     '5.020'],
    ['my $f = sub ($x) { };',                         '5.020'],
    ['sub f ($$;@) { }',                              '5.006'],
    ['sub f () { 1 }',                                '5.006'],
    ['sub f :prototype($) { }',                       '5.020'],
    # <<>>
    ['while (<<>>) { print }',                        '5.022'],
    ['my $x = 1 << 2;',                               '5.006'],
    # <<~
    [qq{my \$s = <<~EOT;\n  a\n  EOT\n},              '5.026'],
    [qq{my \$s = <<~"EOT";\n  a\n  EOT\n},            '5.026'],
    [qq{my \$s = <<EOT;\na\nEOT\n},                   '5.006'],
    ['my $x = $y << ~$z;',                            '5.006'],
    # isa
    ['if ($obj isa Foo::Bar) { }',                    '5.032'],
    ['$obj->isa("Foo")',                              '5.006'],
    ['my %h = (isa => 1); $h{isa}',                   '5.006'],
    ['UNIVERSAL::isa($x, "Foo")',                     '5.006'],
    # 0o
    ['my $mode = 0o755;',                             '5.034'],
    ['my $mode = 0755;',                              '5.006'],
    # try/catch
    ['try { 1 } catch ($e) { warn $e }',              '5.034'],
    ['try { 1 } catch ($e) { warn $e } finally { }',  '5.036'],
    ['use Try::Tiny; try { 1 } catch { warn $_ } finally { };', '5.006'],
    ['use Syntax::Keyword::Try; try { 1 } catch ($e) { }',     '5.006'],
    ['use Feature::Compat::Try; try { 1 } catch ($e) { }',     '5.006'],
    # defer
    ['{ defer { close $fh } }',                       '5.036'],
    ['use Syntax::Keyword::Defer; { defer { 1 } }',   '5.006'],
    # for my (...)
    ['for my ($k, $v) (%h) { }',                      '5.036'],
    ['foreach my ($a, $b, $c) (@list) { }',           '5.036'],
    ['for my $x (@list) { }',                         '5.006'],
    # ^^, ^^=
    ['my $x = $a ^^ $b;',                             '5.040'],
    ['$x ^^= 1;',                                     '5.042'],
    ['my $x = $a ^ $b;',                              '5.006'],
) {
    my ($src, $expected) = @$_;
    my $p = Perl::MinimumVersion::Fast->new(\$src);
    is($p->minimum_version, $expected, $src);
}

done_testing;
