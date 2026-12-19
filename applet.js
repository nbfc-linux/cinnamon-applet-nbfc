// Cinnamon applet for NBFC-Linux (Notebook Fan Control): one menu row per fan
// with name, speed slider and auto toggle, driven by the nbfc client CLI.
// Modeled on the behavior of nbfc-xfce4-tray and its GNOME Shell sibling
// cinnamon-applet-nbfc.

const Lang = imports.lang;
const Clutter = imports.gi.Clutter;
const Gio = imports.gi.Gio;
const St = imports.gi.St;
const Applet = imports.ui.applet;
const PopupMenu = imports.ui.popupMenu;

const NBFC = 'nbfc';
const SUBPROCESS_FLAGS = Gio.SubprocessFlags.STDOUT_PIPE | Gio.SubprocessFlags.STDERR_PIPE;

// Run the nbfc client CLI and resolve with its stdout. The promise rejects with
// the client's stderr message when the command fails or the daemon is absent.
function run(args) {
    return new Promise((resolve, reject) => {
        let proc;
        try {
            proc = Gio.Subprocess.new([NBFC, ...args], SUBPROCESS_FLAGS);
        } catch (e) {
            reject(e);
            return;
        }
        proc.communicate_async(null, null, (proc, res) => {
            const [ok, stdout, stderr] = proc.communicate_finish(res);
            const status = proc.get_exit_status();
            if (!ok || status !== 0) {
                const msg = stderr ? new TextDecoder().decode(stderr.toArray()).trim() : '';
                reject(new Error(msg || `nbfc ${args.join(' ')} exited with status ${status}`));
                return;
            }
            resolve(stdout ? new TextDecoder().decode(stdout.toArray()) : '');
        });
    });
}

function getStatus() {
    return run(['status', '--json']);
}

function setFanSpeed(index, speed) {
    return run(['set', '--speed', String(speed), '--fan', String(index)]);
}

function setAuto(index) {
    return run(['set', '--auto', '--fan', String(index)]);
}

const FAN_BLADES = 3;

// Three-blade fan silhouette drawn in the theme foreground color, so it adapts
// to light/dark themes and hover like any other panel icon. CJS cannot ES6-
// extend GI classes, so this is a factory instead of a subclass.
function createFanIcon() {
    const area = new St.DrawingArea({ reactive: false });
    area.connect('repaint', () => paintFan(area));
    return area;
}

function paintFan(area) {
    const [w, h] = area.get_surface_size();
    if (w <= 0 || h <= 0)
        return;

    const cr = area.get_context();
    Clutter.cairo_set_source_color(cr, area.get_theme_node().get_foreground_color());

    const r = Math.min(w, h) / 2;
    const hub = r * 0.18;
    const root = hub * 0.8;
    const tip = r * 0.98;
    const wide = r * 0.38;

    for (let i = 0; i < FAN_BLADES; i++) {
        cr.save();
        cr.translate(w / 2, h / 2);
        cr.rotate(i * 2 * Math.PI / FAN_BLADES - Math.PI / 2);
        cr.moveTo(0, -root);
        cr.curveTo(wide, -root - tip * 0.12, wide * 0.85, -tip * 0.72, 0, -tip);
        cr.curveTo(-wide * 0.5, -tip * 0.72, -wide * 0.5, -root - tip * 0.12, 0, -root);
        cr.fill();
        cr.restore();
    }

    cr.arc(w / 2, h / 2, hub, 0, 2 * Math.PI);
    cr.fill();
    cr.$dispose();
}

