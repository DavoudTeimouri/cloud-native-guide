/**
 * SDS Diagram - Reusable interactive zoom/pan controller for SVG architecture diagrams.
 * No heavyweight dependencies. Works on any SVG container with class `sds-diagram`.
 */
class SDSDiagram {
  constructor(container) {
    this.container = container;
    this.svg = container.querySelector('svg');
    if (!this.svg) return;

    this.scale = 1;
    this.tx = 0;
    this.ty = 0;
    this.minScale = 0.2;
    this.maxScale = 5;
    this.isPanning = false;
    this.startPoint = { x: 0, y: 0 };
    this.pointerId = null;
    this.wheelTimeout = null;

    // Toolbar elements
    this.toolbar = null;
    this.zoomLabel = null;

    // Info panel
    this.infoPanel = null;

    this.init();
  }

  init() {
    this.createToolbar();
    this.createInfoPanel();
    this.bindEvents();
    this.fit();
    this.renderTransform();
  }

  /* ── Toolbar ─────────────────────────────────────────────────────────── */
  createToolbar() {
    this.toolbar = document.createElement('div');
    this.toolbar.className = 'sds-toolbar';

    const btns = [
      { label: '−', action: () => this.zoomBy(-0.2), title: 'Zoom out' },
      { label: 'Fit', action: () => this.fit(), title: 'Fit to screen' },
      { label: '⟲', action: () => this.reset(), title: 'Reset zoom (100%)' },
      { label: '+', action: () => this.zoomBy(0.2), title: 'Zoom in' },
      { label: '⤢', action: () => this.toggleFullscreen(), title: 'Fullscreen' },
    ];

    this.zoomLabel = document.createElement('div');
    this.zoomLabel.className = 'sds-zoom-label';
    this.zoomLabel.textContent = '100%';

    btns.forEach(({ label, action, title }) => {
      const b = document.createElement('button');
      b.type = 'button';
      b.className = 'sds-btn';
      b.textContent = label;
      b.title = title;
      b.addEventListener('click', (e) => {
        e.stopPropagation();
        action();
      });
      this.toolbar.appendChild(b);
    });

    this.toolbar.appendChild(this.zoomLabel);

    // Layer visibility toggles
    const layers = this.svg.querySelectorAll('.sds-layer');
    const layerNames = [...new Set(Array.from(layers).map(l => l.getAttribute('data-layer')))];
    if (layerNames.length > 1) {
      const sep = document.createElement('span');
      sep.className = 'sds-toolbar-sep';
      this.toolbar.appendChild(sep);

      layerNames.forEach((name) => {
        const cb = document.createElement('input');
        cb.type = 'checkbox';
        cb.checked = true;
        cb.className = 'sds-layer-toggle';
        cb.id = `layer-${name}-${this.svg.id || 'diagram'}`;
        cb.addEventListener('change', (e) => this.toggleLayer(name, e.target.checked));

        const lbl = document.createElement('label');
        lbl.className = 'sds-layer-label';
        lbl.textContent = name;
        lbl.htmlFor = cb.id;

        const wrap = document.createElement('span');
        wrap.className = 'sds-layer-control';
        wrap.appendChild(cb);
        wrap.appendChild(lbl);
        this.toolbar.appendChild(wrap);
      });
    }

    this.container.appendChild(this.toolbar);
  }

  createInfoPanel() {
    this.infoPanel = document.createElement('div');
    this.infoPanel.className = 'sds-info-panel';
    this.infoPanel.setAttribute('aria-live', 'polite');
    this.infoPanel.innerHTML = '<div class="sds-info-header">Select a component</div><div class="sds-info-content"></div>';
    this.container.appendChild(this.infoPanel);
  }

