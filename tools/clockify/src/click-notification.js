// Sends a desktop notification and runs a command when it is clicked.
//
// Usage: gjs -m click-notification.js <summary> <body> <command> [args...]
//
// notify-send cannot do this on Ubuntu: its AppArmor profile blocks the
// capability query and the click signals. GNOME Shell also sends the click
// only to the D-Bus connection that created the notification, so this script
// keeps that connection open until the click, a close, or one hour.
import Gio from "gi://Gio";
import GLib from "gi://GLib";
import System from "system";

const busName = "org.freedesktop.Notifications";
const objectPath = "/org/freedesktop/Notifications";
const waitSeconds = 3600;

const [summary, body, ...command] = System.programArgs;
if (summary === undefined || body === undefined || command.length === 0) {
  console.error(
    "Usage: click-notification.js <summary> <body> <command> [args...]",
  );
  System.exit(2);
}

const connection = Gio.bus_get_sync(Gio.BusType.SESSION, null);
const loop = new GLib.MainLoop(null, false);
let notificationId = 0;
let activationToken = "";

function subscribe(member, handler) {
  connection.signal_subscribe(
    busName,
    busName,
    member,
    objectPath,
    null,
    Gio.DBusSignalFlags.NONE,
    (_connection, _sender, _path, _interface, _member, parameters) => {
      const [id, value] = parameters.deepUnpack();
      if (id === notificationId) handler(value);
    },
  );
}

// GNOME sends the token before the click; it lets the opened window take focus.
subscribe("ActivationToken", (token) => {
  activationToken = token;
});
subscribe("ActionInvoked", (action) => {
  if (action !== "default") return;
  try {
    const launcher = new Gio.SubprocessLauncher({
      flags: Gio.SubprocessFlags.NONE,
    });
    if (activationToken !== "") {
      launcher.setenv("XDG_ACTIVATION_TOKEN", activationToken, true);
    }
    launcher.spawnv(command);
  } catch (error) {
    console.error(`Clockify: the click command failed: ${error.message}`);
  }
  loop.quit();
});
subscribe("NotificationClosed", () => {
  loop.quit();
});

try {
  const reply = connection.call_sync(
    busName,
    objectPath,
    busName,
    "Notify",
    new GLib.Variant("(susssasa{sv}i)", [
      "Clockify",
      0,
      "",
      summary,
      body,
      // The "default" action is the click on the notification body.
      ["default", "Open"],
      { urgency: new GLib.Variant("y", 1) },
      -1,
    ]),
    new GLib.VariantType("(u)"),
    Gio.DBusCallFlags.NONE,
    10_000,
    null,
  );
  [notificationId] = reply.deepUnpack();
} catch (error) {
  console.error(
    `Clockify: the notification could not be sent: ${error.message}`,
  );
  System.exit(1);
}

GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, waitSeconds, () => {
  loop.quit();
  return GLib.SOURCE_REMOVE;
});
loop.run();
