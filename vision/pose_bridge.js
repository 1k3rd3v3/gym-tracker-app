// Puente entre Flutter web y MediaPipe Pose Landmarker.
// El modelo corre en un Web Worker (pose-worker.js) para que la interfaz no se trabe; si el navegador no puede,
// corre en el hilo principal. Solo hay un fotograma en vuelo a la vez (si el modelo va lento, se saltan
// fotogramas en lugar de acumular retraso). Devuelve 33 puntos × (x, y, z, visibilidad) en un Float32Array.
(function () {
  const base = new URL('vision/', document.baseURI).href;
  let worker = null, main = null, busy = false, running = false, cb = null, video = null, handle = 0, t0 = 0;
  const pack = (lms) => { if (!lms) return null; const a = new Float32Array(33 * 4); for (let i = 0; i < 33 && i < lms.length; i++) { const p = lms[i]; a[i * 4] = p.x; a[i * 4 + 1] = p.y; a[i * 4 + 2] = p.z || 0; a[i * 4 + 3] = p.visibility == null ? 1 : p.visibility; } return a; };
  async function initMain(q) {
    const { FilesetResolver, PoseLandmarker } = await import(base + 'mediapipe/vision_bundle.mjs');
    const fs = await FilesetResolver.forVisionTasks(base + 'mediapipe/wasm');
    const opts = (delegate) => ({ baseOptions: { modelAssetPath: base + 'models/pose_landmarker_' + q + '.task', delegate }, runningMode: 'VIDEO', numPoses: 1, minPoseDetectionConfidence: 0.5, minPosePresenceConfidence: 0.5, minTrackingConfidence: 0.5 });
    try { main = await PoseLandmarker.createFromOptions(fs, opts('GPU')); } catch (e) { main = await PoseLandmarker.createFromOptions(fs, opts('CPU')); }
  }
  function initWorker(q) {
    return new Promise((resolve, reject) => {
      try { worker = new Worker(base + 'pose-worker.js'); } catch (e) { reject(e); return; }
      const to = setTimeout(() => reject(new Error('timeout')), 45000);
      worker.onmessage = (e) => {
        const d = e.data || {};
        if (d.type === 'ready') { clearTimeout(to); resolve('worker-' + d.delegate); }
        else if (d.type === 'error') { clearTimeout(to); reject(new Error(d.error)); }
        else if (d.type === 'result') { busy = false; if (cb && running) cb(pack(d.landmarks), d.ts / 1000, d.ms || 0, d.extra || null); }
      };
      worker.onerror = (e) => { clearTimeout(to); reject(new Error(e.message || 'worker')); };
      worker.postMessage({ type: 'init', base, q });
    });
  }
  async function loop() {
    if (!running) return;
    const next = () => { if (!running) return; handle = video.requestVideoFrameCallback ? video.requestVideoFrameCallback(loop) : requestAnimationFrame(loop); };
    try {
      if (!busy && video && video.readyState >= 2 && video.videoWidth > 0) {
        const ts = performance.now() - t0;
        if (worker) { busy = true; const bmp = await createImageBitmap(video); worker.postMessage({ type: 'frame', bitmap: bmp, ts }, [bmp]); }
        else if (main) { const s = performance.now(); const r = main.detectForVideo(video, ts); if (cb) cb(pack(r.landmarks && r.landmarks[0]), ts / 1000, performance.now() - s, null); }
      }
    } catch (e) { busy = false; }
    next();
  }
  window.gtPose = {
    async init(q) {
      if (worker || main) return worker ? 'worker' : 'main';
      try { return await initWorker(q); } catch (e) { worker = null; await initMain(q); return 'main'; }
    },
    start(v, callback) { video = v; cb = callback; running = true; busy = false; t0 = performance.now(); loop(); },
    stop() { running = false; cb = null; if (video && video.cancelVideoFrameCallback && handle) { try { video.cancelVideoFrameCallback(handle); } catch (e) {} } },
  };
})();
