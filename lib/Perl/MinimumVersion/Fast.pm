package Perl::MinimumVersion::Fast;
use 5.008005;
use strict;
use warnings;

use version ();

use Compiler::Lexer 0.13;
use List::Util qw(max);

our $VERSION = "0.22";

my $MIN_VERSION   = version->new('5.006');
my $VERSION_5_042 = version->new('5.042');
my $VERSION_5_040 = version->new('5.040');
my $VERSION_5_036 = version->new('5.036');
my $VERSION_5_034 = version->new('5.034');
my $VERSION_5_032 = version->new('5.032');
my $VERSION_5_026 = version->new('5.026');
my $VERSION_5_022 = version->new('5.022');
my $VERSION_5_020 = version->new('5.020');
my $VERSION_5_018 = version->new('5.018');
my $VERSION_5_016 = version->new('5.016');
my $VERSION_5_014 = version->new('5.014');
my $VERSION_5_012 = version->new('5.012');
my $VERSION_5_010 = version->new('5.010');
my $VERSION_5_008 = version->new('5.008');

sub new {
    my ($class, $stuff) = @_;

    my $filename;
    my $src;
    if (ref $stuff ne 'SCALAR') {
        $filename = $stuff;
        open my $fh, '<', $filename
            or die "Unknown file: $filename";
        $src = do { local $/; <$fh> };
    } else {
        $filename = '-';
        $src = $$stuff;
    }

    my $lexer = Compiler::Lexer->new($filename);
    my @tokens = $lexer->tokenize($src);

    my $self = bless { }, $class;
    $self->{minimum_explicit_version} = $self->_build_minimum_explicit_version(\@tokens);
    $self->{minimum_syntax_version}   = $self->_build_minimum_syntax_version(\@tokens);
    $self;
}

sub _build_minimum_explicit_version {
    my ($self, $tokens) = @_;
    my @tokens = map { @$_ } @{$tokens};

    my $explicit_version;
    for my $i (0..@tokens-1) {
        if ($tokens[$i]->{name} eq 'UseDecl' || $tokens[$i]->{name} eq 'RequireDecl') {
            if (@tokens >= $i+1) {
                my $next_token = $tokens[$i+1];
                if ($next_token->{name} eq 'Double' or $next_token->{name} eq 'VersionString') {
                    $explicit_version = max($explicit_version || 0, version->new($next_token->{data}));
                }
            }
        }
    }
    return $explicit_version;
}

# The perl version that added each feature of the feature pragma.
my %FEATURE_VERSION = map { $_->[0] => version->new($_->[1]) } (
    [say                             => '5.010'],
    [state                           => '5.010'],
    [switch                          => '5.010'],
    [unicode_strings                 => '5.012'],
    [array_base                      => '5.016'],
    [current_sub                     => '5.016'],
    [evalbytes                       => '5.016'],
    [fc                              => '5.016'],
    [unicode_eval                    => '5.016'],
    [lexical_subs                    => '5.018'],
    ['experimental::lexical_subs'    => '5.018'],
    [postderef                       => '5.020'],
    [postderef_qq                    => '5.020'],
    [signatures                      => '5.020'],
    [bitwise                         => '5.022'],
    [refaliasing                     => '5.022'],
    [declared_refs                   => '5.026'],
    [indirect                        => '5.032'],
    [isa                             => '5.032'],
    [bareword_filehandles            => '5.034'],
    [multidimensional                => '5.034'],
    [try                             => '5.034'],
    [defer                           => '5.036'],
    [extra_paired_delimiters         => '5.036'],
    [class                           => '5.038'],
    [module_true                     => '5.038'],
    [apostrophe_as_package_separator => '5.042'],
    [keyword_all                     => '5.042'],
    [keyword_any                     => '5.042'],
    [smartmatch                      => '5.042'],
);

