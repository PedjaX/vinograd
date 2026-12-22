// Uključivanje obaveštenja na ovom uređaju (poziva lib/data/push_web.dart).
(() => {
  const HIDE = 'vinograd.push.hidden';

  async function api(method, path, body) {
    const r = await fetch('api/push' + path, {
      method,
      headers: body ? { 'Content-Type': 'application/json' } : {},
      body: body ? JSON.stringify(body) : undefined,
    });
    if (r.ok) return r.status === 204 ? null : r.json();
    let msg = 'HTTP ' + r.status;
    try { msg = (await r.json()).error || msg; } catch (_) {}
    throw Object.assign(new Error(msg), { status: r.status });
  }

  const supported = () => 'serviceWorker' in navigator && 'PushManager' in window && 'Notification' in window;

  // iPhone i iPad: obaveštenja rade samo iz aplikacije dodate na početni ekran.
  const needsInstall = () =>
    (/iPad|iPhone|iPod/.test(navigator.userAgent) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1))
    && navigator.standalone !== true;

  async function current() {
    const reg = await navigator.serviceWorker.getRegistration();
    return reg ? reg.pushManager.getSubscription() : null;
  }

  function sameKey(sub, key) {
    const raw = sub.options && sub.options.applicationServerKey;
    if (!raw) return true;
    const have = btoa(String.fromCharCode(...new Uint8Array(raw))).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
    return have === key;
  }

  async function active() {
    const reg = await navigator.serviceWorker.register('push-sw.js');
    const w = reg.installing || reg.waiting;
    if (!reg.active && w) {
      await new Promise((done) => {
        w.addEventListener('statechange', () => { if (w.state === 'activated' || w.state === 'redundant') done(); });
      });
    }
    return reg;
  }

  async function subscribe(key, lang) {
    const reg = await active();
    let sub = await reg.pushManager.getSubscription();
    if (sub && !sameKey(sub, key)) {
      await sub.unsubscribe();
      sub = null;
    }
    sub = sub || await Promise.race([
      reg.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: key }),
      new Promise((_, no) => setTimeout(() => no(new Error('Servis za obaveštenja ne odgovara. Proverite internet i pokušajte ponovo.')), 30000)),
    ]);
    await api('POST', '', { ...sub.toJSON(), lang });
  }

  window.vinogradPush = {
    // unsupported, install, denied, off ili on
    async state(lang) {
      if (!supported()) return needsInstall() ? 'install' : 'unsupported';
      let key;
      try {
        key = (await api('GET', '/key')).key;
      } catch (e) {
        if (e.status === 404) return 'unsupported';
      }
      if (Notification.permission === 'denied') return 'denied';
      if (Notification.permission !== 'granted' || !(await current())) return 'off';
      // Osveži pretplatu na serveru; bez mreže ostaje kako jeste.
      if (key) await subscribe(key, lang).catch(() => {});
      return (await current()) ? 'on' : 'off';
    },

    async enable(lang) {
      // Prvo dozvola: Safari je traži neposredno posle dodira.
      const p = await Notification.requestPermission();
      if (p !== 'granted') return p === 'denied' ? 'denied' : 'off';
      await subscribe((await api('GET', '/key')).key, lang);
      return 'on';
    },

    async disable() {
      const sub = await current();
      if (sub) {
        await sub.unsubscribe();
        await api('DELETE', '', { endpoint: sub.endpoint });
      }
      return 'off';
    },

    async test() {
      const sub = await current();
      if (!sub) return 'off'; // dozvola je u međuvremenu poništena
      await api('POST', '/test', { endpoint: sub.endpoint });
      return 'on';
    },

    hidden() {
      try { return localStorage.getItem(HIDE) === '1'; } catch (_) { return false; }
    },
    hide() {
      try { localStorage.setItem(HIDE, '1'); } catch (_) {}
    },
  };
})();
