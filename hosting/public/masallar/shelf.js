"use strict";

const status = document.querySelector("#status");
const retry = document.querySelector("#retry");
const books = document.querySelector("#books");
const feedURL = new URL("../content/feed.json", location.href);
const dayFormat = new Intl.DateTimeFormat("en-CA", { timeZone: "Europe/Istanbul" });
const displayDate = new Intl.DateTimeFormat("tr-TR", { dateStyle: "long", timeZone: "UTC" });

function element(tag, value, className) {
  const node = document.createElement(tag);
  if (value) node.textContent = value;
  if (className) node.className = className;
  return node;
}

function bookCard(book) {
  const item = element("li");
  const cover = element("div", "", "cover");
  const placeholder = element("span", "Kapak yüklenemedi");
  if (/^originals\/[a-z0-9]+(?:-[a-z0-9]+)*\.jpg$/.test(book.cover?.path)) {
    const image = element("img");
    image.alt = "";
    image.loading = "lazy";
    image.addEventListener("error", () => image.replaceWith(placeholder), { once: true });
    image.src = new URL(book.cover.path, feedURL);
    cover.append(image);
  } else {
    cover.append(placeholder);
  }

  const details = element("div", "", "details");
  const ages = book.ageMin === book.ageMax ? book.ageMin : `${book.ageMin}–${book.ageMax}`;
  const date = element("time", displayDate.format(new Date(book.publishDate)));
  date.dateTime = book.publishDate;
  details.append(
    element("h2", book.title),
    element("p", `${ages} yaş · ${book.minutes} dk`, "meta"),
    element("p", book.summary),
    date,
  );
  item.append(cover, details);
  return item;
}

async function loadBooks() {
  status.hidden = false;
  status.textContent = "Masallar yükleniyor…";
  retry.hidden = true;
  try {
    const response = await fetch(feedURL, { signal: AbortSignal.timeout(10000) });
    if (!response.ok) throw new Error("Akış alınamadı");
    const feed = await response.json();
    if (feed.schemaVersion !== 1 || (feed.originals != null && !Array.isArray(feed.originals))) {
      throw new Error("Akış biçimi geçersiz");
    }

    const today = Object.fromEntries(dayFormat.formatToParts(new Date()).map(({ type, value }) => [type, value]));
    const published = (feed.originals ?? []).filter(book =>
      typeof book?.title === "string" &&
      /^\d{4}-\d{2}-\d{2}$/.test(book.publishDate) &&
      Number.isFinite(Date.parse(book.publishDate)) &&
      book.publishDate <= `${today.year}-${today.month}-${today.day}`
    );
    published.sort((a, b) => b.publishDate.localeCompare(a.publishDate) || a.title.localeCompare(b.title, "tr"));
    books.replaceChildren(...published.map(bookCard));
    status.textContent = published.length ? `${published.length} kitap` : "Henüz yayımlanmış kitap yok.";
  } catch {
    status.textContent = "Masallar şu anda yüklenemedi.";
    retry.hidden = false;
  }
}

retry.addEventListener("click", loadBooks);
loadBooks();
