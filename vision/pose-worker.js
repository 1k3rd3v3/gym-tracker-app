// Worker clásico con los modelos de visión fuera del hilo principal (la interfaz sigue fluida).
// · Pose Landmarker (33 puntos) en cada fotograma.
// · Image Classifier (EfficientNet-Lite0, ImageNet) cada 10 fotogramas sobre un recorte de las manos: «dumbbell»
//   o «barbell» confirman el equipo.
// · Miniatura 32×24 en grises cada 15 fotogramas: huella del lugar (se compara con la de tu puesto).
// Recibe ImageBitmap transferidos (sin copia); devuelve solo números. Nada sale del dispositivo.
let lm = null, clf = null, n = 0, thumbCanvas = null;
const pick = (a) => (a && a[0] ? a[0].map((p) => ({ x: p.x, y: p.y, z: p.z, visibility: p.visibility })) : null);
self.onmessage = async (e) => {
  const d = e.data || {};
  if (d.type === "init") {
    try {
      const { FilesetResolver, PoseLandmarker, ImageClassifier } = await import(d.base + "mediapipe/vision_bundle.mjs");
      const fs = await FilesetResolver.forVisionTasks(d.base + "mediapipe/wasm");
      const opts = (delegate) => ({ baseOptions: { modelAssetPath: d.base + `models/pose_landmarker_${d.q}.task`, delegate }, runningMode: "VIDEO", numPoses: 1, minPoseDetectionConfidence: 0.5, minPosePresenceConfidence: 0.5, minTrackingConfidence: 0.5 });
      let delegate = "GPU";
      try { lm = await PoseLandmarker.createFromOptions(fs, opts("GPU")); } catch (err) { delegate = "CPU"; lm = await PoseLandmarker.createFromOptions(fs, opts("CPU")); }
      try { clf = await ImageClassifier.createFromOptions(fs, { baseOptions: { modelAssetPath: d.base + "models/efficientnet_lite0.tflite", delegate: "CPU" }, runningMode: "IMAGE", maxResults: 8 }); } catch (err) { clf = null; }
      try { thumbCanvas = new OffscreenCanvas(32, 24); } catch (err) { thumbCanvas = null; }
      self.postMessage({ type: "ready", delegate, classifier: !!clf });
    } catch (err) { self.postMessage({ type: "error", error: String((err && err.message) || err) }); }
    return;
  }
  if (d.type === "frame") {
    const t0 = performance.now(); let extra = null;
    try {
      const r = lm.detectForVideo(d.bitmap, d.ts); const L = pick(r.landmarks); n++;
      const W = d.bitmap.width, H = d.bitmap.height;
      if (L && clf && n % 10 === 0) {
        const hands = [15, 16, 17, 18, 19, 20, 21, 22].map((i) => L[i]).filter((p) => p && (p.visibility ?? 1) > 0.4);
        if (hands.length >= 2) {
          let x0 = Math.min(...hands.map((p) => p.x)), x1 = Math.max(...hands.map((p) => p.x)), y0 = Math.min(...hands.map((p) => p.y)), y1 = Math.max(...hands.map((p) => p.y));
          const cx = (x0 + x1) / 2 * W, cy = (y0 + y1) / 2 * H; const side = Math.max((x1 - x0) * W, (y1 - y0) * H, 0.18 * Math.min(W, H)) * 1.6;
          const sx = Math.max(0, cx - side / 2), sy = Math.max(0, cy - side / 2), sw = Math.min(W - sx, side), sh = Math.min(H - sy, side);
          if (sw > 16 && sh > 16) {
            const crop = await createImageBitmap(d.bitmap, sx, sy, sw, sh);
            const c = clf.classify(crop); crop.close && crop.close();
            const cats = (c.classifications && c.classifications[0] && c.classifications[0].categories) || [];
            extra = { hands: cats.map((k) => ({ n: k.categoryName, s: k.score })) };
          }
        }
      }
      if (thumbCanvas && n % 15 === 0) {
        const g = thumbCanvas.getContext("2d", { willReadFrequently: true }); g.drawImage(d.bitmap, 0, 0, 32, 24);
        const px = g.getImageData(0, 0, 32, 24).data; const gray = new Array(768);
        for (let i = 0; i < 768; i++) gray[i] = Math.round(0.299 * px[i * 4] + 0.587 * px[i * 4 + 1] + 0.114 * px[i * 4 + 2]);
        extra = Object.assign(extra || {}, { gray });
      }
      self.postMessage({ type: "result", ts: d.ts, landmarks: L, ms: performance.now() - t0, extra });
    } catch (err) { self.postMessage({ type: "result", ts: d.ts, error: String((err && err.message) || err) }); }
    finally { if (d.bitmap && d.bitmap.close) d.bitmap.close(); }
  }
};
