// Turns REV's sample business data into a JSON file for the R forecast..
// The numbers come from rev-ruby-enigma-vault/client/src/data/sampleBusiness.js,
// so this dashboard uses exact 60 days as the React dashboard.
// Run it from anywhere: node scripts /export-sample-data.mjs
import { mkdir, writeFile } from "node:fs/promises";
import { join } from "node:path";
import { BUSINESSES, HISTORIES } from "../../rev-ruby-enigma-vault/client/src/data/sampleBusiness.js";

// sampleBusiness.js Mark one-off events by day number only, so name them here.
const EVENT_NAMES = {
games: "Fall sale",
bakery: "Catering order",
}

// Format a date as "2026-10-25" using local time (toISOString() uses UTC
// and could shift a date by one day).

function dayText(date) {
const month = String(date.getMonth() + 1).padStart(2, "0");
const day = String(date.getDate()).padStart(2,"0");
return `${date.getFullYear()}-${month}-${day}`;
}

const rows = [];

for (const [key, business] of Object.entries(BUSINESSES)) {
HISTORIES[key].forEach((day, index) => {
const isEvent = business.events.some((event) => index >= event.from && index <= event.to);
  rows.push({
  business: key,
  name: business.name,
  date: dayText(day.date),
  revenue: day.revenue,
  orders: day.orders,
  event: isEvent ? EVENT_NAMES[key] : null,
  });
});
}

const folder = join(import.meta.dirname, "..", "data");
await mkdir(folder, { recursive: true});
await writeFile(join(folder, "rev-sample-business.json"), JSON.stringify(rows, null, 2) + "\n");

const events = rows.filter((row) =>  row.event).length;
console.log(`Wrote ${rows.length} rows (${events} event days) to data/rev-sample-business.json`);

