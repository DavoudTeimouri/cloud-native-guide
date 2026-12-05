/**
 * SDS ArchitectureViewer - Reusable interactive topology explorer for SVG architecture diagrams.
 * Features: zoom/pan, component selection with connection highlighting, layer visibility,
 * connection-type toggling, modern toolbar, info panel.
 * No heavyweight dependencies.
 */
class ArchitectureViewer {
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
    this.pointerId = null;

    this.toolbar = null;
    this.zoomLabel = null;
    this.infoPanel = null;
    this.layerPanel = null;
    this.selectedEl = null;

    this.connectionTypes = {
      'control-plane': { label: 'Control Plane', color: '#6b46c1', dash: '6 3', active: true },
      'data-access':   { label: 'Data Access',   color: '#059669', dash: null,   active: true },
      'replication':   { label: 'Replication',   color: '#10b981', dash: null,   active: true },
      'monitoring':    { label: 'Monitoring',    color: '#a855f7', dash: '3 3',  active: true },
      'network-path':  { label: 'Network Path',  color: '#9ca3af', dash: null,   active: true },
      'csi-path':      { label: 'CSI Path',      color: '#5b21b6', dash: null,   active: true },
      'san-path':      { label: 'SAN Path',      color: '#64748b', dash: null,   active: true },
    };

