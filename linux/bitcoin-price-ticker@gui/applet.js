const Applet = imports.ui.applet;
const Lang = imports.lang;
const Mainloop = imports.mainloop;
const St = imports.gi.St;
const GLib = imports.gi.GLib;
const Soup = imports.gi.Soup;
const Settings = imports.ui.settings;
const Gio = imports.gi.Gio;

const _httpSession = new Soup.Session();

const UUID = "bitcoin-price-ticker@gui";

function MyApplet(path, orientation, panel_height, instance_id) {
    this._init(path, orientation, panel_height, instance_id);
}

MyApplet.prototype = {
    __proto__: Applet.Applet.prototype,

    _init: function (path, orientation, panel_height, instance_id) {
        Applet.Applet.prototype._init.call(this, orientation, panel_height, instance_id);

        this.actor.destroy_all_children();

        // --- Data Storage ---
        this.price_data_usd = null;
        this.price_data_brl = null;

        // --- UI Elements ---
        let bipa_icon_size = panel_height * 0.35; // Decreased Bipa icon size
        let status_icon_size = panel_height * 0.25;

        try {
            let file = Gio.File.new_for_path(path + "/icon.png");
            let gicon = new Gio.FileIcon({ file: file });
            this.bipa_icon = new St.Icon({ gicon: gicon, icon_size: bipa_icon_size });
        } catch (e) {
            this.bipa_icon = new St.Icon({ icon_name: "dialog-error-symbolic", icon_size: bipa_icon_size });
        }
        let bipa_bin = new St.Bin({ child: this.bipa_icon, y_align: St.Align.MIDDLE });

        this.status_icon = new St.Icon({ icon_name: "pan-down-symbolic", icon_size: status_icon_size });
        let status_bin = new St.Bin({ child: this.status_icon, y_align: St.Align.MIDDLE });

        this.price_label = new St.Label({ text: "Loading..." }); // Reverted height
        let label_bin = new St.Bin({ child: this.price_label, y_align: St.Align.MIDDLE });

        // --- Layout ---
        let layout = new St.Table({ homogeneous: false });
        layout.add(bipa_bin, { row: 0, col: 0, y_align: St.Align.MIDDLE });
        layout.add(status_bin, { row: 0, col: 1, y_align: St.Align.MIDDLE });
        layout.add(label_bin, { row: 0, col: 2, y_align: St.Align.MIDDLE });
        this.actor.add_child(layout);

        // --- Settings & Mainloop ---
        this.set_applet_tooltip(_("Left-click to switch currency, Right-click for settings"));
        this.settings = new Settings.AppletSettings(this, UUID, instance_id);
        this.settings.bind("currency", "currency", this._on_settings_changed);

        this.update_interval = 60;
        this.mainloop = null; // Initialize mainloop
        this._fetchData(); // Start the fetch loop
    },

    on_applet_removed_from_panel: function () {
        if (this.mainloop) Mainloop.source_remove(this.mainloop);
    },

    on_applet_clicked: function (event) {
        // Toggle currency
        this.currency = this.currency === "usd" ? "brl" : "usd";
        // Set the value in settings so it's saved for the next session
        this.settings.setValue("currency", this.currency);
        // Update the display immediately with the new currency
        this._updateDisplay();
    },

    _on_settings_changed: function () {
        // Update display when currency setting changes
        this._updateDisplay();
    },

    _fetchData: function () {
        // Ensure previous timeout is removed before starting a new one
        if (this.mainloop) {
            Mainloop.source_remove(this.mainloop);
            this.mainloop = null;
        }

        // Fetch data for both currencies
        this._fetchSingleCurrency("usd");
        // Add a delay to avoid rate-limiting
        Mainloop.timeout_add_seconds(5, () => this._fetchSingleCurrency("brl"));

        // Reschedule the next fetch
        this.mainloop = Mainloop.timeout_add_seconds(this.update_interval, Lang.bind(this, this._fetchData));
    },

    _fetchSingleCurrency: function (currency) {
        let url = `https://api.coingecko.com/api/v3/coins/bitcoin/market_chart?vs_currency=${currency}&days=1`;
        let request = Soup.Message.new('GET', url);
        request.request_headers.append('User-Agent', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36');
        request.request_headers.append('Accept', 'application/json');

        _httpSession.send_and_read_async(request, GLib.PRIORITY_DEFAULT, null, (session, result) => {
            try {
                const bytes = session.send_and_read_finish(result);
                if (request.status_code !== 200) {
                    throw new Error("API Error: " + request.status_code);
                }
                const response = new TextDecoder('utf-8').decode(bytes.get_data());
                const json = JSON.parse(response);

                if (currency === "usd") {
                    this.price_data_usd = json.prices;
                } else {
                    this.price_data_brl = json.prices;
                }

                // Log and potential update
                this._logPriceAndUpdate(currency, json.prices);

            } catch (e) {
                global.logError(`Failed to fetch ${currency} data: ${e}`);
                this.price_label.set_text("Error");
            }
        });
    },

    _logPriceAndUpdate: function (fetchedCurrency, data) {
        if (!data || data.length < 2) return;

        try {
            const currentPrice = data[data.length - 1][1];
            const currencySymbol = fetchedCurrency === "usd" ? "$" : "R$";

            // Log the price for the specific currency fetched
            global.log("Bitcoin Price Ticker: Update received for " + fetchedCurrency + " with price " + currencySymbol + currentPrice.toLocaleString(undefined, { minimumFractionDigits: 2, maximumFractionDigits: 2 }));

            // Only update display if the fetched currency matches the currently selected currency
            if (fetchedCurrency === this.currency) {
                this._updateDisplay();
            }

        } catch (e) {
            global.logError(`Failed to log/update for ${fetchedCurrency}: ${e}`);
        }
    },

    _updateDisplay: function () {
        let data = this.currency === "usd" ? this.price_data_usd : this.price_data_brl;

        if (!data || data.length < 2) {
            this.price_label.set_text("Loading...");
            return;
        }

        try {
            const currentPrice = data[data.length - 1][1];
            const previousPrice = data[0][1];

            const change = ((currentPrice - previousPrice) / previousPrice) * 100;
            let changeString = change.toFixed(2) + "%";
            let iconName = change >= 0 ? "pan-up-symbolic" : "pan-down-symbolic";
            let style_class = change >= 0 ? "positive" : "negative";
            let currencySymbol = this.currency === "usd" ? "$" : "R$";

            this.price_label.set_text(`${currencySymbol}${currentPrice.toLocaleString(undefined, { minimumFractionDigits: 2, maximumFractionDigits: 2 })} (${changeString})`);
            this.status_icon.set_icon_name(iconName);
            this.status_icon.set_style_class_name(style_class);
            // global.log call removed from here to prevent duplicate logging
        } catch (e) {
            this.price_label.set_text("Display Error");
            global.logError(`Failed to update display: ${e}`);
        }
    }
};

function main(metadata, orientation, panel_height, instance_id) {
    let myApplet = new MyApplet(metadata.path, orientation, panel_height, instance_id);
    return myApplet;
}