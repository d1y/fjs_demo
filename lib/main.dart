import 'package:dio/dio.dart';
import 'package:fjs/fjs.dart';
import 'package:flutter/material.dart';

const kJS =
    "https://gist.github.com/d1y/f3526ea0bdf4cd8d5650b4a4b1ebc6e6/raw/b2d3d989a0ea39bb23eac9340860ed7393bc942b/cheerio.js";

void main() {
  LibFjs.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const MyHomePage(title: 'Flutter Demo Home Page'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  late JsEngine engine;
  init() async {
    final runtime = JsAsyncRuntime();
    final context = await JsAsyncContext.from(rt: runtime);
    engine = JsEngine(context);
    await engine.init(
      bridgeCall: (jsValue) {
        debugPrint('Bridge call from JS: ${jsValue.value}');
        return JsValue.string('Response from Dart');
      },
    );
    await engine.enableBuiltinModule(
      JsBuiltinOptions(
        fetch: true,
        console: true,
        url: true,
        timers: true,
        json: true,
      ),
    );
    controller.addListener(() {
      jsCode = controller.text;
    });
  }

  String msg = "";
  String jsCode = "";
  String cheerioCode = "";

  TextEditingController controller = TextEditingController();

  runJS() async {
    if (jsCode.isEmpty) return;
    debugPrint(jsCode);
    // var result = await engine.evaluateModule(
    //   JsModule.code(module: "cheerio", code: jsCode),
    // );
    var result = await engine.eval(JsCode.code(jsCode));
    var cx = result.value;
    msg = cx.toString();
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    init();
  }

  @override
  void dispose() {
    super.dispose();
    engine.dispose();
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Row(
          children: [
            TextButton(
              onPressed: () async {
                if (cheerioCode.isNotEmpty) return;
                debugPrint("加载cheerio");
                var resp = await Dio().get<String>(kJS);
                var body = resp.data ?? "";
                if (body.isEmpty) return;
                cheerioCode = body;
                if (mounted) setState(() {});
                var result = await engine.declareModule(
                  JsModule.code(module: "cheerio", code: cheerioCode),
                );
                debugPrint("注入成功($result)");
              },
              child: Text("加载cheerio"),
            ),
          ],
        ),
        centerTitle: false,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              maxLines: 1145,
              style: TextStyle(fontSize: 14),
              decoration: InputDecoration(
                hintText: "Runjs",
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
            ),
          ),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(color: Colors.black),
            padding: EdgeInsets.symmetric(vertical: 24, horizontal: 6),
            child: Text(msg, style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          debugPrint("run js");
          runJS();
        },
        tooltip: 'Increment',
        child: const Icon(Icons.play_arrow),
      ),
    );
  }
}