# Returns the string arguments of a `use MODULE ...` statement, starting at
# token $start: quoted strings, comma separated, and qw() lists.
sub _import_args {
    my ($tokens, $start) = @_;

    my @args;
    for my $i ($start..@$tokens-1) {
        my $token = $tokens->[$i];
        my $name = $token->name;
        last if $name eq 'SemiColon';
        if ($name eq 'String' || $name eq 'RawString') {
            push @args, $token->data;
        } elsif ($name eq 'RegExp' && $i > $start && $tokens->[$i-1]->name eq 'RegDelim') {
            push @args, grep { length } split /\s+/, $token->data;
        }
    }
    return @args;
}

sub _build_minimum_syntax_version {
    my ($self, $tokens) = @_;
    my @tokens = map { @$_ } @{$tokens};
    my $syntax_version = $MIN_VERSION;

    my $test = sub {
        my ($reason, $version) = @_;
        $syntax_version = max($syntax_version, $version);
        push @{$self->{version_markers}->{$version}}, $reason;
    };

    # Run this before the main loop below: its stacked file test check can
    # autovivify an undef element at the end of @tokens.
    if (_has_chained_comparison(\@tokens)) {
        $test->('chained comparisons' => $VERSION_5_032);
    }
    _check_modern_syntax(\@tokens, $test);

    for my $i (0..@tokens-1) {
        my $token = $tokens[$i];
        if ($token->{name} eq 'ToDo') {
            # ... => 5.12
            $test->('yada-yada-yada operator(...)' => $VERSION_5_012);
        } elsif ($token->{name} eq 'Package') {
            if (@tokens > $i+2 && $tokens[$i+1]->name eq 'Class') {
                my $number = $tokens[$i+2];
                if ($number->{name} eq 'Int' || $number->{name} eq 'Double' || $number->{name} eq 'VersionString') {
                    # package NAME VERSION; => 5.012
                    $test->('package NAME VERSION' => $VERSION_5_012);

                    if (@tokens > $i+3 && $tokens[$i+3]->{name} eq 'LeftBrace') {
                        $test->('package NAME VERSION BLOCK' => $VERSION_5_014);
                    }
                } elsif ($tokens[$i+2]->{name} eq 'LeftBrace') {
                    $test->('package NAME BLOCK' => $VERSION_5_014);
                }
            }
        } elsif ($token->{name} eq 'UseDecl' || $token->{name} eq 'RequireDecl') {
            if (@tokens >= $i+1) {
                # use feature => 5.010
                my $next_token = $tokens[$i+1];
                if ($next_token->{data} eq 'feature') {
                    my $ver = $VERSION_5_010;
                    for my $arg (_import_args(\@tokens, $i+2)) {
                        if ($arg =~ /\A:5\.([0-9]+)\z/) {
                            $ver = max($ver, version->new("v5.$1"));
                        } elsif (my $feature_ver = $FEATURE_VERSION{$arg}) {
                            $ver = max($ver, $feature_ver);
                        }
                    }
                    $test->('use feature' => $ver);
                } elsif ($next_token->{data} eq 'experimental') {
                    # experimental.pm is on CPAN, but the features it enables
                    # still need a perl that has them.
                    for my $arg (_import_args(\@tokens, $i+2)) {
                        if (my $feature_ver = $FEATURE_VERSION{$arg}) {
                            $test->("use experimental '$arg'" => $feature_ver);
                        }
                    }
                } elsif ($next_token->{data} eq 'utf8') {
                    $test->('utf8 pragma included in 5.6. Broken until 5.8' => $VERSION_5_008);
                }
            }
        } elsif ($token->{name} eq 'DefaultOperator') {
            if ($token->{data} eq '//' && $i >= 1) {
                my $prev_token = $tokens[$i-1];
                unless (
                    ($prev_token->name eq 'BuiltinFunc' && $prev_token->data =~ m{\A(?:split|grep|map)\z})
                    || $prev_token->name eq 'LeftParenthesis') {
                    $test->('// operator' => $VERSION_5_010);
                }
            }
        } elsif ($token->{name} eq 'PolymorphicCompare') {
            if ($token->{data} eq '~~') {
                $test->('~~ operator' => $VERSION_5_010);
            }
        } elsif ($token->{name} eq 'DefaultEqual') {
            if ($token->{data} eq '//=') {
                $test->('//= operator' => $VERSION_5_010);
            }
        } elsif ($token->{name} eq 'GlobalHashVar') {
            if ($token->{data} eq '%-' || $token->{data} eq '%+') {
                $test->('%-/%+' => $VERSION_5_010);
            }
        } elsif ($token->{name} eq 'SpecificValue') {
            # $-{"a"}
            # $+{"a"}
            if ($token->{data} eq '$-' || $token->{data} eq '$+') {
                $test->('%-/%+' => $VERSION_5_010);
            }
        } elsif ($token->{name} eq 'GlobalArrayVar') {
            if ($token->{data} eq '@-' || $token->{data} eq '@+') {
                $test->('%-/%+' => $VERSION_5_010);
            }
        } elsif ($token->{name} eq 'WhenStmt') {
            if ($i >= 1 && (
                       $tokens[$i-1]->{name} ne 'SemiColon'
                    && $tokens[$i-1]->{name} ne 'RightBrace'
                    && $tokens[$i-1]->{name} ne 'LeftBrace'
                )) {
                $test->("postfix when" => $VERSION_5_012);
            } else {
                $test->("normal when" => $VERSION_5_010);
            }
        } elsif ($token->{name} eq 'BuiltinFunc') {
            if ($token->data eq 'each' || $token->data eq 'keys' || $token->data eq 'values') {
                my $func = $token->data;
                if (@tokens >= $i+1) {
                    my $next_token = $tokens[$i+1];
                    if ($next_token->name eq 'GlobalVar' || $next_token->name eq 'Var') {
                        # each $hashref
                        # each $arrayref
                        $test->("$func \$hashref, $func \$arrayref" => $VERSION_5_014);
                    } elsif ($next_token->name eq 'GlobalArrayVar' || $next_token->name eq 'ArrayVar') {
                        $test->("$func \@array" => $VERSION_5_012);
                    }
                }
            }
            if ($token->data eq 'push' || $token->data eq 'unshift' || $token->data eq 'pop' || $token->data eq 'shift' || $token->data eq 'splice') {
                my $func = $token->data;
                if (@tokens >= $i+1) {
                    my $offset = 1;
                    my $next_token;
                    do {
                      $next_token = $tokens[$i+$offset++];
                    } while $next_token->name eq 'LeftParenthesis';
                    if ($next_token->name eq 'GlobalVar' || $next_token->name eq 'Var') {
                        # shift $arrayref
                        # shift($arrayref, ...)
                        $test->("$func \$arrayref" => $VERSION_5_014);
                    }
                }
            }
            if ($token->data eq 'pack' || $token->data eq 'unpack') {
                if (@tokens >= $i+1 and my $next_token = $tokens[$i+1]) {
                    if ($next_token->{name} eq 'String' && $next_token->data =~ m/[<>]/) {
                        $test->($token->data." uses < or >" => $VERSION_5_010);
                    }
                }
            }
        } elsif ($token->{name} eq 'PostDeref' || $token->{name} eq 'PostDerefStar') {
			$test->("postfix dereference" => $VERSION_5_020);
        } elsif ( 2 == grep { defined $_->{name} and $_->{name} eq 'Handle' and $_->{data} =~ /\A - [rwxoRWXOezsfdlpSbcugkTBMAC] /x } @tokens[$i, $i+1] ) {
			$test->("stacked file tests" => $VERSION_5_010);
        }
    }

    return $syntax_version;
}

