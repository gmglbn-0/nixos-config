import GObject from 'gi://GObject';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import St from 'gi://St';
import Clutter from 'gi://Clutter';

import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import { QuickSlider, QuickToggle } from 'resource:///org/gnome/shell/ui/quickSettings.js';
import { Extension } from 'resource:///org/gnome/shell/extensions/extension.js';

const PL1_PATH = '/sys/class/powercap/intel-rapl:0/constraint_0_power_limit_uw';
const NO_TURBO_PATH = '/sys/devices/system/cpu/intel_pstate/no_turbo';
const CTL_BIN = '/run/current-system/sw/bin/furrnace-power-ctl';

const MIN_WATTS = 8;
const MAX_WATTS = 65;

function readSysfsInt(path) {
    try {
        const [ok, bytes] = GLib.file_get_contents(path);
        if (!ok)
            return null;
        const text = new TextDecoder().decode(bytes).trim();
        const val = parseInt(text, 10);
        return Number.isNaN(val) ? null : val;
    } catch (_e) {
        return null;
    }
}

function runCtlAsync(args) {
    try {
        const proc = Gio.Subprocess.new(
            ['sudo', '-n', CTL_BIN, ...args],
            Gio.SubprocessFlags.NONE
        );
        proc.wait_async(null, null);
    } catch (e) {
        logError(e, 'furrnace-power-ctl failed');
    }
}

const PowerLimitSlider = GObject.registerClass(
class PowerLimitSlider extends QuickSlider {
    _init() {
        super._init({
            iconName: 'power-profile-power-saver-symbolic',
        });

        this._syncing = false;
        this._debounceId = 0;

        this.slider.accessible_name = 'CPU Power Limit';
        this._wattLabel = new St.Label({
            text: '--W',
            y_align: Clutter.ActorAlign.CENTER,
            style: 'min-width: 3.4em; text-align: right; font-weight: bold;',
        });
        this.child.add_child(this._wattLabel);

        this._sliderChangedId = this.slider.connect('notify::value', () => {
            if (this._syncing)
                return;

            const watts = this._valueToWatts(this.slider.value);
            this._wattLabel.text = `${watts}W`;
            this._scheduleApply(watts);
        });

        this.syncFromSysfs();
    }

    _valueToWatts(value) {
        return Math.round(MIN_WATTS + value * (MAX_WATTS - MIN_WATTS));
    }

    _wattsToValue(watts) {
        const clamped = Math.max(MIN_WATTS, Math.min(MAX_WATTS, watts));
        return (clamped - MIN_WATTS) / (MAX_WATTS - MIN_WATTS);
    }

    _scheduleApply(watts) {
        if (this._debounceId) {
            GLib.Source.remove(this._debounceId);
            this._debounceId = 0;
        }
        this._debounceId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 120, () => {
            this._debounceId = 0;
            runCtlAsync(['set-pl', String(watts)]);
            return GLib.SOURCE_REMOVE;
        });
    }

    syncFromSysfs() {
        const uw = readSysfsInt(PL1_PATH);
        if (uw === null)
            return;

        const watts = Math.round(uw / 1_000_000);
        this._syncing = true;
        this.slider.value = this._wattsToValue(watts);
        this._wattLabel.text = `${watts}W`;
        this._syncing = false;
    }

    destroy() {
        if (this._debounceId) {
            GLib.Source.remove(this._debounceId);
            this._debounceId = 0;
        }
        if (this._sliderChangedId) {
            this.slider.disconnect(this._sliderChangedId);
            this._sliderChangedId = 0;
        }
        super.destroy();
    }
});

const TurboBoostToggle = GObject.registerClass(
class TurboBoostToggle extends QuickToggle {
    _init() {
        super._init({
            title: 'Turbo Boost',
            iconName: 'speedometer-symbolic',
            toggleMode: true,
        });

        this._clickedId = this.connect('clicked', () => {
            const enabled = this.checked;
            this.subtitle = enabled ? 'On' : 'Off';
            runCtlAsync(['set-boost', enabled ? '1' : '0']);
        });

        this.syncFromSysfs();
    }

    syncFromSysfs() {
        const noTurbo = readSysfsInt(NO_TURBO_PATH);
        if (noTurbo === null)
            return;

        const enabled = noTurbo === 0;
        this.checked = enabled;
        this.subtitle = enabled ? 'On' : 'Off';
    }

    destroy() {
        if (this._clickedId) {
            this.disconnect(this._clickedId);
            this._clickedId = 0;
        }
        super.destroy();
    }
});

export default class FurrnacePowerLimitExtension extends Extension {
    enable() {
        this._slider = new PowerLimitSlider();
        this._toggle = new TurboBoostToggle();

        const quickSettings = Main.panel.statusArea.quickSettings;
        quickSettings.menu.addItem(this._slider, 2);
        quickSettings.menu.addItem(this._toggle, 1);

        this._menuOpenId = quickSettings.menu.connect('open-state-changed', (_menu, isOpen) => {
            if (isOpen) {
                this._slider?.syncFromSysfs();
                this._toggle?.syncFromSysfs();
            }
        });
    }

    disable() {
        if (this._menuOpenId) {
            Main.panel.statusArea.quickSettings.menu.disconnect(this._menuOpenId);
            this._menuOpenId = 0;
        }

        this._slider?.destroy();
        this._toggle?.destroy();
        this._slider = null;
        this._toggle = null;
    }
}