    this.init();
  }

  init() {
    this.createToolbar();
    this.createLayerPanel();
    this.createInfoPanel();
    this.bindEvents();
    this.fit();
    this.renderTransform();
  }

  /* ── Toolbar ── */
  createToolbar() {
    this.toolbar = document.createElement('div');
    this.toolbar.className = 'sds-toolbar';

    const btns = [
      { label: '−', action: () => this.zoomBy(-0.2), title: 'Zoom out' },
      { label: 'Fit', action: () => this.fit(), title: 'Fit to screen' },
      { label: '100%', action: () => this.reset(), title: 'Reset zoom (100%)' },
      { label: '+', action: () => this.zoomBy(0.2), title: 'Zoom in' },
      { label: '⤢', action: () => this.toggleFullscreen(), title: 'Fullscreen' },
    ];

    btns.forEach(({ label, action, title }) => {
      const b = document.createElement('button');
      b.type = 'button';
      b.className = 'sds-btn';
      b.textContent = label;
      b.title = title;
      b.addEventListener('click', (e) => { e.stopPropagation(); action(); });
      this.toolbar.appendChild(b);
    });

    this.zoomLabel = document.createElement('div');
    this.zoomLabel.className = 'sds-zoom-label';
    this.zoomLabel.textContent = '100%';
    this.toolbar.appendChild(this.zoomLabel);

    const sep = document.createElement('span');
    sep.className = 'sds-toolbar-sep';
    this.toolbar.appendChild(sep);

    const download = document.createElement('button');
    download.type = 'button';
    download.className = 'sds-btn';
    download.textContent = '↓ SVG';
    download.title = 'Download SVG';
    download.addEventListener('click', (e) => { e.stopPropagation(); this.downloadSVG(); });
    this.toolbar.appendChild(download);

    this.container.appendChild(this.toolbar);
  }

  downloadSVG() {
    const svgData = this.svg.outerHTML;
    const blob = new Blob([svgData], { type: 'image/svg+xml;charset=utf-8' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `${this.svg.id || 'sds-diagram'}.svg`;
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
    URL.revokeObjectURL(url);
  }

  /* ── Layer panel ── */
  createLayerPanel() {
    this.layerPanel = document.createElement('div');
    this.layerPanel.className = 'sds-layer-panel';

    const title = document.createElement('div');
    title.className = 'sds-layer-panel-title';
    title.textContent = 'Layers';
    this.layerPanel.appendChild(title);

    const layers = this.svg.querySelectorAll('.sds-layer');
    const layerNames = [...new Set(Array.from(layers).map(l => l.getAttribute('data-layer')))];
    layerNames.forEach((name) => {
      const wrap = document.createElement('label');
      wrap.className = 'sds-layer-control';
      const cb = document.createElement('input');
      cb.type = 'checkbox';
      cb.checked = true;
      cb.className = 'sds-layer-toggle';
      cb.id = `layer-${name}-${this.svg.id || 'diagram'}`;
      cb.addEventListener('change', (e) => this.toggleLayer(name, e.target.checked));
      const lbl = document.createElement('span');
      lbl.className = 'sds-layer-label';
      lbl.textContent = name;
      wrap.appendChild(cb);
      wrap.appendChild(lbl);
      this.layerPanel.appendChild(wrap);
    });

    const sep2 = document.createElement('div');
    sep2.className = 'sds-layer-panel-sep';
    this.layerPanel.appendChild(sep2);

    const connTitle = document.createElement('div');
    connTitle.className = 'sds-layer-panel-title';
    connTitle.textContent = 'Connection Types';
    this.layerPanel.appendChild(connTitle);

    Object.entries(this.connectionTypes).forEach(([key, info]) => {
      const wrap = document.createElement('label');
      wrap.className = 'sds-layer-control';
      const cb = document.createElement('input');
      cb.type = 'checkbox';
      cb.checked = true;
      cb.className = 'sds-conn-toggle';
      cb.dataset.connType = key;
      cb.addEventListener('change', (e) => this.toggleConnectionType(key, e.target.checked));
      const colorDot = document.createElement('span');
      colorDot.className = 'sds-conn-dot';
      colorDot.style.background = info.color;
      const lbl = document.createElement('span');
      lbl.className = 'sds-layer-label';
      lbl.textContent = info.label;
      wrap.appendChild(cb);
      wrap.appendChild(colorDot);
      wrap.appendChild(lbl);
      this.layerPanel.appendChild(wrap);
    });

    const resetBtn = document.createElement('button');
    resetBtn.type = 'button';
    resetBtn.className = 'sds-btn sds-btn-reset';
    resetBtn.textContent = 'Reset';
    resetBtn.title = 'Reset selection';
    resetBtn.addEventListener('click', (e) => { e.stopPropagation(); this.clearSelection(); });
    this.layerPanel.appendChild(resetBtn);

    this.container.appendChild(this.layerPanel);
  }

  /* ── Info panel ── */
  createInfoPanel() {
    this.infoPanel = document.createElement('div');
    this.infoPanel.className = 'sds-info-panel';
    this.infoPanel.setAttribute('aria-live', 'polite');
    this.infoPanel.innerHTML = '<div class="sds-info-header">Select a component</div><div class="sds-info-content"></div>';
    this.container.appendChild(this.infoPanel);
  }

  /* ── Events ── */
  bindEvents() {
    this.container.addEventListener('wheel', (e) => {
      if (e.ctrlKey) {
        e.preventDefault();
        const delta = -Math.sign(e.deltaY) * 0.15;
        this.zoomBy(delta, { x: e.clientX, y: e.clientY });
      } else if (this.scale !== 1) {
        e.preventDefault();
        this.panBy(0, e.deltaY);
      }
    }, { passive: false });

    this.container.addEventListener('pointerdown', (e) => this.onPointerDown(e));
    this.container.addEventListener('pointermove', (e) => this.onPointerMove(e));
    this.container.addEventListener('pointerup', (e) => this.onPointerUp(e));
    this.container.addEventListener('pointerleave', (e) => this.onPointerUp(e));
    this.container.addEventListener('pointercancel', (e) => this.onPointerUp(e));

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
    this.container.addEventListener('touchend', () => { this.isPanning = false; this.container.style.touchAction = ''; }, { passive: false });

    this.svg.addEventListener('click', (e) => {
      const target = e.target.closest('[data-component]');
      if (target) { e.preventDefault(); this.selectComponent(target); }
    });

    document.addEventListener('keydown', (e) => {
      if (e.key === 'Escape') { this.exitFullscreen(); this.clearSelection(); }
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

  panBy(dx, dy) { this.tx += dx; this.ty += dy; this.renderTransform(); }

  /* ── Zoom ── */
  zoomBy(delta, center) {
    const newScale = Math.min(Math.max(this.scale + delta, this.minScale), this.maxScale);
    if (newScale === this.scale) return;
    if (center) {
      const svgRect = this.svg.getBoundingClientRect();
      const cx = center.x - svgRect.left;
      const cy = center.y - svgRect.top;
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

  fit() {
    const rect = this.container.getBoundingClientRect();
    const svgRect = this.svg.getBoundingClientRect();
    if (!svgRect.width || !svgRect.height) return;
    const scaleX = (rect.width - 40) / svgRect.width;
    const scaleY = (rect.height - 140) / svgRect.height;
    const scale = Math.min(Math.max(Math.min(scaleX, scaleY), this.minScale), this.maxScale);
    this.scale = scale;
    this.tx = (rect.width - svgRect.width * scale) / 2;
    this.ty = (rect.height - svgRect.height * scale - 40) / 2;
    this.renderTransform();
    this.updateZoomLabel();
  }

  reset() { this.scale = 1; this.tx = 0; this.ty = 0; this.renderTransform(); this.updateZoomLabel(); }

  toggleFullscreen() {
    if (this.isFullscreen) this.exitFullscreen(); else this.enterFullscreen();
  }
  enterFullscreen() {
    if (this.container.requestFullscreen) this.container.requestFullscreen();
    this.isFullscreen = true;
  }
  exitFullscreen() {
    if (document.exitFullscreen) document.exitFullscreen();
    this.isFullscreen = false;
  }

  updateZoomLabel() { if (this.zoomLabel) this.zoomLabel.textContent = Math.round(this.scale * 100) + '%'; }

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

  /* ── Selection & connection highlighting ── */
  selectComponent(el) {
    if (this.selectedEl) this.selectedEl.classList.remove('sds-selected');
    this.selectedEl = el;
    el.classList.add('sds-selected');

    this.svg.querySelectorAll('.sds-conn').forEach(c => c.classList.remove('sds-conn-highlight'));
    this.svg.querySelectorAll('[data-component]').forEach(n => n.classList.remove('sds-dim'));

    const compName = el.getAttribute('data-component');
    const compLayer = el.getAttribute('data-layer');

    // Highlight connected connections and connected components
    this.svg.querySelectorAll('.sds-conn').forEach(conn => {
      const x1 = parseFloat(conn.getAttribute('x1') || 0);
      const y1 = parseFloat(conn.getAttribute('y1') || 0);
      const x2 = parseFloat(conn.getAttribute('x2') || 0);
      const y2 = parseFloat(conn.getAttribute('y2') || 0);

      // Get component bounding boxes
      const comps = this.svg.querySelectorAll('[data-component]');
      let touchesComp = false;
      comps.forEach(c => {
        const bb = c.getBBox();
        const pt1 = this.pointInBB(x1, y1, bb);
        const pt2 = this.pointInBB(x2, y2, bb);
        if (pt1 || pt2) touchesComp = true;
      });

      // Simpler: highlight connections whose x-range overlaps the component's x-center and y is near
      // We'll highlight all connections for now via a data attribute approach is complex;
      // instead highlight connections that share the same layer as selected
      if (conn.getAttribute('data-layer') === compLayer || compLayer === 'legend') {
        conn.classList.add('sds-conn-highlight');
      }
    });

    // Dim unrelated components
    this.svg.querySelectorAll('[data-component]').forEach(n => {
      if (n !== el && n.getAttribute('data-layer') !== compLayer) {
        n.classList.add('sds-dim');
      }
    });

    this.showInfo(el);
  }

  pointInBB(x, y, bb) {
    return x >= bb.x && x <= bb.x + bb.width && y >= bb.y && y <= bb.y + bb.height ? true : false;
  }

  showInfo(el) {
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
    clearTimeout(this.infoHideTimer);
    this.infoHideTimer = setTimeout(() => {
      this.infoPanel.classList.remove('sds-info-visible');
    }, 10000);
  }

  clearSelection() {
    if (this.selectedEl) this.selectedEl.classList.remove('sds-selected');
    this.selectedEl = null;
    this.svg.querySelectorAll('.sds-conn').forEach(c => c.classList.remove('sds-conn-highlight'));
    this.svg.querySelectorAll('[data-component]').forEach(n => n.classList.remove('sds-dim'));
    this.infoPanel.classList.remove('sds-info-visible');
  }

  toggleLayer(layerName, visible) {
    this.svg.querySelectorAll(`.sds-layer[data-layer="${layerName}"]`).forEach(g => {
      g.style.display = visible ? '' : 'none';
    });
  }

  toggleConnectionType(type, active) {
    this.connectionTypes[type].active = active;
    this.svg.querySelectorAll(`.sds-conn`).forEach(conn => {
      const cls = Array.from(conn.classList).find(c => c.startsWith('sds-conn-'));
      if (cls && cls.replace('sds-conn-', '') === type) {
        conn.style.display = active ? '' : 'none';
      }
    });
  }

  escapeHtml(text) {
    const div = document.createElement('div');
    div.textContent = text;
    return div.innerHTML;
  }

  destroy() {}
}

function initSDSDiagrams() {
  document.querySelectorAll('.sds-diagram-container').forEach((container) => {
    if (!container.dataset.sdsInitialized) {
      container.dataset.sdsInitialized = 'true';
      new ArchitectureViewer(container);
    }
  });
}

if (document.readyState === 'loading') {
  document.addEventListener('DOMContentLoaded', initSDSDiagrams);
} else {
  initSDSDiagrams();
}
document.addEventListener('sds:diagram-init', initSDSDiagrams);
if (typeof window !== 'undefined' && window.addEventListener) {
  window.addEventListener('nav:after-change', initSDSDiagrams);
}
