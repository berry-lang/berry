# Tests that the parser refuses pathologically deep nesting cleanly,
# rather than overflowing the C stack (B-08).

def expect_syntax_error(src, hint)
    var caught = false
    try
        compile(src)
    except 'syntax_error' as e, m
        caught = true
    end
    assert(caught, 'expected syntax_error for ' + hint)
end

# Deeply nested parens: the depth limit should kick in cleanly.
# 100 is well past BE_MAX_PARSER_DEPTH (25) but cheap to construct.
var deep_parens = ''
for i : 0..99 deep_parens = deep_parens + '(' end
deep_parens = deep_parens + '1'
for i : 0..99 deep_parens = deep_parens + ')' end
expect_syntax_error(deep_parens, 'deep parens')

# Deeply nested if/end: same pressure on `block`.
var deep_if = ''
for i : 0..99 deep_if = deep_if + 'if 1 ' end
deep_if = deep_if + '1 '
for i : 0..99 deep_if = deep_if + 'end ' end
expect_syntax_error(deep_if, 'deep if/end')

# A normal-depth nested expression should still compile fine.
compile('var a = (((((((((1 + 2)))))))))')

# Direct stmtlist callers (while, for, function body, except block) are subject
# to BE_MAX_PARSER_DEPTH, like if/end.
def nest(o, c, n)
    var s = ''
    for i : 1..n s += o end
    for i : 1..n s += c end
    return s
end
compile(nest('while false ', 'end ', 25))
expect_syntax_error(nest('while false ', 'end ', 26), 'deep while/end')
compile(nest('def f() ', 'end ', 25))
expect_syntax_error(nest('def f() ', 'end ', 26), 'deep def/end')
compile(nest('try except .. ', 'end ', 25))
expect_syntax_error(nest('try except .. ', 'end ', 26), 'deep except block')
compile(nest('for i : 0 .. -1 ', 'end ', 23))
expect_syntax_error(nest('for i : 0 .. -1 ', 'end ', 24), 'deep for/end')
# Nested static classes are counted too (the outer class is not).
def nest_static(n)
    var s = 'class A0 '
    for i : 1..n s += 'static class A' + str(i) + ' ' end
    for i : 0..n s += 'end ' end
    return s
end
compile(nest_static(25))
expect_syntax_error(nest_static(26), 'deep static class')