my %RELATIONAL_OP = map { $_ => 1 } qw(
    Less Greater LessEqual GreaterEqual
    StringLess StringGreater StringLessEqual StringGreaterEqual
);
my %EQUALITY_OP = map { $_ => 1 } qw(
    EqualEqual NotEqual StringEqual StringNotEqual
);
# Tokens that bind tighter than the relational/equality operators. An operand
# of a chained comparison is only made of these (and of bracketed groups).
my %OPERAND_TOKEN = map { $_ => 1 } qw(
    Int Double String RawString
    Add Sub Mul Div Mod Exp StringAdd StringMul
    Inc Dec Ref Not BitNot
    Pointer Method Namespace NamespaceResolver ArraySize
);
# Tokens that can end an operand. A comparison operator that does not follow
# one of these is probably something else that the lexer reports as `<` or
# `>`, like the readline operator in `scalar <$fh>`.
my %OPERAND_END_TOKEN = map { $_ => 1 } qw(
    Int Double String RawString Method
    RightParenthesis RightBracket RightBrace
);
my %CALLABLE_TOKEN = map { $_ => 1 } qw(Key Call BuiltinFunc);
my %OPEN_BRACKET  = map { $_ => 1 } qw(LeftParenthesis LeftBracket LeftBrace);
my %CLOSE_BRACKET = map { $_ => 1 } qw(RightParenthesis RightBracket RightBrace);

