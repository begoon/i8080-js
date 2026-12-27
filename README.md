Intel 8080 (KR580VM80A) microprocessor in JavaScript
====================================================

[![GitHub Action](https://github.com/begoon/i8080-js/actions/workflows/build.yml/badge.svg)](https://github.com/begoon/i8080-js)

This project is an implementation of the Intel 8080 microprocessor in
JavaScript. This implementation passes successfully all tests for the
KR580VM80 clone of Intel 8080 used in the [i8080-core][] project.
The emulator is independent from particular hardware. Memory and IO
objects are passed as parameters to the constructor.

[i8080-core]: https://github.com/begoon/i8080-core

This implementation doesn't use JavaScript Typed Arrays, and also opcode
decoding is implemented in a disassembler way.

It is tested in Chrome, Safari, Firefox, Opera, and a few standalone
command line JavaScript interpreters.

This Intel 8080 engine powers the [rk86-js][] emulator of the Radio-86RK
microcomputer running at [rk86.ru][].

[rk86-js]: https://github.com/begoon/rk86-js
[rk86.ru]: https://rk86.ru

Build (Mac)
-----------

    make

This command will generate a test web page and launch the current web browser
(on Mac). This web will run 3 tests: TEST.COM, CPUTEST.COM, 8080PRE.COM.

When you open the JavaScript console in the browser, you should see the
following:

    Intel 8080/JS test
    |||||||||||||||||||||||||||||||||
    > RUNNING TEST
    *********************************
    File "TEST.COM" loaded, size 1793
    OUTPUT: MICROCOSM ASSOCIATES 8080/8085 CPU DIAGNOSTIC VERSION 1.0  (C) 1980
    OUTPUT:
    OUTPUT: CPU IS OPERATIONAL
    Jump to 0000 from 14f
    |||||||||||||||||||||||||||||||||
    > TEST TEST.COM succeed
    |||||||||||||||||||||||||||||||||
    > RUNNING TEST
    *********************************
    File "CPUTEST.COM" loaded, size 19200
    OUTPUT:
    OUTPUT: DIAGNOSTICS II V1.2 - CPU TEST
    OUTPUT: COPYRIGHT (C) 1981 - SUPERSOFT ASSOCIATES
    OUTPUT: ABCDEFGHIJKLMNOPQRSTUVWXYZ
    OUTPUT: CPU IS 8080/8085
    OUTPUT: BEGIN TIMING TEST
    OUTPUT: END TIMING TEST
    OUTPUT: CPU TESTS OK
    OUTPUT:
    Jump to 0000 from 3b25
    |||||||||||||||||||||||||||||||||
    > TEST CPUTEST.COM succeed
    |||||||||||||||||||||||||||||||||
    > RUNNING TEST
    *********************************
    File "8080PRE.COM" loaded, size 1024
    OUTPUT: 8080 Preliminary tests complete
    Jump to 0000 from 32f
    |||||||||||||||||||||||||||||||||
    > TEST 8080PRE.COM succeed

The main test 8080EX1.COM only runs when you use a standalone JavaScript
interpreter because it may take longer, up to a few minutes.

`Makefile` has targets for run with Node, V8, Deno, Bun, SpiderMonkey (`js`)
and JavaScriptCore (`jsc`).

Node, V8, Deno and SpiderMonkey on Mac can be installed via `brew`:

    brew insrall node
    brew install v8
    brew install deno
    brew install spidermonkey

`bun.sh` can be installed manually from <https://bun.sh/>.

`JavaScriptCore` (`jsc`) is usually installed on Mac automatically.
The following command help to find the location of the executable:

    find / -name jsc -type f 2>/dev/null

It may print something like:

    /System/Library/Frameworks/JavaScriptCore.framework/Versions/A/Helpers/jsc

Then it can be added to `PATH`.

The following commands run TEST.COM, CPUTEST.COM, 8080PRE.COM tests only
similar to `make run`.

    make run-node
    make run-v8
    make run-deno
    make run-bun
    make run-javascriptcore
    make run-spidermonkey

The following command also runs the main test `8080EX1.COM`. It may take
a few minutes.

    make run-node-ex1
    make run-v8-ex1
    make run-deno-ex1
    make run-bun-ex1
    make run-javascriptcore-ex1
    make run-spidermonkey-ex1

Benchmark
---------

Time (min:sec) to run all 4 tests (TEST.COM, CPUTEST.COM, 8080PRE.COM,
8080EX1.COM), measured in December 2026 on:

- AMD EPYC 7763, x86-64, Linux
- Intel Core i7-10700, x86-64, Linux
- Apple M5, arm64, macOS

![Benchmark chart](benchmark.svg)

Implementation | Language   | JavaScript engine | Version    | AMD EPYC 7763 | Intel Core i7-10700 | Apple M5
---------------|------------|-------------------|------------|---------------|---------------------|---------
[i8080-core][] | ANSI-C     | -                 | 6d197e6    | 0:10          | 0:05                | 0:06
i8080-js       | JavaScript | [node][]          | 26.15.1    | 1:31          | 1:22                | 0:47
i8080-js       | JavaScript | [v8][]            | 16.2.85    | 1:18          | 1:10                | 0:39
i8080-js       | JavaScript | [deno][]          | 2.9.10     | 1:26          | 1:16                | 0:45
i8080-js       | JavaScript | [bun][]           | 1.5.0      | 1:24          | 1:24                | 0:32
i8080-js       | JavaScript | [jsc][]           | 331605 (*) | 1:23          | 1:24                | 0:31
i8080-js       | JavaScript | [js][]            | 163.0b7    | 3:34          | 2:53                | 1:22
i8080-js       | JavaScript | [qjs][]           | 2026-06-04 | 102:45        | 62:23               | 31:55

(*) On Apple M5 it is the `jsc` supplied with macOS, version 22625.2.8.11.9.

The time is the median of 3 runs, except for `qjs`, which ran once.

The [benchmark](.github/workflows/benchmark.yml) workflow installs the latest
versions and runs the benchmark in CI. It takes about two hours and only runs
when started manually, from the Actions tab or with the command below. The CPU
of the hosted runner may differ from run to run.

    gh workflow run benchmark.yml

The chart is drawn from the table by `node benchmark_chart.js`.

[node]: https://nodejs.org/
[v8]: https://v8.dev/
[deno]: https://deno.land/
[bun]: https://bun.sh/
[jsc]: https://github.com/WebKit/WebKit/tree/main/Source/JavaScriptCore/
[js]: https://spidermonkey.dev/
[qjs]: https://bellard.org/quickjs/

`node`, `v8` and `deno` are all based on V8. Standalone `v8` is the fastest of
the three on every machine.

`bun` and `jsc` are similar because they are both based on JavaScriptCore. They
are the fastest on Apple M5, but not on x86-64, where `v8` is ahead.

`js` (SpiderMonkey) is on its own, about twice as slow as the others.

`qjs` (QuickJS) is an interpreter without a JIT compiler, so it is far slower.

Using the emulator
------------------

An example of embedding the emulator can be found in the file `i8080_test.js`.
You need to supply Memory and IO objects to the constructor of the I8080 class.
