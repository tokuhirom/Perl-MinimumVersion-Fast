# NAME

Perl::MinimumVersion::Fast - Find a minimum required version of perl for Perl code

# SYNOPSIS

    use Perl::MinimumVersion::Fast;

    my $p = Perl::MinimumVersion::Fast->new($filename);
    print $p->minimum_version, "\n";

# DESCRIPTION

"Perl::MinimumVersion::Fast" takes Perl source code and calculates the minimum
version of perl required to be able to run it. Because it is based on goccy's [Compiler::Lexer](https://metacpan.org/pod/Compiler%3A%3ALexer),
it can do this without having to actually load the code.

Perl::MinimumVersion::Fast is an alternative fast & lightweight implementation of Perl::MinimumVersion.

# SUPPORTED VERSION FEATURES

So far, this module detects some features from Perl v5.6 up to Perl v5.42.
Not all features are checked, and some checked features are not checked
comprehensively.

## v5.8

- the `utf8` pragma (included in v5.6, but broken until v5.8)

## v5.10

- the `feature` pragma. Each feature named in `use feature` or
`use experimental` (e.g. `signatures` 5.20, `isa` 5.32, `try` 5.34,
`class` 5.38) and feature bundles like `use feature ':5.26'` require
the version that added them.
- defined-or, `//`, and binary assignment defined-or, `//=`
- pack architecture types with `<` or `>`
- smart match, `~~` and `given-when`
- stacked file tests
- the variables `%+`, `%-`, `@-`

## v5.12

- `each`, `keys`, `values` on an array
- <PACKAGE NAME VERSION>
- postfix `when`
- yada yada (`...`)
- `unicode_strings` (when declared in `use feature`)

## v5.14

- `each`, `keys`, `push`, `pop`, `shift`, `unshift`, `values` on an reference
- <PACKAGE NAME BLOCK>
- <PACKAGE NAME VERSION BLOCK>

## v5.16

- fc (when declared in `use feature`)
- current\_sub (when declared in `use feature`)
- unicode\_eval (when declared in `use feature`)

## v5.18

- lexical subs (when declared as `experimental::lexical_subs` in `use feature`)

## v5.20

- postfix dereferencing
- subroutine signatures, like `sub f ($x, $y) { ... }`
- the `:prototype` attribute

## v5.22

- the double diamond operator, `<<>>`

## v5.26

- indented here-docs, `<<~EOT`

## v5.32

- chained comparisons, like `$x < $y <= $z` or `$x == $y != $z`
(operands that are list operators without parentheses are not detected)
- the `isa` operator, like `$obj isa Some::Class`

## v5.34

- `try`/`catch` blocks, like `try { ... } catch ($e) { ... }`
(not when the code loads [Syntax::Keyword::Try](https://metacpan.org/pod/Syntax%3A%3AKeyword%3A%3ATry), [Feature::Compat::Try](https://metacpan.org/pod/Feature%3A%3ACompat%3A%3ATry)
or [TryCatch](https://metacpan.org/pod/TryCatch))
- octal literals with `0o`, like `0o755`

## v5.36

- `try`/`catch`/`finally`
- `defer` blocks (not when the code loads [Syntax::Keyword::Defer](https://metacpan.org/pod/Syntax%3A%3AKeyword%3A%3ADefer)
or [Feature::Compat::Defer](https://metacpan.org/pod/Feature%3A%3ACompat%3A%3ADefer))
- iterating over multiple values at a time, like
`for my ($key, $value) (%hash) { ... }`

## v5.40

- the logical xor operator, `^^`

## v5.42

- the logical xor assignment operator, `^^=`

# METHODS

- `my $p = Perl::MinimumVersion::Fast->new($filename);`
- `my $p = Perl::MinimumVersion::Fast->new(\$src);`

    Create new instance. You can create object from `$filename` and `\$src` in string.

- `$p->minimum_version();`

    Get a minimum perl version the code required.

- `$p->minimum_explicit_version()`

    The `minimum_explicit_version` method checks through Perl code for the
    use of explicit version dependencies such as.

        use 5.006;
        require 5.005_03;

    Although there is almost always only one of these in a file, if more than
    one are found, the highest version dependency will be returned.

    Returns a [version](https://metacpan.org/pod/version) object, `undef` if no dependencies could be found.

- `$p->minimum_syntax_version()`

    The `minimum_syntax_version` method will explicitly test only the
    Document's syntax to determine it's minimum version, to the extent
    that this is possible.

    Returns a [version](https://metacpan.org/pod/version) object, `undef` if no dependencies could be found.

- version\_markers

    This method returns a list of pairs in the form:

        ($version, \@markers)

    Each pair represents all the markers that could be found indicating that the
    version was the minimum needed version.  `@markers` is an array of strings.
    Currently, these strings are not as clear as they might be, but this may be
    changed in the future.  In other words: don't rely on them as specific
    identifiers.

# BENCHMARK

Perl::MinimumVersion::Fast is faster than Perl::MinimumVersion.
Because Perl::MinimumVersion::Fast uses [Compiler::Lexer](https://metacpan.org/pod/Compiler%3A%3ALexer), that is a Perl5 lexer implemented in C++.
And Perl::MinimumVersion::Fast omits some features implemented in Perl::MinimumVersion.

But, but, [Perl::MinimumVersion::Fast](https://metacpan.org/pod/Perl%3A%3AMinimumVersion%3A%3AFast) is really fast.

                                Rate Perl::MinimumVersion Perl::MinimumVersion::Fast
    Perl::MinimumVersion       5.26/s                   --                       -97%
    Perl::MinimumVersion::Fast  182/s                3365%                         --

# LICENSE

Copyright (C) tokuhirom.

This library is free software; you can redistribute it and/or modify
it under the same terms as Perl itself.

# THANKS TO

Most of documents are taken from [Perl::MinimumVersion](https://metacpan.org/pod/Perl%3A%3AMinimumVersion).

# AUTHOR

tokuhirom <tokuhirom@gmail.com>

# SEE ALSO

This module using [Compiler::Lexer](https://metacpan.org/pod/Compiler%3A%3ALexer) as a lexer for Perl5 code.

This module is inspired from [Perl::MinimumVersion](https://metacpan.org/pod/Perl%3A%3AMinimumVersion).