  /* ── Event binding ───────────────────────────────────────────────────── */
  bindEvents() {
    // Wheel zoom (cursor-centered)
    this.container.addEventListener('wheel', (e) => {
      if (e.ctrlKey) {
        e.preventDefault();
        const delta = -Math.sign(e.deltaY) * 0.15;
        this.zoomBy(delta, { x: e.clientX, y: e.clientY });
      } else if (this.scale !== 1) {
        // When zoomed in, wheel over diagram pans instead of page scroll
        e.preventDefault();
        this.panBy(e.deltaY > 0 ? 0 : 0, e.deltaY);
      }
    }, { passive: false });

    // Prevent page scroll while wheeling over diagram
    this.container.addEventListener('mouseenter', () => {
      this.container.classList.add('sds-active');
    });
    this.container.addEventListener('mouseleave', () => {
      this.container.classList.remove('sds-active');
    });

    // Pointer events for pan
    this.container.addEventListener('pointerdown', (e) => this.onPointerDown(e));
    this.container.addEventListener('pointermove', (e) => this.onPointerMove(e));
    this.container.addEventListener('pointerup', (e) => this.onPointerUp(e));
    this.container.addEventListener('pointerleave', (e) => this.onPointerUp(e));
    this.container.addEventListener('pointercancel', (e) => this.onPointerUp(e));

    // Touch gestures (basic two-finger zoom placeholder - single finger pans)
    this.container.addEventListener('touchstart', (e) => {
      if (e.touches.length === 1) {
        this.isPanning = true;
        this.startPoint = { x: e.touches[0].clientX - this.tx, y: e.touches[0].clientY - this.ty };
        this.container.style.touchAction = 'none';
      }
    }, { passive: false });
    this.container.addEventListener('touchmove', (e) => {
      if (this.isPanning && e.touches.length === 1) {
        e.preventDefault();
        this.tx = e.touches[0].clientX - this.startPoint.x;
        this.ty = e.touches[0].clientY - this.startPoint.y;
        this.renderTransform();
      }
    }, { passive: false });
    this.container.addEventListener('touchend', () => {
      this.isPanning = false;
      this.container.style.touchAction = '';
    });

    // Component selection
    this.svg.addEventListener('click', (e) => {
      const target = e.target.closest('[data-component]');
      if (target) {
        e.preventDefault();
        this.selectComponent(target);
      }
    });

    // Keyboard: Escape exits fullscreen
    document.addEventListener('keydown', (e) => {
      if (e.key === 'Escape' && this.isFullscreen) {
        this.exitFullscreen();
      }
    });
  }

  onPointerDown(e) {
    if (e.button !== 0 && e.pointerType !== 'touch') return;
    if (e.target.closest('button, input, select, textarea, a')) return;

    this.isPanning = true;
    this.pointerId = e.pointerId;
    this.startPoint = { x: e.clientX - this.tx, y: e.clientY - this.ty };
    this.container.setPointerCapture(e.pointerId);
    this.container.style.cursor = 'grabbing';
    this.svg.style.cursor = 'grabbing';
  }

  onPointerMove(e) {
    if (!this.isPanning || e.pointerId !== this.pointerId) return;
    e.preventDefault();
    this.tx = e.clientX - this.startPoint.x;
    this.ty = e.clientY - this.startPoint.y;
    this.renderTransform();
  }

  onPointerUp(e) {
    if (e.pointerId !== this.pointerId) return;
    this.isPanning = false;
    this.pointerId = null;
    try { this.container.releasePointerCapture(e.pointerId); } catch (_) {}
    this.container.style.cursor = '';
    this.svg.style.cursor = '';
  }

  panBy(dx, dy) {
    this.tx += dx;
    this.ty += dy;
    this.renderTransform();
  }

  /* ── Zoom ────────────────────────────────────────────────────────────── */
  zoomBy(delta, center) {
    const newScale = Math.min(Math.max(this.scale + delta, this.minScale), this.maxScale);
    if (newScale === this.scale) return;

    if (center) {
      // Cursor-centered zoom: adjust translation so cursor stays on same point
      const svgRect = this.svg.getBoundingClientRect();
      const cx = center.x - svgRect.left;
      const cy = center.y - svgRect.top;

      // Point in SVG coordinates before zoom
      const ptBefore = this.screenToSvg(cx, cy);

      this.scale = newScale;
      this.renderTransform();

      const ptAfter = this.screenToSvg(cx, cy);
      this.tx += (ptBefore.x - ptAfter.x) * this.scale;
      this.ty += (ptBefore.y - ptAfter.y) * this.scale;
    } else {
      this.scale = newScale;
    }
    this.renderTransform();
    this.updateZoomLabel();
  }

  zoomTo(scale, center) {
    const delta = scale - this.scale;
    this.zoomBy(delta, center);
  }