# Detects chained comparisons like `$a < $b <= $c` or `$a == $b != $c`,
# which were added in Perl 5.32. To avoid false positives, the chain is reset
# on anything that is not known to bind tighter than the comparison
# operators, so some complex operands (e.g. list operators without
# parentheses) are not detected.
sub _has_chained_comparison {
    my ($tokens) = @_;

    my @stack = (undef);    # last comparison class for each nesting level
    for my $i (0..@$tokens-1) {
        my $name = $tokens->[$i]->name;
        if ($OPEN_BRACKET{$name}) {
            push @stack, undef;
        } elsif ($CLOSE_BRACKET{$name}) {
            pop @stack if @stack > 1;
        } elsif ($RELATIONAL_OP{$name} || $EQUALITY_OP{$name}) {
            my $prev = $i > 0 ? $tokens->[$i-1]->name : '';
            if ($OPERAND_END_TOKEN{$prev} || $prev =~ /Var\z/) {
                my $class = $RELATIONAL_OP{$name} ? 'relational' : 'equality';
                return 1 if defined $stack[-1] && $stack[-1] eq $class;
                $stack[-1] = $class;
            } else {
                $stack[-1] = undef;
            }
        } elsif ($OPERAND_TOKEN{$name} || $name =~ /Var\z/) {
            # part of an operand; keep the state
        } elsif ($CALLABLE_TOKEN{$name}
                && $i+1 < @$tokens
                && $tokens->[$i+1]->name eq 'LeftParenthesis') {
            # function call with parentheses; keep the state
        } else {
            $stack[-1] = undef;
        }
    }
    return 0;
}

# Modules that provide try/catch or defer syntax on older perls.
my %TRY_MODULE   = map { $_ => 1 } qw(Syntax::Keyword::Try Feature::Compat::Try TryCatch);
my %DEFER_MODULE = map { $_ => 1 } qw(Syntax::Keyword::Defer Feature::Compat::Defer);

my %STATEMENT_START_TOKEN = map { $_ => 1 } qw(SemiColon LeftBrace RightBrace);

# Returns the names of all packages that are mentioned in the code, e.g. in
# `use Foo::Bar`, `require Foo::Bar` or `Foo::Bar->import`.
sub _mentioned_packages {
    my ($tokens) = @_;

    my %mentioned;
    my $package = '';
    for my $token (@$tokens, undef) {
        my $name = $token ? $token->name : '';
        if ($name eq 'Namespace' || $name eq 'NamespaceResolver' || $name eq 'UsedName') {
            $package .= $token->data;
        } else {
            $mentioned{$package}++ if length $package;
            $package = '';
        }
    }
    return \%mentioned;
}