// One menu row per fan: name, speed slider and auto toggle. Slider and toggle
// stay in sync locally; every user change issues exactly one nbfc command.
class FanRow extends PopupMenu.PopupSliderMenuItem {
    constructor(fan, index, hooks) {
        super(0);
        this._index = index;
        this._hooks = hooks;
        this._dragging = false;
        this._lastKey = null;
        this._suppress = false;
        this._saved = 0;

        this._label = new St.Label({ text: fan.Name != null ? fan.Name : `Fan ${index}` });
        this.addActor(this._label, { position: 0 });

        this._auto = Boolean(fan.AutoMode);
        // The item layout gives a span -1 child all remaining width, leaving
        // no room for later columns. Pin the slider to a fixed span-1 column
        // and give the toggle the column after it, so both get real space.
        const sliderParams = this._children.find(c => c.actor === this._slider);
        sliderParams.span = 1;
        sliderParams.expand = false;
        this._slider.natural_width = 120;
        this._toggle = new St.DrawingArea({ reactive: true });
        this._toggle.natural_width = 48;
        // Unstyled DrawingAreas have no natural height; match the theme slider.
        this._toggle.natural_height = 12;
        this._toggle.connect('repaint', Lang.bind(this, this._repaintToggle));
        this._toggle.connect('button-press-event', Lang.bind(this, this._onTogglePress));
        this.addActor(this._toggle);

        this.connect('drag-begin', () => { this._dragging = true; });
        this.connect('drag-end', Lang.bind(this, this._onDragEnd));
        this.connect('value-changed', Lang.bind(this, this._onValueChanged));
    }

    _fraction(fan) {
        const speed = fan.RequestedSpeed != null ? fan.RequestedSpeed : 100;
        return Math.min(1, Math.max(0, speed / 100));
    }

    // Refresh slider and toggle from a fresh daemon status. Programmatic
    // setValue/setToggleState emit nothing, so no echo gating is needed.
    setValues(fan) {
        this._setAuto(Boolean(fan.AutoMode));
        this.setValue(this._fraction(fan));
        this._saved = this._fraction(fan);
    }

    _setAuto(auto) {
        this._auto = auto;
        this._toggle.queue_repaint();
    }

    // Pill track plus knob painted in the theme foreground color, so the
    // toggle adapts to light/dark themes like the rest of the menu. The
    // column is ~12px tall, so the knob is sized to fill it.
    _repaintToggle(area) {
        const [w, h] = area.get_surface_size();
        if (w <= 0 || h <= 0)
            return;

        const pad = 1;
        const kr = (h - 2 * pad) / 2;
        const cy = h / 2;
        const off = pad + kr;
        const on = w - pad - kr;
        const cr = area.get_context();
        // The unstyled toggle has no usable theme node of its own; borrow the
        // styled slider's foreground so the colors match.
        const color = this._slider.get_theme_node().get_foreground_color();
        const fg = [color.red / 255, color.green / 255, color.blue / 255,
                    color.alpha / 255];

        // capsule track
        cr.newPath();
        cr.arc(off, cy, kr, Math.PI / 2, 3 * Math.PI / 2);
        cr.arc(on, cy, kr, -Math.PI / 2, Math.PI / 2);
        cr.closePath();
        if (this._auto) {
            cr.setSourceRGBA(fg[0], fg[1], fg[2], fg[3] * 0.3);
            cr.fill();
        }
        cr.setSourceRGBA(fg[0], fg[1], fg[2], fg[3]);
        cr.setLineWidth(1);
        cr.stroke();

        // knob
        cr.newPath();
        cr.arc(this._auto ? on : off, cy, Math.max(1, kr - 1.5), 0, 2 * Math.PI);
        cr.fill();
        cr.$dispose();
    }

    // Any press on the toggle column toggles auto. The flag absorbs the
    // phantom slider drag the item actor starts on the same press.
    _onTogglePress() {
        this._suppress = true;
        this._onSwitchClicked();
        return true;
    }

    _speed() {
        return Math.round(this._value * 100);
    }

    _onDragEnd() {
        this._dragging = false;
        if (this._suppress) {
            // The press landed on the toggle; the phantom drag it started must
            // not commit a speed command.
            this._suppress = false;
            this.setValue(this._saved);
            return;
        }
        this._saved = this._value;
        this._speedChanged();
    }

    _onValueChanged() {
        if (!this._dragging)
            this._speedChanged();
    }

