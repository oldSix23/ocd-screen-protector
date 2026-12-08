(() => {
  'use strict';

  const STORAGE_KEY = 'ocd_screen_protector_web_v1';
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

  // Environment & capability detection
  const ua = navigator.userAgent || '';
  const isIOS = /iPhone|iPad|iPod/i.test(ua);
  const isStandalone = window.navigator.standalone === true ||
    window.matchMedia('(display-mode: standalone)').matches ||
    window.matchMedia('(display-mode: fullscreen)').matches;
  const isMobileTouch = window.matchMedia('(pointer: coarse)').matches || 'ontouchstart' in window;
  const supportsOrientation = 'DeviceOrientationEvent' in window && isMobileTouch;
  const supportsMotion = 'DeviceMotionEvent' in window && isMobileTouch;

  // Smart default geometry estimation for modern smartphones
  function defaultProfile() {
    const dpr = window.devicePixelRatio || 1;
    const minSide = Math.min(window.screen.width, window.screen.height);
    const maxSide = Math.max(window.screen.width, window.screen.height);
    let cornerRadiusCss = isMobileTouch ? 42 : 16;
    let cutout = 'none';
    let cutoutYCss = 12;

    if (isIOS && dpr >= 3 && maxSide >= 840) {
      cornerRadiusCss = minSide >= 400 && maxSide >= 870 ? 60 : 53;
      cutout = 'island';
      cutoutYCss = maxSide >= 870 ? 14 : 11;
    } else if (isMobileTouch && maxSide / Math.max(minSide, 1) > 1.9) {
      cornerRadiusCss = 36;
      cutout = 'hole';
      cutoutYCss = 10;
    }
    return { cornerRadiusCss, cutout, cutoutYCss };
  }

  const defaults = defaultProfile();
  const state = {
    screen: 'home', // 'home' | 'applying' | 'inspect'
    colorKey: 'white',
    lineWidthPx: 2,
    showLevel: false,
    showCenterAxis: false,
    enableDeskTap: supportsMotion,
    cornerRadiusCss: defaults.cornerRadiusCss,
    cutout: defaults.cutout,
    cutoutYCss: defaults.cutoutYCss,
    insetOffsetPx: 0,
    showOutlineInApplying: true,
    inspectTab: 'ruler', // 'ruler' | 'white' | 'screenTest'
    inspectRgb: '#000000',
    showInspectControls: true
  };

  function loadPrefs() {
    try {
      const raw = localStorage.getItem(STORAGE_KEY);
      if (!raw) return;
      const saved = JSON.parse(raw);
      if (COLORS[saved.colorKey]) state.colorKey = saved.colorKey;
      if ([1, 2, 3].includes(saved.lineWidthPx)) state.lineWidthPx = saved.lineWidthPx;
      if (typeof saved.showLevel === 'boolean') state.showLevel = supportsOrientation && saved.showLevel;
      if (typeof saved.showCenterAxis === 'boolean') state.showCenterAxis = saved.showCenterAxis;
      if (typeof saved.enableDeskTap === 'boolean') state.enableDeskTap = supportsMotion && saved.enableDeskTap;
      if (typeof saved.cornerRadiusCss === 'number') state.cornerRadiusCss = clamp(saved.cornerRadiusCss, 0, 72);
      if (['none', 'island', 'hole'].includes(saved.cutout)) state.cutout = saved.cutout;
      if (typeof saved.cutoutYCss === 'number') state.cutoutYCss = clamp(saved.cutoutYCss, 4, 32);
      if (typeof saved.insetOffsetPx === 'number') state.insetOffsetPx = clamp(saved.insetOffsetPx, 0, 6);
    } catch (_) {}
  }

  function savePrefs() {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify({
        colorKey: state.colorKey,
        lineWidthPx: state.lineWidthPx,
        showLevel: state.showLevel,
        showCenterAxis: state.showCenterAxis,
        enableDeskTap: state.enableDeskTap,
        cornerRadiusCss: state.cornerRadiusCss,
        cutout: state.cutout,
        cutoutYCss: state.cutoutYCss,
        insetOffsetPx: state.insetOffsetPx
      }));
    } catch (_) {}
  }

  function clamp(v, min, max) {
    return Math.min(max, Math.max(min, v));
  }

  // DOM references
  const canvas = document.getElementById('screen-canvas');
  const ctx = canvas.getContext('2d');
  const homeScreen = document.getElementById('home-screen');
  const iosPwaTip = document.getElementById('ios-pwa-tip');
  const levelOverlay = document.getElementById('level-overlay');
  const levelBubble = document.getElementById('level-bubble');
  const levelReadout = document.getElementById('level-readout');
  const levelRow = document.getElementById('level-row');
  const toggleLevel = document.getElementById('toggle-level');
  const homeTriggerHint = document.getElementById('home-trigger-hint');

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

  const advancedBackdrop = document.getElementById('advanced-backdrop');
  const toggleCenterAxis = document.getElementById('toggle-center-axis');
  const desktapRow = document.getElementById('desktap-row');
  const toggleDesktap = document.getElementById('toggle-desktap');
  const rangeRadius = document.getElementById('range-radius');
  const valRadius = document.getElementById('val-radius');
  const selectCutout = document.getElementById('select-cutout');
  const cutoutYRow = document.getElementById('cutout-y-row');
  const rangeCutoutY = document.getElementById('range-cutout-y');
  const valCutoutY = document.getElementById('val-cutout-y');
  const rangeInset = document.getElementById('range-inset');
  const valInset = document.getElementById('val-inset');
  const deviceMeta = document.getElementById('device-meta');

  // Wake Lock manager
  let wakeLock = null;
  async function requestWakeLock() {
    if (!('wakeLock' in navigator)) return;
    try {
      wakeLock = await navigator.wakeLock.request('screen');
    } catch (_) {}
  }
  async function releaseWakeLock() {
    if (wakeLock) {
      try { await wakeLock.release(); } catch (_) {}
      wakeLock = null;
    }
  }

  // Fullscreen helper (Android Chrome / Desktop)
  async function enterFullscreenIfSupported() {
    const el = document.documentElement;
    if (document.fullscreenElement || !el.requestFullscreen) return;
    try { await el.requestFullscreen(); } catch (_) {}
  }
  async function exitFullscreenIfActive() {
    if (!document.fullscreenElement || !document.exitFullscreen) return;
    try { await document.exitFullscreen(); } catch (_) {}
  }

  // Estimated PPI for ruler mm display (web browsers don't expose exact hardware PPI)
  function estimatedPPI() {
    const dpr = window.devicePixelRatio || 1;
    if (isIOS) return dpr >= 3 ? 460 : 326;
    if (isMobileTouch) return Math.round(dpr * 150);
    return Math.round(dpr * 96);
  }

  // Physical-pixel Canvas rendering
  function resizeAndDraw() {
    const dpr = window.devicePixelRatio || 1;
    const cssW = window.innerWidth;
    const cssH = window.innerHeight;
    const physW = Math.max(1, Math.round(cssW * dpr));
    const physH = Math.max(1, Math.round(cssH * dpr));

    if (canvas.width !== physW || canvas.height !== physH) {
      canvas.width = physW;
      canvas.height = physH;
    }

    ctx.setTransform(1, 0, 0, 1, 0, 0);

    if (state.screen === 'inspect') {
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
      drawOcclusionRuler(physW, physH, dpr);
      return;
    }

    // Home or Applying
    ctx.fillStyle = '#000000';
    ctx.fillRect(0, 0, physW, physH);

    if (state.screen === 'applying' && !state.showOutlineInApplying) {
      return;
    }

    const strokePx = state.lineWidthPx;
    const insetPx = state.insetOffsetPx + strokePx / 2;
    const radiusPx = Math.max(0, state.cornerRadiusCss * dpr - insetPx);
    const color = COLORS[state.colorKey] || '#FFFFFF';

    ctx.strokeStyle = color;
    ctx.lineWidth = strokePx;
    strokeRoundedRect(ctx, insetPx, insetPx, physW - insetPx * 2, physH - insetPx * 2, radiusPx);

    // Optional dashed center axis for non-black-border / hydrogel films
    if (state.showCenterAxis) {
      ctx.save();
      ctx.strokeStyle = color;
      ctx.globalAlpha = 0.34;
      ctx.lineWidth = 1;
      ctx.setLineDash([Math.round(6 * dpr), Math.round(6 * dpr)]);
      ctx.beginPath();
      ctx.moveTo(Math.round(physW / 2) + 0.5, 0);
      ctx.lineTo(Math.round(physW / 2) + 0.5, physH);
      ctx.moveTo(0, Math.round(physH / 2) + 0.5);
      ctx.lineTo(physW, Math.round(physH / 2) + 0.5);
      ctx.stroke();
      ctx.restore();
    }

    // Optional top cutout outline
    if (state.cutout === 'island') {
      const cw = 126 * dpr + strokePx * 2;
      const ch = 37 * dpr + strokePx * 2;
      const cx = (physW - cw) / 2;
      const cy = Math.max(2, state.cutoutYCss * dpr - strokePx);
      strokeRoundedRect(ctx, cx, cy, cw, ch, ch / 2);
    } else if (state.cutout === 'hole') {
      const r = 10 * dpr + strokePx;
      const cx = physW / 2;
      const cy = Math.max(r + 2, state.cutoutYCss * dpr + r);
      ctx.beginPath();
      ctx.arc(cx, cy, r, 0, Math.PI * 2);
      ctx.stroke();
    }
  }

  function drawOcclusionRuler(physW, physH, dpr) {
    ctx.fillStyle = '#000000';
    ctx.fillRect(0, 0, physW, physH);

    for (const band of RULER_BANDS) {
      const depth = band.px === 1 ? 0 : band.px;
      const inset = depth + 0.5;
      const radiusPx = Math.max(0, state.cornerRadiusCss * dpr - inset);
      ctx.strokeStyle = band.color;
      ctx.lineWidth = 1;
      strokeRoundedRect(ctx, inset, inset, physW - inset * 2, physH - inset * 2, radiusPx);
    }
  }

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

  // Sensors: Level & Desk-Tap
  let orientationActive = false;
  let motionActive = false;
  let smoothRoll = 0;
  let smoothPitch = 0;

  let gravityZ = 9.81;
  let tapInit = false;
  let firstTapTime = null;
  let lastPeakTime = 0;
  let tapCooldownUntil = 0;

  async function requestMotionPermissionsIfNeeded(needOrientation, needMotion) {
    try {
      if (needOrientation && typeof DeviceOrientationEvent !== 'undefined' && typeof DeviceOrientationEvent.requestPermission === 'function') {
        await DeviceOrientationEvent.requestPermission();
      }
      if (needMotion && typeof DeviceMotionEvent !== 'undefined' && typeof DeviceMotionEvent.requestPermission === 'function') {
        await DeviceMotionEvent.requestPermission();
      }
    } catch (_) {}
  }

  function handleOrientation(e) {
    if (e.gamma == null || e.beta == null) return;
    const alpha = 0.22;
    smoothRoll += (e.gamma - smoothRoll) * alpha;
    smoothPitch += (e.beta - smoothPitch) * alpha;

    const tilt = Math.hypot(smoothRoll, smoothPitch);
    const isLevel = tilt <= 0.7;
    const dx = clamp(smoothRoll / 15, -1, 1) * 40;
    const dy = clamp(smoothPitch / 15, -1, 1) * 40;

    levelBubble.style.transform = `translate(${dx.toFixed(1)}px, ${dy.toFixed(1)}px)`;
    levelOverlay.classList.toggle('is-level', isLevel);
    levelReadout.textContent = isLevel ? '已水平 · 0.0°' : `${tilt.toFixed(1)}°`;
  }

  function handleMotion(e) {
    if (state.screen !== 'applying' || !state.enableDeskTap) return;
    const acc = e.accelerationIncludingGravity;
    if (!acc || acc.z == null) return;
    const now = performance.now();

    if (!tapInit) {
      gravityZ = acc.z;
      tapInit = true;
      return;
    }

    gravityZ = 0.85 * gravityZ + 0.15 * acc.z;
    const linearZ = Math.abs(acc.z - gravityZ);

    if (Math.abs(acc.x || 0) + Math.abs(acc.y || 0) > 6.2) {
      firstTapTime = null;
      return;
    }
    if (now < tapCooldownUntil) return;

    if (linearZ > 2.3 && (now - lastPeakTime) > 130) {
      lastPeakTime = now;
      if (firstTapTime !== null) {
        const interval = now - firstTapTime;
        if (interval >= 130 && interval <= 480) {
          firstTapTime = null;
          tapCooldownUntil = now + 650;
          toggleOutlineInApplying();
        } else {
          firstTapTime = now;
        }
      } else {
        firstTapTime = now;
      }
    } else if (firstTapTime !== null && (now - firstTapTime) > 500) {
      firstTapTime = null;
    }
  }

  function syncSensors() {
    const wantLevel = supportsOrientation && state.showLevel &&
      (state.screen === 'home' || (state.screen === 'applying' && state.showOutlineInApplying));

    if (wantLevel && !orientationActive) {
      window.addEventListener('deviceorientation', handleOrientation);
      orientationActive = true;
    } else if (!wantLevel && orientationActive) {
      window.removeEventListener('deviceorientation', handleOrientation);
      orientationActive = false;
    }

    levelOverlay.classList.toggle('hidden', !wantLevel);
    levelOverlay.classList.toggle('preview-dim', state.screen === 'home');

    const wantTap = supportsMotion && state.screen === 'applying' && state.enableDeskTap;
    if (wantTap && !motionActive) {
      tapInit = false;
      firstTapTime = null;
      tapCooldownUntil = performance.now() + 400;
      window.addEventListener('devicemotion', handleMotion);
      motionActive = true;
    } else if (!wantTap && motionActive) {
      window.removeEventListener('devicemotion', handleMotion);
      motionActive = false;
    }
  }

  // Two-finger stationary 1s hold exit guard
  const activeTouches = new Map();
  let holdStartMs = null;
  let holdRaf = null;
  let invalidatedUntilRelease = false;
  const RING_CIRCUMFERENCE = 2 * Math.PI * 30;

  function resetHoldExit() {
    holdStartMs = null;
    if (holdRaf) {
      cancelAnimationFrame(holdRaf);
      holdRaf = null;
    }
    exitRingBox.classList.add('hidden');
    exitRingProgress.style.strokeDashoffset = String(RING_CIRCUMFERENCE);
  }

  function tickHoldExit() {
    if (holdStartMs === null) return;
    const frac = clamp((performance.now() - holdStartMs) / 1000, 0, 1);
    if (frac > 0.05) {
      exitRingBox.classList.remove('hidden');
      exitRingProgress.style.strokeDashoffset = String(RING_CIRCUMFERENCE * (1 - frac));
    }
    if (frac >= 1) {
      invalidatedUntilRelease = true;
      resetHoldExit();
      if (navigator.vibrate) navigator.vibrate(25);
      exitToHome();
      return;
    }
    holdRaf = requestAnimationFrame(tickHoldExit);
  }

  function evaluateApplyingTouches() {
    if (activeTouches.size === 2 && !invalidatedUntilRelease) {
      if (holdStartMs === null) {
        holdStartMs = performance.now();
        holdRaf = requestAnimationFrame(tickHoldExit);
      }
    } else {
      resetHoldExit();
    }
  }

  applyingGuard.addEventListener('touchstart', (e) => {
    e.preventDefault();
    for (const t of e.changedTouches) {
      activeTouches.set(t.identifier, { x: t.clientX, y: t.clientY });
    }
    evaluateApplyingTouches();
  }, { passive: false });

  applyingGuard.addEventListener('touchmove', (e) => {
    e.preventDefault();
    if (holdStartMs === null) return;
    for (const t of e.changedTouches) {
      const origin = activeTouches.get(t.identifier);
      if (!origin) continue;
      if (Math.hypot(t.clientX - origin.x, t.clientY - origin.y) > 14) {
        invalidatedUntilRelease = true;
        resetHoldExit();
        return;
      }
    }
  }, { passive: false });

  function handleTouchFinish(e) {
    e.preventDefault();
    for (const t of e.changedTouches) {
      activeTouches.delete(t.identifier);
    }
    if (activeTouches.size === 0) {
      invalidatedUntilRelease = false;
    }
    evaluateApplyingTouches();
  }
  applyingGuard.addEventListener('touchend', handleTouchFinish, { passive: false });
  applyingGuard.addEventListener('touchcancel', handleTouchFinish, { passive: false });

  // Desktop preview convenience (double-click to toggle pure black, Esc to exit)
  window.addEventListener('keydown', (e) => {
    if (state.screen === 'applying') {
      if (e.code === 'Space') {
        e.preventDefault();
        toggleOutlineInApplying();
      } else if (e.key === 'Escape') {
        exitToHome();
      }
    } else if (state.screen === 'inspect' && e.key === 'Escape') {
      exitToHome();
    }
  });

  let toastTimer = null;
  function showEntryToast() {
    clearTimeout(toastTimer);
    if (state.enableDeskTap && supportsMotion) {
      toastLine1.textContent = '轻敲桌面两下 显隐线条（纯黑查灰）';
    } else if (!isMobileTouch) {
      toastLine1.textContent = '按空格键 显隐线条 · 按 Esc 退出';
    } else {
      toastLine1.textContent = '一屏直接清灰与对位';
    }
    toastLine2.textContent = isMobileTouch ? '双指静止长按屏幕 1 秒退出' : '按 Esc 键返回首页';
    entryToast.classList.remove('hidden', 'fade-out');
    toastTimer = setTimeout(() => {
      entryToast.classList.add('fade-out');
      toastTimer = setTimeout(() => entryToast.classList.add('hidden'), 360);
    }, 2200);
  }

  function toggleOutlineInApplying() {
    state.showOutlineInApplying = !state.showOutlineInApplying;
    if (navigator.vibrate) navigator.vibrate(15);
    syncSensors();
    resizeAndDraw();
  }

  async function enterApplyingMode() {
    await requestMotionPermissionsIfNeeded(state.showLevel, state.enableDeskTap);
    state.screen = 'applying';
    state.showOutlineInApplying = true;
    activeTouches.clear();
    invalidatedUntilRelease = false;
    resetHoldExit();

    homeScreen.classList.add('hidden');
    inspectLayer.classList.add('hidden');
    applyingGuard.classList.remove('hidden');

    enterFullscreenIfSupported();
    requestWakeLock();
    showEntryToast();
    syncSensors();
    resizeAndDraw();
  }

  function enterInspectMode() {
    state.screen = 'inspect';
    state.inspectTab = 'ruler';
    state.showInspectControls = true;

    homeScreen.classList.add('hidden');
    applyingGuard.classList.add('hidden');
    inspectLayer.classList.remove('hidden');

    enterFullscreenIfSupported();
    requestWakeLock();
    updateInspectUI();
    syncSensors();
    resizeAndDraw();
  }

  function exitToHome() {
    clearTimeout(toastTimer);
    resetHoldExit();
    state.screen = 'home';

    applyingGuard.classList.add('hidden');
    inspectLayer.classList.add('hidden');
    homeScreen.classList.remove('hidden');

    releaseWakeLock();
    exitFullscreenIfActive();
    syncSensors();
    resizeAndDraw();
  }

  function updateInspectUI() {
    const isRuler = state.inspectTab === 'ruler';
    const isScreenTest = state.inspectTab === 'screenTest';

    inspectLegend.classList.toggle('hidden', !isRuler);
    rgbSubbar.classList.toggle('hidden', !isScreenTest);
    inspectControls.classList.toggle('hidden', !state.showInspectControls);

    document.querySelectorAll('.cap-btn').forEach((btn) => {
      btn.classList.toggle('active', btn.dataset.tab === state.inspectTab);
    });
    document.querySelectorAll('.rgb-pill').forEach((btn) => {
      btn.classList.toggle('active', btn.dataset.rgb === state.inspectRgb);
    });

    if (isRuler) {
      const dpr = window.devicePixelRatio || 1;
      const ppi = estimatedPPI();
      const pw = Math.round(window.innerWidth * dpr);
      const ph = Math.round(window.innerHeight * dpr);
      inspectResInfo.textContent = `${pw} × ${ph} px · 约 ${ppi} PPI (DPR ${dpr.toFixed(1)}x)`;
      rulerLegendList.innerHTML = RULER_BANDS.map((b) => {
        const mm = ((b.px / ppi) * 25.4).toFixed(2);
        return `<div class="ruler-row">
          <span class="ruler-swatch" style="background:${b.color}"></span>
          <span class="mono" style="width:42px;text-align:left">${b.px} px</span>
          <span class="mono muted">≈ ${mm} mm</span>
          ${b.note ? `<span class="ruler-note">${b.note}</span>` : ''}
        </div>`;
      }).join('');
    }
  }

  function syncUI() {
    // Capability-driven UI hiding
    iosPwaTip.classList.toggle('hidden', !(isIOS && !isStandalone));
    levelRow.classList.toggle('hidden', !supportsOrientation);
    desktapRow.classList.toggle('hidden', !supportsMotion);

    document.querySelectorAll('#color-pills .pill').forEach((btn) => {
      btn.classList.toggle('active', btn.dataset.color === state.colorKey);
    });
    document.querySelectorAll('#width-pills .pill').forEach((btn) => {
      btn.classList.toggle('active', Number(btn.dataset.width) === state.lineWidthPx);
    });

    toggleLevel.checked = state.showLevel;
    toggleCenterAxis.checked = state.showCenterAxis;
    toggleDesktap.checked = state.enableDeskTap;

    rangeRadius.value = String(state.cornerRadiusCss);
    valRadius.textContent = `${state.cornerRadiusCss} CSS px`;

    selectCutout.value = state.cutout;
    cutoutYRow.classList.toggle('hidden', state.cutout === 'none');
    rangeCutoutY.value = String(state.cutoutYCss);
    valCutoutY.textContent = `${state.cutoutYCss} CSS px`;

    rangeInset.value = String(state.insetOffsetPx);
    valInset.textContent = `${state.insetOffsetPx} px`;

    if (supportsMotion && state.enableDeskTap) {
      homeTriggerHint.textContent = '建议调高亮度 · 敲桌面两下显隐纯黑 · 双指长按退出';
    } else if (!isMobileTouch) {
      homeTriggerHint.textContent = '桌面预览：空格显隐线条 · Esc 退出';
    } else {
      homeTriggerHint.textContent = '建议调高屏幕亮度 · 双指静止长按 1 秒退出';
    }

    const dpr = window.devicePixelRatio || 1;
    deviceMeta.textContent = `视口 ${window.innerWidth}×${window.innerHeight} · 物理 ${Math.round(window.innerWidth * dpr)}×${Math.round(window.innerHeight * dpr)} px · Web PWA v1.1.0`;
  }

  // Event bindings
  document.getElementById('color-pills').addEventListener('click', (e) => {
    const btn = e.target.closest('.pill');
    if (!btn) return;
    state.colorKey = btn.dataset.color;
    savePrefs();
    syncUI();
    resizeAndDraw();
  });

  document.getElementById('width-pills').addEventListener('click', (e) => {
    const btn = e.target.closest('.pill');
    if (!btn) return;
    state.lineWidthPx = Number(btn.dataset.width);
    savePrefs();
    syncUI();
    resizeAndDraw();
  });

  toggleLevel.addEventListener('change', async () => {
    if (toggleLevel.checked) {
      await requestMotionPermissionsIfNeeded(true, false);
    }
    state.showLevel = toggleLevel.checked;
    savePrefs();
    syncSensors();
  });

  document.getElementById('btn-start-applying').addEventListener('click', enterApplyingMode);
  document.getElementById('btn-open-inspect').addEventListener('click', enterInspectMode);
  document.getElementById('btn-close-inspect').addEventListener('click', exitToHome);

  inspectLayer.addEventListener('click', (e) => {
    if (e.target.closest('#inspect-controls')) return;
    state.showInspectControls = !state.showInspectControls;
    updateInspectUI();
  });

  document.querySelectorAll('.cap-btn').forEach((btn) => {
    btn.addEventListener('click', (e) => {
      e.stopPropagation();
      state.inspectTab = btn.dataset.tab;
      updateInspectUI();
      resizeAndDraw();
    });
  });

  document.querySelectorAll('.rgb-pill').forEach((btn) => {
    btn.addEventListener('click', (e) => {
      e.stopPropagation();
      state.inspectRgb = btn.dataset.rgb;
      updateInspectUI();
      resizeAndDraw();
    });
  });

  document.getElementById('btn-open-advanced').addEventListener('click', () => {
    advancedBackdrop.classList.remove('hidden');
  });
  document.getElementById('btn-close-advanced').addEventListener('click', () => {
    advancedBackdrop.classList.add('hidden');
  });
  advancedBackdrop.addEventListener('click', (e) => {
    if (e.target === advancedBackdrop) advancedBackdrop.classList.add('hidden');
  });

  toggleCenterAxis.addEventListener('change', () => {
    state.showCenterAxis = toggleCenterAxis.checked;
    savePrefs();
    resizeAndDraw();
  });

  toggleDesktap.addEventListener('change', async () => {
    if (toggleDesktap.checked) {
      await requestMotionPermissionsIfNeeded(false, true);
    }
    state.enableDeskTap = toggleDesktap.checked;
    savePrefs();
    syncUI();
  });

  rangeRadius.addEventListener('input', () => {
    state.cornerRadiusCss = Number(rangeRadius.value);
    savePrefs();
    syncUI();
    resizeAndDraw();
  });

  selectCutout.addEventListener('change', () => {
    state.cutout = selectCutout.value;
    savePrefs();
    syncUI();
    resizeAndDraw();
  });

  rangeCutoutY.addEventListener('input', () => {
    state.cutoutYCss = Number(rangeCutoutY.value);
    savePrefs();
    syncUI();
    resizeAndDraw();
  });

  rangeInset.addEventListener('input', () => {
    state.insetOffsetPx = Number(rangeInset.value);
    savePrefs();
    syncUI();
    resizeAndDraw();
  });

  document.getElementById('btn-reset-calibration').addEventListener('click', () => {
    const d = defaultProfile();
    state.cornerRadiusCss = d.cornerRadiusCss;
    state.cutout = d.cutout;
    state.cutoutYCss = d.cutoutYCss;
    state.insetOffsetPx = 0;
    savePrefs();
    syncUI();
    resizeAndDraw();
  });

  window.addEventListener('resize', () => {
    syncUI();
    resizeAndDraw();
    if (state.screen === 'inspect') updateInspectUI();
  });

  document.addEventListener('visibilitychange', () => {
    if (document.visibilityState === 'visible' && state.screen !== 'home') {
      requestWakeLock();
    }
  });

  // Register Service Worker for offline PWA capability
  if ('serviceWorker' in navigator) {
    window.addEventListener('load', () => {
      navigator.serviceWorker.register('./sw.js').catch(() => {});
    });
  }

  loadPrefs();
  syncUI();
  syncSensors();
  resizeAndDraw();
})();
