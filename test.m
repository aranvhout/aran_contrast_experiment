a = 2;
foo(a, c=1)

function y = foo(a, options)
arguments
    a
    options.b = 2
    options.c = 3
end
y = a + options.b + options.c;
end