    _speedChanged() {
        this._setAuto(false);
        this._send(`s:${this._speed()}`, () => this._hooks.onSpeed(this._index, this._speed()));
    }

    _onSwitchClicked() {
        this._setAuto(!this._auto);
        if (this._auto)
            this._send('auto', () => this._hooks.onAuto(this._index));
        else
            this._speedChanged();
    }

    // Issue a command at most once per distinct state; a failed command resets
    // the key so the user can retry.
    _send(key, makePromise) {
        if (key === this._lastKey)
            return;
        this._lastKey = key;
        makePromise().catch(e => {
            this._lastKey = null;
            this._applyError(e);
        });
    }
}

class NbfcApplet extends Applet.Applet {
    constructor(orientation, panel_height, instance_id) {
        super(orientation, panel_height, instance_id);

        this._gen = 0;
        this._rows = [];
        this._errorItem = null;

        this._icon = createFanIcon();
        this.actor.add(this._icon, { x_align: Clutter.ActorAlign.CENTER, y_align: Clutter.ActorAlign.CENTER });

        this.menuManager = new PopupMenu.PopupMenuManager(this);
        this.menu = new Applet.AppletPopupMenu(this, orientation);
        this.menuManager.addMenu(this.menu);
        this.menu.connect('open-state-changed', Lang.bind(this, this._onMenuOpenStateChanged));

        this.setAllowedLayout(Applet.AllowedLayout.BOTH);

        // PopupMenu.open() refuses to open an empty menu, so prime it once.
        this._refresh();
    }

    on_applet_clicked(event) {
        this.menu.toggle();
    }

    on_applet_added_to_panel(userEnabled) {
        this._updateIconSize();
    }

    on_panel_height_changed() {
        this._updateIconSize();
    }

    on_applet_removed_from_panel() {
        for (const row of this._rows)
            row.destroy();
        this._rows = [];
        if (this._errorItem) {
            this._errorItem.destroy();
            this._errorItem = null;
        }
    }

    _updateIconSize() {
        let size = 0;
        if (this.panel) {
            try {
                size = this.panel.getPanelZoneIconSize(this.locationLabel, St.IconType.FULLCOLOR);
            } catch (e) {
                size = 0;
            }
        }
        if (!size)
            size = 22;
        this._icon.natural_width = size;
        this._icon.natural_height = size;
        this._icon.queue_repaint();
    }

    _onMenuOpenStateChanged(menu, open) {
        if (open)
            this._refresh();
    }

    _refresh() {
        const gen = ++this._gen;
        getStatus().then(text => {
            if (gen !== this._gen)
                return;
            this._applyStatus(text);
        }, e => {
            if (gen !== this._gen)
                return;
            this._applyError(e);
        });
    }

    _applyStatus(text) {
        let fans;
        try {
            fans = JSON.parse(text).Fans;
        } catch (e) {
            this._applyError(e);
            return;
        }
        if (!Array.isArray(fans) || !fans.length) {
            this._applyError(new Error('daemon reported no fans'));
            return;
        }

        if (this._errorItem) {
            this._errorItem.destroy();
            this._errorItem = null;
        }

        if (fans.length !== this._rows.length) {
            for (const row of this._rows)
                row.destroy();
            this._rows = [];
            for (const [i, fan] of fans.entries()) {
                const row = new FanRow(fan, i, {
                    onSpeed: (index, speed) => setFanSpeed(index, speed),
                    onAuto: index => setAuto(index),
                });
                this._rows.push(row);
                this.menu.addMenuItem(row);
            }
            return;
        }

        for (const [i, fan] of fans.entries())
            this._rows[i].setValues(fan);
    }

    _applyError(e) {
        global.logWarning(`nbfc: ${e.message}`);
        if (this._errorItem)
            return;
        this._errorItem = new PopupMenu.PopupMenuItem(e.message);
        this.menu.addMenuItem(this._errorItem);
    }
}

function main(metadata, orientation, panel_height, instance_id) {
    return new NbfcApplet(orientation, panel_height, instance_id);
}