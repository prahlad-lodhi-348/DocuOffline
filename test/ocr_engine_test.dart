import 'package:docuoffline/platform/ocr_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('MacosOcrEngine invokes docuoffline/ocr MethodChannel and filters output',
      () async {
    const channel = MethodChannel('docuoffline/ocr');
    String? receivedMethod;
    dynamic receivedArgs;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      receivedMethod = call.method;
      receivedArgs = call.arguments;
      return ['  First line  ', '', 'Second line'];
    });

    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    final engine = MacosOcrEngine(channel);
    final lines = await engine.recognizeImage('/tmp/sample.png');

    expect(receivedMethod, 'recognizeImage');
    expect(receivedArgs, {'path': '/tmp/sample.png'});
    expect(lines, ['First line', 'Second line']);
  });
}
