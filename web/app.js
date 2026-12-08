(() => {
  'use strict';

  const COLORS = {
    white: '#FFFFFF',
    green: '#22FF88',
    red: '#FF3D3D'
  };
  const RULER_BANDS = [
    { px: 1, color: '#22FF88', note: '可见 = 零挡屏' },
    { px: 2, color: '#38BDF8', note: '' },
    { px: 4, color: '#FBBF24', note: '' },
    { px: 6, color: '#FB923C', note: '' },
    { px: 8, color: '#F87171', note: '' }
  ];

  const ua = navigator.userAgent || '';
  const isIOS = /iPhone|iPad|iPod/i.test(ua);
  const isAndroid = /Android/i.test(ua);
  const isStandalone = window.navigator.standalone === true ||
    window.matchMedia('(display-mode: standalone)').matches ||
    window.matchMedia('(display-mode: fullscreen)').matches;
  const isMobileTouch = window.matchMedia('(pointer: coarse)').matches || 'ontouchstart' in window;
  const supportsOrientation = 'DeviceOrientationEvent' in window && isMobileTouch;
  const supportsMotion = 'DeviceMotionEvent' in window && isMobileTouch;

  // Estimate full physical device metrics (using window.screen, unaffected by browser address bars!)
  function detectScreenProfile() {
    const dpr = window.devicePixelRatio || 1;
    const minCss = Math.min(window.screen.width, window.screen.height);
    const maxCss = Math.max(window.screen.width, window.screen.height);
    const physW = Math.round(minCss * dpr);
    const physH = Math.round(maxCss * dpr);

    let radiusCss = isMobileTouch ? 40 : 18;
    let cutout = 'none';
    let cutoutYCss = 12;
    let ppi = isMobileTouch ? Math.round(dpr * 150) : Math.round(dpr * 96);

    if (isIOS) {
      ppi = dpr >= 3 ? 460 : 326;
      if (dpr >= 3 && maxCss >= 840) {
        radiusCss = (minCss >= 400 && maxCss >= 870) ? 62 : 55;
        cutout = 'island';
        cutoutYCss = (minCss >= 400 && maxCss >= 870) ? 14 : 11;
      } else if (maxCss >= 800) {
        radiusCss = 47;
        cutout = 'none';
      }
    } else if (isAndroid && maxCss / Math.max(minCss, 1) > 1.9) {
      radiusCss = 36;
      cutout = 'hole';
      cutoutYCss = 10;
    }

    return { dpr, minCss, maxCss, physW, physH, radiusCss, cutout, cutoutYCss, ppi };
  }

  const profile = detectScreenProfile();

  const state = {
    view: isStandalone ? 'pwa' : 'landing', // 'landing' | 'pwa'
    pwaScreen: 'home', // 'home' | 'applying' | 'inspect'
    genType: 'outline', // 'outline' | 'ruler'
    colorKey: 'white',
    lineWidthPx: 2,
    cutout: profile.cutout,
    cutoutYCss: profile.cutoutYCss,
    cornerRadiusCss: profile.radiusCss,
    showCenterAxis: false,
    showLevel: false,
    showOutlineInApplying: true,
    inspectTab: 'ruler',
    inspectRgb: '#000000',
    showInspectControls: true
  };

  function clamp(v, min, max) {
    return Math.min(max, Math.max(min, v));
  }

  // Highlight recommended platform download button on Landing Page
  const dlAndroid = document.getElementById('dl-android');
  const dlIOS = document.getElementById('dl-ios');
  if (isIOS) {
    dlIOS.classList.add('recommended');
    // Put iOS card first for iPhone visitors
    dlIOS.parentElement.prepend(dlIOS);
  } else {
    dlAndroid.classList.add('recommended');
  }

  // ==================== SHARED CANVAS DRAWING ====================
  function strokeRoundedRect(c, x, y, w, h, r) {
    const rad = Math.min(Math.max(0, r), w / 2, h / 2);
    c.beginPath();
    c.moveTo(x + rad, y);
    c.lineTo(x + w - rad, y);
    c.arcTo(x + w, y, x + w, y + rad, rad);
    c.lineTo(x + w, y + h - rad);
    c.arcTo(x + w, y + h, x + w - rad, y + h, rad);
    c.lineTo(x + rad, y + h);
    c.arcTo(x, y + h, x, y + h - rad, rad);
    c.lineTo(x, y + rad);
    c.arcTo(x, y, x + rad, y, rad);
    c.closePath();
    c.stroke();
  }

  function renderOutlineToContext(c, physW, physH, dpr, opts) {
    c.fillStyle = '#000000';
    c.fillRect(0, 0, physW, physH);

    const strokePx = opts.lineWidthPx;
    const insetPx = strokePx / 2;
    const radiusPx = Math.max(0, opts.cornerRadiusCss * dpr - insetPx);
    const color = COLORS[opts.colorKey] || '#FFFFFF';

    c.strokeStyle = color;
    c.lineWidth = strokePx;
    strokeRoundedRect(c, insetPx, insetPx, physW - insetPx * 2, physH - insetPx * 2, radiusPx);

    if (opts.showCenterAxis) {
      c.save();
      c.strokeStyle = color;
      c.globalAlpha = 0.34;
      c.lineWidth = 1;
      c.setLineDash([Math.round(6 * dpr), Math.round(6 * dpr)]);
      c.beginPath();
      c.moveTo(Math.round(physW / 2) + 0.5, 0);
      c.lineTo(Math.round(physW / 2) + 0.5, physH);
      c.moveTo(0, Math.round(physH / 2) + 0.5);
      c.lineTo(physW, Math.round(physH / 2) + 0.5);
      c.stroke();
      c.restore();
    }

    if (opts.cutout === 'island') {
      // 向外微扩 1.5pt，避免白线被灵动岛物理黑色玻璃边缘压住
      const padPx = Math.round(1.5 * dpr) + strokePx;
      const cw = 126 * dpr + padPx * 2;
      const ch = 37 * dpr + padPx * 2;
      const cx = (physW - cw) / 2;
      const cy = Math.max(2, opts.cutoutYCss * dpr - padPx);
      strokeRoundedRect(c, cx, cy, cw, ch, ch / 2);
    } else if (opts.cutout === 'hole') {
      const r = 10 * dpr + strokePx;
      const cx = physW / 2;
      const cy = Math.max(r + 2, opts.cutoutYCss * dpr + r);
      c.beginPath();
      c.arc(cx, cy, r, 0, Math.PI * 2);
      c.stroke();
    }

    if (opts.drawCenterWatermark) {
      c.save();
      c.fillStyle = 'rgba(255, 255, 255, 0.22)';
      c.textAlign = 'center';
      c.font = `600 ${Math.round(20 * dpr)}px -apple-system, BlinkMacSystemFont, "PingFang SC", sans-serif`;
      c.fillText('强迫症贴膜 · 1:1 校准原图', physW / 2, physH * 0.48);
      c.font = `400 ${Math.round(13 * dpr)}px ui-monospace, Menlo, monospace`;
      c.fillText(`${physW} × ${physH} px · ${opts.lineWidthPx}px 边框`, physW / 2, physH * 0.48 + Math.round(32 * dpr));
      c.restore();
    }
  }

  function renderRulerToContext(c, physW, physH, dpr, opts) {
    c.fillStyle = '#000000';
    c.fillRect(0, 0, physW, physH);

    for (const band of RULER_BANDS) {
      const depth = band.px === 1 ? 0 : band.px;
      const inset = depth + 0.5;
      const radiusPx = Math.max(0, opts.cornerRadiusCss * dpr - inset);
      c.strokeStyle = band.color;
      c.lineWidth = 1;
      strokeRoundedRect(c, inset, inset, physW - inset * 2, physH - inset * 2, radiusPx);
    }

    if (opts.drawCenterLegend) {
      c.save();
      c.textAlign = 'center';
      c.fillStyle = '#FFFFFF';
      c.font = `700 ${Math.round(20 * dpr)}px -apple-system, BlinkMacSystemFont, "PingFang SC", sans-serif`;
      c.fillText('贴后挡屏验收标尺', physW / 2, physH * 0.36);

      c.fillStyle = 'rgba(255,255,255,0.55)';
      c.font = `400 ${Math.round(12 * dpr)}px ui-monospace, Menlo, monospace`;
      c.fillText(`${physW} × ${physH} px · 约 ${profile.ppi} PPI`, physW / 2, physH * 0.36 + Math.round(28 * dpr));

      const startY = physH * 0.44;
      const stepY = Math.round(32 * dpr);
      c.textAlign = 'left';
      const leftX = physW * 0.24;

      RULER_BANDS.forEach((band, idx) => {
        const y = startY + idx * stepY;
        const mm = ((band.px / profile.ppi) * 25.4).toFixed(2);
        c.fillStyle = band.color;
        c.fillRect(leftX, y - Math.round(5 * dpr), Math.round(26 * dpr), Math.round(4 * dpr));
        c.fillStyle = '#FFFFFF';
        c.font = `600 ${Math.round(14 * dpr)}px ui-monospace, Menlo, monospace`;
        const extra = band.px === 1 ? '  (可见=零挡屏)' : '';
        c.fillText(`${band.px} px ≈ ${mm} mm${extra}`, leftX + Math.round(38 * dpr), y);
      });
      c.restore();
    }
  }

  // ==================== 1:1 PNG GENERATOR ====================
  const genResBadge = document.getElementById('gen-res-badge');
  const genColorRow = document.getElementById('gen-color-row');
  const genWidthRow = document.getElementById('gen-width-row');
  const genAxisRow = document.getElementById('gen-axis-row');
  const genCutout = document.getElementById('gen-cutout');
  const genCenterAxis = document.getElementById('gen-center-axis');
  const genRadius = document.getElementById('gen-radius');
  const genRadiusVal = document.getElementById('gen-radius-val');
  const genPreviewBox = document.getElementById('gen-preview-box');
  const genOutputImg = document.getElementById('gen-output-img');
  const genOutputSize = document.getElementById('gen-output-size');
  const genDownloadLink = document.getElementById('gen-download-link');

  let currentBlobUrl = null;

  function syncGeneratorUI() {
    genResBadge.textContent = `${profile.physW} × ${profile.physH} px`;
    genCutout.value = state.cutout;
    genCenterAxis.checked = state.showCenterAxis;
    genRadius.value = String(state.cornerRadiusCss);
    genRadiusVal.textContent = `${state.cornerRadiusCss} pt`;

    const isOutline = state.genType === 'outline';
    genColorRow.classList.toggle('hidden', !isOutline);
    genWidthRow.classList.toggle('hidden', !isOutline);
    genAxisRow.classList.toggle('hidden', !isOutline);

    document.querySelectorAll('#gen-type-pills .pill').forEach((b) => {
      b.classList.toggle('active', b.dataset.gentype === state.genType);
    });
    document.querySelectorAll('#gen-color-pills .pill').forEach((b) => {
      b.classList.toggle('active', b.dataset.color === state.colorKey);
    });
    document.querySelectorAll('#gen-width-pills .pill').forEach((b) => {
      b.classList.toggle('active', Number(b.dataset.width) === state.lineWidthPx);
    });
  }

  function generateNativePNG() {
    const offscreen = document.createElement('canvas');
    offscreen.width = profile.physW;
    offscreen.height = profile.physH;
    const octx = offscreen.getContext('2d');

    if (state.genType === 'outline') {
      renderOutlineToContext(octx, profile.physW, profile.physH, profile.dpr, {
        colorKey: state.colorKey,
        lineWidthPx: state.lineWidthPx,
        cornerRadiusCss: state.cornerRadiusCss,
        cutout: state.cutout,
        cutoutYCss: state.cutoutYCss,
        showCenterAxis: state.showCenterAxis,
        drawCenterWatermark: true
      });
    } else {
      renderRulerToContext(octx, profile.physW, profile.physH, profile.dpr, {
        cornerRadiusCss: state.cornerRadiusCss,
        drawCenterLegend: true
      });
    }

    offscreen.toBlob((blob) => {
      if (!blob) return;
      if (currentBlobUrl) URL.revokeObjectURL(currentBlobUrl);
      currentBlobUrl = URL.createObjectURL(blob);
      genOutputImg.src = currentBlobUrl;
      genDownloadLink.href = currentBlobUrl;
      genDownloadLink.download = `ocd-${state.genType}-${profile.physW}x${profile.physH}.png`;
      genOutputSize.textContent = `${profile.physW} × ${profile.physH} px`;
      genPreviewBox.classList.remove('hidden');
      genPreviewBox.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
    }, 'image/png');
  }

  document.getElementById('gen-type-pills').addEventListener('click', (e) => {
    const btn = e.target.closest('.pill');
    if (!btn) return;
    state.genType = btn.dataset.gentype;
    syncGeneratorUI();
    if (!genPreviewBox.classList.contains('hidden')) generateNativePNG();
  });

  document.getElementById('gen-color-pills').addEventListener('click', (e) => {
    const btn = e.target.closest('.pill');
    if (!btn) return;
    state.colorKey = btn.dataset.color;
    syncGeneratorUI();
    if (!genPreviewBox.classList.contains('hidden')) generateNativePNG();
  });

  document.getElementById('gen-width-pills').addEventListener('click', (e) => {
    const btn = e.target.closest('.pill');
    if (!btn) return;
    state.lineWidthPx = Number(btn.dataset.width);
    syncGeneratorUI();
    if (!genPreviewBox.classList.contains('hidden')) generateNativePNG();
  });

  genCutout.addEventListener('change', () => {
    state.cutout = genCutout.value;
    if (!genPreviewBox.classList.contains('hidden')) generateNativePNG();
  });

  genCenterAxis.addEventListener('change', () => {
    state.showCenterAxis = genCenterAxis.checked;
    if (!genPreviewBox.classList.contains('hidden')) generateNativePNG();
  });

  genRadius.addEventListener('input', () => {
    state.cornerRadiusCss = Number(genRadius.value);
    syncGeneratorUI();
    if (!genPreviewBox.classList.contains('hidden')) generateNativePNG();
  });

  document.getElementById('btn-generate-png').addEventListener('click', generateNativePNG);
  document.getElementById('btn-hide-preview').addEventListener('click', () => {
    genPreviewBox.classList.add('hidden');
  });

  // ==================== FULLSCREEN PWA MODE ====================
  const landingView = document.getElementById('landing-view');
  const pwaAppView = document.getElementById('pwa-app-view');
  const iosPwaModal = document.getElementById('ios-pwa-modal');
  const canvas = document.getElementById('screen-canvas');
  const ctx = canvas.getContext('2d');
  const pwaHome = document.getElementById('pwa-home');
  const pwaLevelRow = document.getElementById('pwa-level-row');
  const pwaToggleLevel = document.getElementById('pwa-toggle-level');
  const pwaToggleAxis = document.getElementById('pwa-toggle-axis');
  const pwaTriggerHint = document.getElementById('pwa-trigger-hint');
  const levelOverlay = document.getElementById('level-overlay');
  const levelBubble = document.getElementById('level-bubble');
  const levelReadout = document.getElementById('level-readout');

  const applyingGuard = document.getElementById('applying-guard');
  const entryToast = document.getElementById('entry-toast');
  const toastLine1 = document.getElementById('toast-line-1');
  const toastLine2 = document.getElementById('toast-line-2');
  const exitRingBox = document.getElementById('exit-ring-box');
  const exitRingProgress = document.getElementById('exit-ring-progress');

  const inspectLayer = document.getElementById('inspect-layer');
  const inspectLegend = document.getElementById('inspect-legend');
  const inspectResInfo = document.getElementById('inspect-res-info');
  const rulerLegendList = document.getElementById('ruler-legend-list');
  const inspectControls = document.getElementById('inspect-controls');
  const rgbSubbar = document.getElementById('rgb-subbar');

  let wakeLock = null;
  async function requestWakeLock() {
    if (!('wakeLock' in navigator)) return;
    try { wakeLock = await navigator.wakeLock.request('screen'); } catch (_) {}
  }
  async function releaseWakeLock() {
    if (wakeLock) {
      try { await wakeLock.release(); } catch (_) {}
      wakeLock = null;
    }
  }

  async function requestFullscreenIfSupported() {
    const el = document.documentElement;
    if (document.fullscreenElement || !el.requestFullscreen) return;
    try { await el.requestFullscreen(); } catch (_) {}
  }

  async function exitFullscreenIfActive() {
    if (!document.fullscreenElement || !document.exitFullscreen) return;
    try { await document.exitFullscreen(); } catch (_) {}
  }

  function resizeAndDrawPWA() {
    if (state.view !== 'pwa') return;
    const dpr = window.devicePixelRatio || 1;
    // 修复 iOS 独立 PWA 下 window.innerHeight / 100dvh 会少算顶部安全区高度导致底边悬空的 WebKit 坑
    const cssW = (isIOS && isStandalone) ? Math.max(window.innerWidth, window.screen.width) : window.innerWidth;
    const cssH = (isIOS && isStandalone) ? Math.max(window.innerHeight, window.screen.height) : window.innerHeight;
    canvas.style.width = `${cssW}px`;
    canvas.style.height = `${cssH}px`;
    const physW = Math.max(1, Math.round(cssW * dpr));
    const physH = Math.max(1, Math.round(cssH * dpr));
    if (canvas.width !== physW || canvas.height !== physH) {
      canvas.width = physW;
      canvas.height = physH;
    }
    ctx.setTransform(1, 0, 0, 1, 0, 0);

    if (state.pwaScreen === 'inspect') {
      if (state.inspectTab === 'white') {
        ctx.fillStyle = '#FFFFFF';
        ctx.fillRect(0, 0, physW, physH);
        return;
      }
      if (state.inspectTab === 'screenTest') {
        ctx.fillStyle = state.inspectRgb;
        ctx.fillRect(0, 0, physW, physH);
        return;
      }
      renderRulerToContext(ctx, physW, physH, dpr, {
        cornerRadiusCss: state.cornerRadiusCss,
        drawCenterLegend: false
      });
      return;
    }

    if (state.pwaScreen === 'applying' && !state.showOutlineInApplying) {
      ctx.fillStyle = '#000000';
      ctx.fillRect(0, 0, physW, physH);
      return;
    }

    renderOutlineToContext(ctx, physW, physH, dpr, {
      colorKey: state.colorKey,
      lineWidthPx: state.lineWidthPx,
      cornerRadiusCss: state.cornerRadiusCss,
      cutout: state.cutout,
      cutoutYCss: state.cutoutYCss,
      showCenterAxis: state.showCenterAxis,
      drawCenterWatermark: false
    });
  }

  function switchToView(view) {
    state.view = view;
    const isPWA = view === 'pwa';
    document.body.classList.toggle('pwa-locked', isPWA);
    landingView.classList.toggle('hidden', isPWA);
    pwaAppView.classList.toggle('hidden', !isPWA);

    if (isPWA) {
      syncPWAUI();
      syncSensors();
      resizeAndDrawPWA();
    } else {
      stopAllSensors();
      releaseWakeLock();
      exitFullscreenIfActive();
    }
  }

  function syncPWAUI() {
    pwaLevelRow.classList.toggle('hidden', !supportsOrientation);
    pwaToggleLevel.checked = state.showLevel;
    pwaToggleAxis.checked = state.showCenterAxis;

    document.querySelectorAll('#pwa-color-pills .pill').forEach((b) => {
      b.classList.toggle('active', b.dataset.color === state.colorKey);
    });
    document.querySelectorAll('#pwa-width-pills .pill').forEach((b) => {
      b.classList.toggle('active', Number(b.dataset.width) === state.lineWidthPx);
    });

    pwaTriggerHint.textContent = supportsMotion
      ? '建议调高亮度 · 敲桌面两下显隐纯黑 · 双指长按退出'
      : (isMobileTouch ? '建议调高屏幕亮度 · 双指静止长按 1 秒退出' : '桌面预览：空格显隐线条 · Esc 退出');
  }

  // Launch PWA button on Landing Page
  document.getElementById('btn-launch-pwa').addEventListener('click', async () => {
    if (isIOS && !isStandalone) {
      // Never show misaligned outline inside iOS Safari chrome!
      iosPwaModal.classList.remove('hidden');
      return;
    }
    await requestFullscreenIfSupported();
    state.pwaScreen = 'home';
    pwaHome.classList.remove('hidden');
    applyingGuard.classList.add('hidden');
    inspectLayer.classList.add('hidden');
    switchToView('pwa');
  });

  document.getElementById('btn-modal-close').addEventListener('click', () => {
    iosPwaModal.classList.add('hidden');
  });
  document.getElementById('btn-modal-go-gen').addEventListener('click', () => {
    iosPwaModal.classList.add('hidden');
    document.getElementById('generator').scrollIntoView({ behavior: 'smooth' });
  });
  iosPwaModal.addEventListener('click', (e) => {
    if (e.target === iosPwaModal) iosPwaModal.classList.add('hidden');
  });

  document.getElementById('btn-back-landing').addEventListener('click', () => {
    switchToView('landing');
    syncGeneratorUI();
  });

  // Sensors for PWA mode
  let orientationActive = false;
  let motionActive = false;
  let smoothRoll = 0;
  let smoothPitch = 0;
  let gravityZ = 9.81;
  let tapInit = false;
  let firstTapTime = null;
  let lastPeakTime = 0;
  let tapCooldownUntil = 0;

  async function requestMotionPermissions(needOrient, needMotion) {
    try {
      if (needOrient && typeof DeviceOrientationEvent !== 'undefined' && typeof DeviceOrientationEvent.requestPermission === 'function') {
        await DeviceOrientationEvent.requestPermission();
      }
      if (needMotion && typeof DeviceMotionEvent !== 'undefined' && typeof DeviceMotionEvent.requestPermission === 'function') {
        await DeviceMotionEvent.requestPermission();
      }
    } catch (_) {}
  }

  function handleOrientation(e) {
    if (e.gamma == null || e.beta == null) return;
    smoothRoll += (e.gamma - smoothRoll) * 0.22;
    smoothPitch += (e.beta - smoothPitch) * 0.22;
    const tilt = Math.hypot(smoothRoll, smoothPitch);
    const isLevel = tilt <= 0.7;
    const dx = clamp(smoothRoll / 15, -1, 1) * 40;
    const dy = clamp(smoothPitch / 15, -1, 1) * 40;
    levelBubble.style.transform = `translate(${dx.toFixed(1)}px, ${dy.toFixed(1)}px)`;
    levelOverlay.classList.toggle('is-level', isLevel);
    levelReadout.textContent = isLevel ? '已水平 · 0.0°' : `${tilt.toFixed(1)}°`;
  }

  function handleMotion(e) {
    if (state.view !== 'pwa' || state.pwaScreen !== 'applying') return;
    const acc = e.accelerationIncludingGravity;
    if (!acc || acc.z == null) return;
    const now = performance.now();
    if (!tapInit) { gravityZ = acc.z; tapInit = true; return; }
    gravityZ = 0.85 * gravityZ + 0.15 * acc.z;
    const linearZ = Math.abs(acc.z - gravityZ);
    if (Math.abs(acc.x || 0) + Math.abs(acc.y || 0) > 6.2) { firstTapTime = null; return; }
    if (now < tapCooldownUntil) return;
    if (linearZ > 2.3 && (now - lastPeakTime) > 130) {
      lastPeakTime = now;
      if (firstTapTime !== null && (now - firstTapTime) >= 130 && (now - firstTapTime) <= 480) {
        firstTapTime = null;
        tapCooldownUntil = now + 650;
        state.showOutlineInApplying = !state.showOutlineInApplying;
        if (navigator.vibrate) navigator.vibrate(15);
        syncSensors();
        resizeAndDrawPWA();
      } else {
        firstTapTime = now;
      }
    } else if (firstTapTime !== null && (now - firstTapTime) > 500) {
      firstTapTime = null;
    }
  }

  function syncSensors() {
    const wantLevel = state.view === 'pwa' && supportsOrientation && state.showLevel &&
      (state.pwaScreen === 'home' || (state.pwaScreen === 'applying' && state.showOutlineInApplying));
    if (wantLevel && !orientationActive) {
      window.addEventListener('deviceorientation', handleOrientation);
      orientationActive = true;
    } else if (!wantLevel && orientationActive) {
      window.removeEventListener('deviceorientation', handleOrientation);
      orientationActive = false;
    }
    levelOverlay.classList.toggle('hidden', !wantLevel);
    levelOverlay.classList.toggle('preview-dim', state.pwaScreen === 'home');

    const wantTap = state.view === 'pwa' && supportsMotion && state.pwaScreen === 'applying';
    if (wantTap && !motionActive) {
      tapInit = false; firstTapTime = null; tapCooldownUntil = performance.now() + 400;
      window.addEventListener('devicemotion', handleMotion);
      motionActive = true;
    } else if (!wantTap && motionActive) {
      window.removeEventListener('devicemotion', handleMotion);
      motionActive = false;
    }
  }

  function stopAllSensors() {
    if (orientationActive) { window.removeEventListener('deviceorientation', handleOrientation); orientationActive = false; }
    if (motionActive) { window.removeEventListener('devicemotion', handleMotion); motionActive = false; }
    levelOverlay.classList.add('hidden');
  }

  // Two-finger hold exit in PWA applying mode
  const activeTouches = new Map();
  let holdStartMs = null;
  let holdRaf = null;
  let invalidatedUntilRelease = false;
  const RING_CIRC = 2 * Math.PI * 30;

  function resetHoldExit() {
    holdStartMs = null;
    if (holdRaf) { cancelAnimationFrame(holdRaf); holdRaf = null; }
    exitRingBox.classList.add('hidden');
    exitRingProgress.style.strokeDashoffset = String(RING_CIRC);
  }

  function tickHoldExit() {
    if (holdStartMs === null) return;
    const frac = clamp((performance.now() - holdStartMs) / 1000, 0, 1);
    if (frac > 0.05) {
      exitRingBox.classList.remove('hidden');
      exitRingProgress.style.strokeDashoffset = String(RING_CIRC * (1 - frac));
    }
    if (frac >= 1) {
      invalidatedUntilRelease = true;
      resetHoldExit();
      if (navigator.vibrate) navigator.vibrate(25);
      exitToPWAHome();
      return;
    }
    holdRaf = requestAnimationFrame(tickHoldExit);
  }

  function evaluateTouches() {
    if (activeTouches.size === 2 && !invalidatedUntilRelease) {
      if (holdStartMs === null) { holdStartMs = performance.now(); holdRaf = requestAnimationFrame(tickHoldExit); }
    } else {
      resetHoldExit();
    }
  }

  applyingGuard.addEventListener('touchstart', (e) => {
    e.preventDefault();
    for (const t of e.changedTouches) activeTouches.set(t.identifier, { x: t.clientX, y: t.clientY });
    evaluateTouches();
  }, { passive: false });

  applyingGuard.addEventListener('touchmove', (e) => {
    e.preventDefault();
    if (holdStartMs === null) return;
    for (const t of e.changedTouches) {
      const o = activeTouches.get(t.identifier);
      if (o && Math.hypot(t.clientX - o.x, t.clientY - o.y) > 14) {
        invalidatedUntilRelease = true;
        resetHoldExit();
        return;
      }
    }
  }, { passive: false });

  function onTouchDone(e) {
    e.preventDefault();
    for (const t of e.changedTouches) activeTouches.delete(t.identifier);
    if (activeTouches.size === 0) invalidatedUntilRelease = false;
    evaluateTouches();
  }
  applyingGuard.addEventListener('touchend', onTouchDone, { passive: false });
  applyingGuard.addEventListener('touchcancel', onTouchDone, { passive: false });

  let toastTimer = null;
  function showEntryToast() {
    clearTimeout(toastTimer);
    toastLine1.textContent = supportsMotion ? '轻敲桌面两下 显隐线条（纯黑查灰）' : (isMobileTouch ? '一屏直接清灰与对位' : '按空格键 显隐线条');
    toastLine2.textContent = isMobileTouch ? '双指静止长按屏幕 1 秒退出' : '按 Esc 键返回首页';
    entryToast.classList.remove('hidden', 'fade-out');
    toastTimer = setTimeout(() => {
      entryToast.classList.add('fade-out');
      toastTimer = setTimeout(() => entryToast.classList.add('hidden'), 360);
    }, 2200);
  }

  function exitToPWAHome() {
    clearTimeout(toastTimer);
    resetHoldExit();
    state.pwaScreen = 'home';
    applyingGuard.classList.add('hidden');
    inspectLayer.classList.add('hidden');
    pwaHome.classList.remove('hidden');
    releaseWakeLock();
    syncSensors();
    resizeAndDrawPWA();
  }

  function updateInspectUI() {
    const isRuler = state.inspectTab === 'ruler';
    inspectLegend.classList.toggle('hidden', !isRuler);
    rgbSubbar.classList.toggle('hidden', state.inspectTab !== 'screenTest');
    inspectControls.classList.toggle('hidden', !state.showInspectControls);

    document.querySelectorAll('.cap-btn').forEach((b) => b.classList.toggle('active', b.dataset.tab === state.inspectTab));
    document.querySelectorAll('.rgb-pill').forEach((b) => b.classList.toggle('active', b.dataset.rgb === state.inspectRgb));

    if (isRuler) {
      const dpr = window.devicePixelRatio || 1;
      inspectResInfo.textContent = `${Math.round(window.innerWidth * dpr)} × ${Math.round(window.innerHeight * dpr)} px · 约 ${profile.ppi} PPI`;
      rulerLegendList.innerHTML = RULER_BANDS.map((b) => {
        const mm = ((b.px / profile.ppi) * 25.4).toFixed(2);
        return `<div class="ruler-row">
          <span class="ruler-swatch" style="background:${b.color}"></span>
          <span class="mono" style="width:42px;text-align:left">${b.px} px</span>
          <span class="mono muted">≈ ${mm} mm</span>
          ${b.note ? `<span class="ruler-note">${b.note}</span>` : ''}
        </div>`;
      }).join('');
    }
  }

  // PWA controls
  document.getElementById('pwa-color-pills').addEventListener('click', (e) => {
    const btn = e.target.closest('.pill');
    if (!btn) return;
    state.colorKey = btn.dataset.color;
    syncPWAUI();
    resizeAndDrawPWA();
  });

  document.getElementById('pwa-width-pills').addEventListener('click', (e) => {
    const btn = e.target.closest('.pill');
    if (!btn) return;
    state.lineWidthPx = Number(btn.dataset.width);
    syncPWAUI();
    resizeAndDrawPWA();
  });

  pwaToggleLevel.addEventListener('change', async () => {
    if (pwaToggleLevel.checked) await requestMotionPermissions(true, false);
    state.showLevel = pwaToggleLevel.checked;
    syncSensors();
  });

  pwaToggleAxis.addEventListener('change', () => {
    state.showCenterAxis = pwaToggleAxis.checked;
    resizeAndDrawPWA();
  });

  document.getElementById('btn-start-applying').addEventListener('click', async () => {
    await requestMotionPermissions(state.showLevel, true);
    state.pwaScreen = 'applying';
    state.showOutlineInApplying = true;
    pwaHome.classList.add('hidden');
    applyingGuard.classList.remove('hidden');
    requestWakeLock();
    showEntryToast();
    syncSensors();
    resizeAndDrawPWA();
  });

  document.getElementById('btn-open-inspect').addEventListener('click', () => {
    state.pwaScreen = 'inspect';
    state.inspectTab = 'ruler';
    state.showInspectControls = true;
    pwaHome.classList.add('hidden');
    inspectLayer.classList.remove('hidden');
    requestWakeLock();
    updateInspectUI();
    syncSensors();
    resizeAndDrawPWA();
  });

  document.getElementById('btn-close-inspect').addEventListener('click', exitToPWAHome);

  inspectLayer.addEventListener('click', (e) => {
    if (e.target.closest('#inspect-controls')) return;
    state.showInspectControls = !state.showInspectControls;
    updateInspectUI();
  });

  document.querySelectorAll('.cap-btn').forEach((b) => {
    b.addEventListener('click', (e) => {
      e.stopPropagation();
      state.inspectTab = b.dataset.tab;
      updateInspectUI();
      resizeAndDrawPWA();
    });
  });

  document.querySelectorAll('.rgb-pill').forEach((b) => {
    b.addEventListener('click', (e) => {
      e.stopPropagation();
      state.inspectRgb = b.dataset.rgb;
      updateInspectUI();
      resizeAndDrawPWA();
    });
  });

  window.addEventListener('keydown', (e) => {
    if (state.view !== 'pwa') return;
    if (state.pwaScreen === 'applying') {
      if (e.code === 'Space') {
        e.preventDefault();
        state.showOutlineInApplying = !state.showOutlineInApplying;
        syncSensors();
        resizeAndDrawPWA();
      } else if (e.key === 'Escape') {
        exitToPWAHome();
      }
    } else if (state.pwaScreen === 'inspect' && e.key === 'Escape') {
      exitToPWAHome();
    }
  });

  window.addEventListener('resize', () => {
    if (state.view === 'pwa') {
      resizeAndDrawPWA();
      if (state.pwaScreen === 'inspect') updateInspectUI();
    }
  });

  if ('serviceWorker' in navigator) {
    window.addEventListener('load', () => {
      navigator.serviceWorker.register('./sw.js').catch(() => {});
    });
  }

  syncGeneratorUI();
  switchToView(state.view);
})();