  fit() {
    const rect = this.container.getBoundingClientRect();
    const svgRect = this.svg.getBoundingClientRect();
    if (!svgRect.width || !svgRect.height) return;

    const scaleX = (rect.width - 40) / svgRect.width;
    const scaleY = (rect.height - 120) / svgRect.height; // room for toolbar
    const scale = Math.min(Math.max(Math.min(scaleX, scaleY), this.minScale), this.maxScale);

    this.scale = scale;
    this.tx = (rect.width - svgRect.width * scale) / 2;
    this.ty = (rect.height - svgRect.height * scale - 40) / 2;
    this.renderTransform();
    this.updateZoomLabel();
  }

  reset() {
    this.scale = 1;
    this.tx = 0;
    this.ty = 0;
    this.renderTransform();
    this.updateZoomLabel();
  }

  toggleFullscreen() {
    if (this.isFullscreen) {
      this.exitFullscreen();
    } else {
      this.enterFullscreen();
    }
  }

  enterFullscreen() {
    if (this.container.requestFullscreen) {
      this.container.requestFullscreen();
    }
    this.isFullscreen = true;
    this.updateToolbarFullscreenIcon();
  }

  exitFullscreen() {
    if (document.exitFullscreen) {
      document.exitFullscreen();
    }
    this.isFullscreen = false;
    this.updateToolbarFullscreenIcon();
  }

  updateToolbarFullscreenIcon() {
    // handled via CSS :fullscreen selector mostly; keep state for keyboard
  }

  updateZoomLabel() {
    if (this.zoomLabel) {
      this.zoomLabel.textContent = Math.round(this.scale * 100) + '%';
    }
  }

  renderTransform() {
    this.svg.style.transformOrigin = '0 0';
    this.svg.style.transform = `translate(${this.tx}px, ${this.ty}px) scale(${this.scale})`;
  }

  screenToSvg(sx, sy) {
    const pt = this.svg.createSVGPoint();
    pt.x = sx - this.tx;
    pt.y = sy - this.ty;
    return pt.matrixTransform(this.svg.getScreenCTM().inverse());
  }

  /* ── Interaction ─────────────────────────────────────────────────────── */
  selectComponent(el) {
    // Clear previous
    this.svg.querySelectorAll('[data-component]').forEach(n => n.classList.remove('sds-selected'));
    el.classList.add('sds-selected');

    const name = el.getAttribute('data-component') || el.getAttribute('id') || 'Component';
    const desc = el.getAttribute('data-description') || '';
    const type = el.getAttribute('data-type') || '';
    const layer = el.getAttribute('data-layer') || '';

    const content = this.infoPanel.querySelector('.sds-info-content');
    content.innerHTML = `
      <div class="sds-info-name">${this.escapeHtml(name)}</div>
      ${type ? `<div class="sds-info-type">${this.escapeHtml(type)}</div>` : ''}
      ${desc ? `<div class="sds-info-desc">${this.escapeHtml(desc)}</div>` : ''}
      ${layer ? `<div class="sds-info-layer">Layer: ${this.escapeHtml(layer)}</div>` : ''}
    `;
    this.infoPanel.classList.add('sds-info-visible');

    // Auto-hide after 8 seconds
    clearTimeout(this.infoHideTimer);
    this.infoHideTimer = setTimeout(() => {
      this.infoPanel.classList.remove('sds-info-visible');
      el.classList.remove('sds-selected');
    }, 8000);
  }

  toggleLayer(layerName, visible) {
    this.svg.querySelectorAll(`.sds-layer[data-layer="${layerName}"]`).forEach(g => {
      g.style.display = visible ? '' : 'none';
    });
  }

  escapeHtml(text) {
    const div = document.createElement('div');
    div.textContent = text;
    return div.innerHTML;
  }

  destroy() {
    // cleanup
  }
}

/* ── Auto-initialize all diagrams ─────────────────────────────────────── */
function initSDSDiagrams() {
  document.querySelectorAll('.sds-diagram-container').forEach((container) => {
    if (!container.dataset.sdsInitialized) {
      container.dataset.sdsInitialized = 'true';
      new SDSDiagram(container);
    }
  });
}

// Run on DOM ready and on MkDocs instant navigation
if (document.readyState === 'loading') {
  document.addEventListener('DOMContentLoaded', initSDSDiagrams);
} else {
  initSDSDiagrams();
}

document.addEventListener('sds:diagram-init', initSDSDiagrams);

// Re-init when Material for MkDocs swaps content (navigation.instant)
if (typeof window !== 'undefined' && window.addEventListener) {
  window.addEventListener('nav:after-change', initSDSDiagrams);
}
