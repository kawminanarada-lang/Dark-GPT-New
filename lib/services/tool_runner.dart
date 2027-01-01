import '../core/brain_models.dart';
import '../core/calculator.dart';
import '../core/datetime_tool.dart';
import 'app_store.dart';

/// Runs enabled local plugins for one question and returns tool
/// observations for the Brain. Disabled plugins NEVER run (permission
/// switch is enforced here, in the single runner).
class ToolRunner {
  final AppStore store;
  ToolRunner(this.store);

  List<ToolObservation> runForQuestion(String question) {
    final out = <ToolObservation>[];

    if (store.pluginState('calculator').enabled) {
      final expr = Calculator.findExpression(question);
      if (expr != null) {
        try {
          final value = Calculator.evaluate(expr);
          final result = '$expr = ${Calculator.format(value)}';
          out.add(ToolObservation(
              pluginId: 'calculator', label: 'Calculator', result: result));
          store.logPlugin('calculator', result);
        } catch (e) {
          store.logPlugin('calculator', 'Failed "$expr": ${sanitizeBrief(e.toString())}');
        }
      }
    }

    if (store.pluginState('datetime').enabled) {
      if (DateTimeTool.isTimeQuestion(question)) {
        final result = DateTimeTool.describe(DateTime.now());
        out.add(ToolObservation(
            pluginId: 'datetime', label: 'Date & Time (device local)', result: result));
        store.logPlugin('datetime', result);
      }
    }

    return out;
  }

  /// "Run Test" from the Plugins screen. Returns a human result string;
  /// disabled plugins are not executed.
  String runTest(String pluginId) {
    final state = store.pluginState(pluginId);
    if (!state.enabled) {
      return 'Plugin is disabled — it will not run. Enable it first.';
    }
    try {
      final String result;
      if (pluginId == 'calculator') {
        result = '2 + 3 * 4 = ${Calculator.format(Calculator.evaluate('2 + 3 * 4'))}';
      } else if (pluginId == 'datetime') {
        result = DateTimeTool.describe(DateTime.now());
      } else {
        return 'Unknown plugin.';
      }
      store.logPlugin(pluginId, 'Test run: $result');
      return result;
    } catch (e) {
      final msg = sanitizeBrief(e.toString());
      store.logPlugin(pluginId, 'Test failed: $msg');
      return 'Error: $msg';
    }
  }

  String sanitizeBrief(String s) => s.length > 160 ? '${s.substring(0, 160)}…' : s;
}
