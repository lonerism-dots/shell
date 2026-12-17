import QtQuick
import QtTest

TestCase {
    id: root

    property string _function: ""
    property int _previousTotal: 0
    property int _previousFailures: 0
    property int _executed: 0
    property list<string> _failed: []

    // QtTest clears the function name after recording the final result and
    // before asking the application to quit.
    Connections {
        target: root.qtest_results

        function onFunctionNameChanged() {
            const result = root.qtest_results;
            const total = result.passCount + result.failCount + result.skipCount;
            if (root._function.startsWith("test_") || root._function.startsWith("benchmark_"))
                root._executed += total - root._previousTotal;
            if (result.failCount > root._previousFailures)
                root._failed.push(root._function);
            root._function = result.functionName;
            root._previousTotal = total;
            root._previousFailures = result.failCount;
            if (root.completed && root._function === "")
                console.info("LONERISM_QML_TEST " + JSON.stringify({
                    executed: root._executed,
                    failed: root._failed,
                    skipped: result.skipCount
                }));
        }
    }
}
