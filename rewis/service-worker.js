// REWIS は https://rewis.kt.56dri.ch に移転した。
// この Service Worker は、旧アドレス（k-triar.github.io/rewis/）に残った旧 PWA を片付けるためだけにある。
// ブラウザが更新を見つけると入れ替わり、REWIS のキャッシュを消して自分の登録を解除し、
// 開いているページを読み込み直す（読み込み直したページは移転の案内になり、新しいアドレスへ移る）。
// fetch は扱わない。

self.addEventListener('install', () => {
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys.filter((key) => key.startsWith('rewis')).map((key) => caches.delete(key)));
    await self.registration.unregister();
    const windows = await self.clients.matchAll({ type: 'window' });
    windows.forEach((client) => client.navigate(client.url).catch(() => {}));
  })());
});
