#!/usr/bin/env bash
# Compiles the pure-Kotlin parser + logic and runs their JUnit tests on a plain JVM (no Android SDK needed).
# Needs Gradle's lib folder for the embedded Kotlin compiler and JUnit: GRADLE_LIB=/path/to/gradle/lib scripts/runtests.sh
set -euo pipefail
L=${GRADLE_LIB:-/opt/gradle-8.14.3/lib}
ROOT=$(cd "$(dirname "$0")/.." && pwd); OUT=$(mktemp -d)
CP=$(ls $L/kotlin-compiler-embeddable-*.jar $L/kotlin-stdlib-2*.jar $L/kotlin-script-runtime*.jar $L/kotlin-reflect-*.jar $L/kotlin-daemon-embeddable-*.jar $L/trove4j*.jar $L/annotations-*.jar $L/kotlinx-coroutines-core-jvm*.jar 2>/dev/null | tr '\n' ':')
STD=$(ls $L/kotlin-stdlib-2*.jar | head -1); JU=$(ls $L/junit-4*.jar | head -1); HC=$(ls $L/hamcrest-core*.jar 2>/dev/null | head -1)
J=$ROOT/app/src; M=$J/main/java/com/voicekhata; T=$J/test/java/com/voicekhata
java -cp "$CP" org.jetbrains.kotlin.cli.jvm.K2JVMCompiler -no-stdlib -no-reflect -nowarn -jvm-target 17 -cp "$STD:$JU:${HC:-}" -d "$OUT" "$M/parser" "$M/logic" "$T/parser" "$T/logic" 2>&1 | grep -v JAVA_TOOL || true
CLASSES=$(cd "$OUT" && find . -name '*Test.class' | sed 's|^\./||;s|\.class$||;s|/|.|g')
java -cp "$OUT:$STD:$JU:${HC:-}" org.junit.runner.JUnitCore $CLASSES 2>&1 | grep -v JAVA_TOOL | tail -25