# Syntax added after Perl 5.20. Run before the main loop of
# _build_minimum_syntax_version (see the note there).
sub _check_modern_syntax {
    my ($tokens, $test) = @_;

    # Code that loads one of these modules (maybe at runtime) gets the
    # syntax from the module, not from perl.
    my $used = _mentioned_packages($tokens);
    my $core_try   = !grep { $used->{$_} } keys %TRY_MODULE;
    my $core_defer = !grep { $used->{$_} } keys %DEFER_MODULE;

    my $name = sub {
        my $i = shift;
        return '' if $i < 0 || $i >= @$tokens;
        return $tokens->[$i]->name;
    };
    my $data = sub {
        my $i = shift;
        return '' if $i < 0 || $i >= @$tokens;
        return $tokens->[$i]->data;
    };
    my $after_operand = sub {
        my $prev = $name->(shift() - 1);
        return $OPERAND_END_TOKEN{$prev} || $prev =~ /Var\z/;
    };

    my $seen_core_catch;
    for my $i (0..@$tokens-1) {
        my $this = $name->($i);
        if ($this eq 'Prototype') {
            # sub f ($x, $y) { ... }
            # sub ($x) { ... }
            # The lexer can also report other code after `sub` as a
            # Prototype (e.g. `&$sub("Foo", @_)`), so check where it is.
            my $named = $name->($i-1) eq 'LeftParenthesis'
                && $name->($i-2) eq 'Function' && $name->($i-3) eq 'FunctionDecl';
            my $anon = $name->($i-1) eq 'Function' && $data->($i-1) eq '('
                && $name->($i-2) eq 'FunctionDecl' && $name->($i-3) !~ /Dereference\z/;
            if (($named || $anon)
                    && $name->($i+1) eq 'RightParenthesis'
                    && $data->($i) =~ /[\$\@%][A-Za-z_]/
                    && $data->($i) !~ /["']/) {
                $test->('subroutine signatures' => $VERSION_5_020);
            }
        } elsif ($this eq 'Colon' && $name->($i+1) eq 'Key' && $data->($i+1) eq 'prototype'
                && $name->($i+2) eq 'LeftParenthesis') {
            # sub f :prototype($) { ... }
            $test->(':prototype attribute' => $VERSION_5_020);
        } elsif ($this eq 'LeftShift' && !$after_operand->($i)) {
            if ($name->($i+1) eq 'RightShift') {
                # while (<<>>) { ... }
                $test->('double diamond operator <<>>' => $VERSION_5_022);
            } elsif ($name->($i+1) eq 'BitNot' && $name->($i+2) =~ /\A(?:String|RawString|Key)\z/) {
                # <<~EOT
                $test->('indented here-doc <<~' => $VERSION_5_026);
            }
        } elsif ($this eq 'Key' && $data->($i) eq 'isa' && $after_operand->($i)
                && $name->($i+1) =~ /\A(?:Namespace|Key|String|RawString)\z|Var\z/
                # not Syntax::Keyword::Try's typed `catch ($e isa Class)`
                && !($name->($i-2) eq 'LeftParenthesis' && $data->($i-3) eq 'catch')) {
            # $obj isa Some::Class
            $test->('isa operator' => $VERSION_5_032);
        } elsif ($this eq 'Int' && $data->($i) eq '0'
                && $name->($i+1) eq 'Key' && $data->($i+1) =~ /\Ao[0-7_]+\z/) {
            # 0o755
            $test->('0o octal literal' => $VERSION_5_034);
        } elsif ($core_try && $this eq 'Key' && $data->($i) eq 'catch'
                && $name->($i-1) eq 'RightBrace'
                && $name->($i+1) eq 'LeftParenthesis'
                && $name->($i+2) =~ /Var\z/
                && $name->($i+3) eq 'RightParenthesis'
                && $name->($i+4) eq 'LeftBrace') {
            # try { ... } catch ($e) { ... }
            # (Try::Tiny's `catch { ... }` has no variable)
            $test->('try/catch' => $VERSION_5_034);
            $seen_core_catch++;
        } elsif ($seen_core_catch && $this eq 'Key' && $data->($i) eq 'finally'
                && $name->($i-1) eq 'RightBrace' && $name->($i+1) eq 'LeftBrace') {
            $test->('try/catch/finally' => $VERSION_5_036);
        } elsif ($core_defer && $this eq 'Key' && $data->($i) eq 'defer'
                && ($i == 0 || $STATEMENT_START_TOKEN{$name->($i-1)})
                && $name->($i+1) eq 'LeftBrace') {
            # defer { ... }
            $test->('defer block' => $VERSION_5_036);
        } elsif (($this eq 'ForStmt' || $this eq 'ForeachStmt')
                && $name->($i+1) eq 'VarDecl' && $name->($i+2) eq 'LeftParenthesis') {
            # for my ($key, $value) (%hash) { ... }
            $test->('iterating over multiple values at a time' => $VERSION_5_036);
        } elsif ($this eq 'BitXOr') {
            if ($name->($i+1) eq 'BitXOr') {
                # $x ^^ $y
                $test->('logical xor operator ^^' => $VERSION_5_040);
            } elsif ($name->($i+1) eq 'NotBitEqual') {
                # $x ^^= $y
                $test->('logical xor assignment operator ^^=' => $VERSION_5_042);
            }
        }
    }
}

sub minimum_version {
    my $self = shift;
    return defined $self->{minimum_explicit_version} && ($self->{minimum_explicit_version} > $self->{minimum_syntax_version})
        ? $self->{minimum_explicit_version}
        : $self->{minimum_syntax_version};
}

sub minimum_syntax_version {
    my $self = shift;
    return $self->{minimum_syntax_version};
}

sub minimum_explicit_version {
    my $self = shift;
    return $self->{minimum_explicit_version};
}

sub version_markers {
    my $self = shift;

    if ( my $explicit = $self->minimum_explicit_version ) {
        $self->{version_markers}->{$explicit} = [ 'explicit' ];
    }

    my @rv;

    foreach my $ver ( sort { version->new($a) <=> version->new($b) } keys %{$self->{version_markers}} ) {
        push @rv, version->new($ver) => $self->{version_markers}->{$ver};
    }

    return @rv;
}

1;
__END__

=encoding utf-8

=for stopwords yada fc dereferencing xor

=head1 NAME

Perl::MinimumVersion::Fast - Find a minimum required version of perl for Perl code

=head1 SYNOPSIS

    use Perl::MinimumVersion::Fast;

    my $p = Perl::MinimumVersion::Fast->new($filename);
    print $p->minimum_version, "\n";

=head1 DESCRIPTION

"Perl::MinimumVersion::Fast" takes Perl source code and calculates the minimum
version of perl required to be able to run it. Because it is based on goccy's L<Compiler::Lexer>,
it can do this without having to actually load the code.

Perl::MinimumVersion::Fast is an alternative fast & lightweight implementation of Perl::MinimumVersion.

=head1 SUPPORTED VERSION FEATURES

So far, this module detects some features from Perl v5.6 up to Perl v5.42.
Not all features are checked, and some checked features are not checked
comprehensively.

=head2 v5.8

=over 4

=item * the C<utf8> pragma (included in v5.6, but broken until v5.8)

=back

=head2 v5.10

=over 4

=item * the C<feature> pragma. Each feature named in C<use feature> or
C<use experimental> (e.g. C<signatures> 5.20, C<isa> 5.32, C<try> 5.34,
C<class> 5.38) and feature bundles like C<use feature ':5.26'> require
the version that added them.

=item * defined-or, C<//>, and binary assignment defined-or, C<//=>

=item * pack architecture types with C<< < >> or C<< > >>

=item * smart match, C<~~> and C<given-when>

=item * stacked file tests

=item * the variables C<%+>, C<%->, C<@->

=back

=head2 v5.12

=over 4

=item * C<each>, C<keys>, C<values> on an array

=item * <PACKAGE NAME VERSION>

=item * postfix C<when>

=item * yada yada (C<...>)

=item * C<unicode_strings> (when declared in C<use feature>)

=back

=head2 v5.14

=over 4

=item * C<each>, C<keys>, C<push>, C<pop>, C<shift>, C<unshift>, C<values> on an reference

=item * <PACKAGE NAME BLOCK>

=item * <PACKAGE NAME VERSION BLOCK>

=back

=head2 v5.16

=over 4

=item * fc (when declared in C<use feature>)

=item * current_sub (when declared in C<use feature>)

=item * unicode_eval (when declared in C<use feature>)

=back

=head2 v5.18

=over 4

=item * lexical subs (when declared as C<experimental::lexical_subs> in C<use feature>)

=back

=head2 v5.20

=over 4

=item * postfix dereferencing

=item * subroutine signatures, like C<sub f ($x, $y) { ... }>

=item * the C<:prototype> attribute

=back

=head2 v5.22

=over 4

=item * the double diamond operator, C<<< <<>> >>>

=back

=head2 v5.26

=over 4

=item * indented here-docs, C<<< <<~EOT >>>

=back

=head2 v5.32

=over 4

=item * chained comparisons, like C<< $x < $y <= $z >> or C<< $x == $y != $z >>
(operands that are list operators without parentheses are not detected)

=item * the C<isa> operator, like C<< $obj isa Some::Class >>

=back

=head2 v5.34

=over 4

=item * C<try>/C<catch> blocks, like C<< try { ... } catch ($e) { ... } >>
(not when the code loads L<Syntax::Keyword::Try>, L<Feature::Compat::Try>
or L<TryCatch>)

=item * octal literals with C<0o>, like C<0o755>

=back

=head2 v5.36

=over 4

=item * C<try>/C<catch>/C<finally>

=item * C<defer> blocks (not when the code loads L<Syntax::Keyword::Defer>
or L<Feature::Compat::Defer>)

=item * iterating over multiple values at a time, like
C<< for my ($key, $value) (%hash) { ... } >>

=back

=head2 v5.40

=over 4

=item * the logical xor operator, C<^^>

=back

=head2 v5.42

=over 4

=item * the logical xor assignment operator, C<^^=>

=back

=head1 METHODS

=over 4

=item C<< my $p = Perl::MinimumVersion::Fast->new($filename); >>

=item C<< my $p = Perl::MinimumVersion::Fast->new(\$src); >>

Create new instance. You can create object from C<< $filename >> and C<< \$src >> in string.

=item C<< $p->minimum_version(); >>

Get a minimum perl version the code required.

=item C<< $p->minimum_explicit_version() >>

The C<minimum_explicit_version> method checks through Perl code for the
use of explicit version dependencies such as.

  use 5.006;
  require 5.005_03;

Although there is almost always only one of these in a file, if more than
one are found, the highest version dependency will be returned.

Returns a L<version> object, C<undef> if no dependencies could be found.

=item C<< $p->minimum_syntax_version() >>

The C<minimum_syntax_version> method will explicitly test only the
Document's syntax to determine it's minimum version, to the extent
that this is possible.

Returns a L<version> object, C<undef> if no dependencies could be found.

=item  version_markers

This method returns a list of pairs in the form:

    ($version, \@markers)

Each pair represents all the markers that could be found indicating that the
version was the minimum needed version.  C<@markers> is an array of strings.
Currently, these strings are not as clear as they might be, but this may be
changed in the future.  In other words: don't rely on them as specific
identifiers.

=back

=head1 BENCHMARK

Perl::MinimumVersion::Fast is faster than Perl::MinimumVersion.
Because Perl::MinimumVersion::Fast uses L<Compiler::Lexer>, that is a Perl5 lexer implemented in C++.
And Perl::MinimumVersion::Fast omits some features implemented in Perl::MinimumVersion.

But, but, L<Perl::MinimumVersion::Fast> is really fast.

                                Rate Perl::MinimumVersion Perl::MinimumVersion::Fast
    Perl::MinimumVersion       5.26/s                   --                       -97%
    Perl::MinimumVersion::Fast  182/s                3365%                         --

=head1 LICENSE

Copyright (C) tokuhirom.

This library is free software; you can redistribute it and/or modify
it under the same terms as Perl itself.

=head1 THANKS TO

Most of documents are taken from L<Perl::MinimumVersion>.

=head1 AUTHOR

tokuhirom E<lt>tokuhirom@gmail.comE<gt>

=head1 SEE ALSO

This module using L<Compiler::Lexer> as a lexer for Perl5 code.

This module is inspired from L<Perl::MinimumVersion>.

=cut

