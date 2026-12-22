import 'dart:js_interop';

import 'push.dart';

@JS('vinogradPush')
external _Js? get _js;

extension type _Js._(JSObject _) implements JSObject {
  external JSPromise<JSString> state(String lang);
  external JSPromise<JSString> enable(String lang);
  external JSPromise<JSString> disable();
  external JSPromise<JSString> test();
  external bool hidden();
  external void hide();
}

/// Obaveštenja pregledača (web/push.js).
PushPlatform? browserPush() {
  final js = _js;
  return js == null ? null : _WebPush(js);
}

class _WebPush implements PushPlatform {
  _WebPush(this._p);
  final _Js _p;

  Future<PushState> _of(JSPromise<JSString> p) async => PushState.values.byName((await p.toDart).toDart);

  @override
  Future<PushState> state(String lang) => _of(_p.state(lang));
  @override
  Future<PushState> enable(String lang) => _of(_p.enable(lang));
  @override
  Future<PushState> disable() => _of(_p.disable());
  @override
  Future<PushState> test() => _of(_p.test());
  @override
  bool get hidden => _p.hidden();
  @override
  void hide() => _p.hide();
}
