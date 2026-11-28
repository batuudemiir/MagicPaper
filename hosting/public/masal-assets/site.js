"use strict";
const select = (query, scope = document) => scope.querySelector(query);
const dialog = select("#reader");
const panel = select("#panel");
const menu = select(".menu");
const navigation = select("#nav");
const sceneButton = select("#scene");
const motionButton = select("#motion");
const motionPreference = matchMedia("(prefers-reduced-motion: reduce)");
let pausedByVisitor = false;
let book;
let pageNumber = 0;

function icon(name) {
  return '<svg aria-hidden="true"><use href="#' + name + '"/></svg>';
}
function make(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text !== undefined) node.textContent = text;
  return node;
}
function action(text, className, callback) {
  const button = make("button", className, text);
  button.addEventListener("click", callback);
  return button;
}
function art(file, alt = "") {
  const img = new Image();
  img.src = "masal-assets/" + file + ".webp";
  img.alt = alt;
  return img;
}
function setMenu(open) {
  navigation.classList.toggle("open", open);
  menu.setAttribute("aria-expanded", String(open));
  menu.setAttribute("aria-label", open ? "Menüyü kapat" : "Menüyü aç");
  menu.innerHTML = icon(open ? "close" : "menu");
}
menu.addEventListener("click", () =>
  setMenu(!navigation.classList.contains("open")),
);
navigation.addEventListener("click", () => setMenu(false));
document.addEventListener("keydown", (event) => {
  if (event.key === "Escape" && navigation.classList.contains("open")) {
    setMenu(false);
    menu.focus();
  }
});
sceneButton.addEventListener("click", () => {
  const day = select(".hero").classList.toggle("is-day");
  sceneButton.setAttribute("aria-pressed", String(day));
  sceneButton.innerHTML =
    icon(day ? "moon" : "sun") +
    "<span>" +
    (day ? "Geceyi gör" : "Gündüzü gör") +
    "</span>";
});
function applyMotion() {
  const reduced = motionPreference.matches;
  const paused = reduced || pausedByVisitor;
  document.documentElement.classList.toggle("paused", paused);
  motionButton.disabled = reduced;
  motionButton.setAttribute("aria-pressed", String(paused));
  const label = reduced
    ? "Sistem ayarınıza göre hareket azaltıldı"
    : paused
      ? "Animasyonları oynat"
      : "Animasyonları duraklat";
  motionButton.setAttribute("aria-label", label);
  motionButton.title = label;
  motionButton.innerHTML = icon(paused ? "play" : "soundoff");
}
motionButton.addEventListener("click", () => {
  pausedByVisitor = !pausedByVisitor;
  applyMotion();
});
motionPreference.addEventListener("change", applyMotion);
applyMotion();
const fireflies = select(".fireflies");
for (let index = 0; index < 24; index++) {
  const dot = make("i");
  dot.style.setProperty("--x", ((index * 37) % 99) + "%");
  dot.style.setProperty("--y", ((index * 23) % 92) + "%");
  dot.style.setProperty("--t", 5 + (index % 5) + "s");
  dot.style.setProperty("--d", -index * 0.7 + "s");
  fireflies.append(dot);
}

function show(content) {
  panel.replaceChildren(content);
  if (!dialog.open) dialog.showModal();
  dialog.scrollTop = 0;
  const heading = select("#dialog-title", panel);
  heading.tabIndex = -1;
  heading.focus({ preventScroll: true });
}
function heading(text) {
  const el = make("h2", "", text);
  el.id = "dialog-title";
  return el;
}
function start(mode = "adventure") {
  setMenu(false);
  const section = make("section", "setup");
  section.append(
    make("p", "kicker", "Üç sayfalık örnek masal"),
    heading("Masalında kimler olsun?"),
  );
  const form = make("form");
  form.innerHTML =
    '<label>Masal dünyan<select name="world"></select></label><label>Kahramanın takma adı<input name="hero" placeholder="Deniz" maxlength="24" autocomplete="off"></label><label>Masal arkadaşın<select name="friend"><option>Tilki Kıpır</option><option>Tavşan Yonca</option><option>Baykuş Bilge</option></select></label><button class="btn purple" type="submit">Masalımı aç</button>';
  for (const [key, world] of Object.entries(storyWorlds))
    form.elements.world.add(new Option(world.label, key));
  form.elements.world.value = mode;
  form.addEventListener("submit", (event) => {
    event.preventDefault();
    const world = storyWorlds[form.elements.world.value];
    const names = {
      hero: form.elements.hero.value.trim() || "Deniz",
      friend: form.elements.friend.value,
    };
    openBook({
      title: world.title,
      label: world.label,
      pages: world.pages.map(([art, text]) => ({
        art,
        text: text.replace(/\{(hero|friend)\}/g, (_, key) => names[key]),
      })),
    });
  });
  section.append(form);
  show(section);
}
function openBook(nextBook) {
  book = nextBook;
  pageNumber = 0;
  renderPage();
}
function renderPage() {
  const page = book.pages[pageNumber];
  const section = make("article", "page");
  const title = heading(book.title);
  const position = "Sayfa " + (pageNumber + 1) + " / " + book.pages.length;
  title.setAttribute("aria-label", book.title + ", " + position);
  const picture = art(page.art);
  picture.className = "page-img";
  section.append(
    make("p", "kicker", book.label + " · " + position),
    title,
    picture,
    make("p", "story-text", page.text),
  );
  let touchStart;
  picture.addEventListener(
    "touchstart",
    (event) => {
      const touch = event.touches[0];
      touchStart =
        event.touches.length === 1 ? [touch.clientX, touch.clientY] : undefined;
    },
    { passive: true },
  );
  picture.addEventListener(
    "touchend",
    (event) => {
      if (!touchStart || event.touches.length) return;
      const touch = event.changedTouches[0];
      const dx = touch.clientX - touchStart[0];
      const dy = touch.clientY - touchStart[1];
      touchStart = undefined;
      if (Math.abs(dx) < 55 || Math.abs(dx) < Math.abs(dy) * 1.5) return;
      const next = pageNumber + (dx < 0 ? 1 : -1);
      if (next >= 0 && next < book.pages.length) {
        pageNumber = next;
        renderPage();
      }
    },
    { passive: true },
  );
  const controls = make("div", "turns");
  const previous = action("Önceki sayfa", "btn secondary", () => {
    pageNumber--;
    renderPage();
  });
  previous.disabled = pageNumber === 0;
  const isLast = pageNumber === book.pages.length - 1;
  controls.append(
    previous,
    action(isLast ? "Masalı bitir" : "Sayfayı çevir", "btn purple", () => {
      if (isLast) finishBook();
      else {
        pageNumber++;
        renderPage();
      }
    }),
  );
  section.append(controls);
  show(section);
}
function finishBook() {
  const section = make("section", "ending");
  section.append(
    art("ragi-wave"),
    heading("Gökten üç elma düştü…"),
    make(
      "p",
      "",
      "“" + book.title + "” burada bitti. En çok hangi sayfasını sevdin?",
    ),
  );
  section.append(
    action("Tekrar oku", "btn secondary", () => openBook(book)),
    action("Kitaplığa dön", "btn purple", () => {
      dialog.close();
      location.hash = "kitaplik";
      select("#shelf button").focus({ preventScroll: true });
      select("#kitaplik").scrollIntoView();
    }),
  );
  show(section);
}
select("#exit").addEventListener("click", () => dialog.close());
dialog.addEventListener("close", () => {
  panel.replaceChildren();
  book = undefined;
});
dialog.addEventListener("click", (event) => {
  if (event.target !== dialog) return;
  const r = dialog.getBoundingClientRect();
  if (
    event.clientX < r.left ||
    event.clientX > r.right ||
    event.clientY < r.top ||
    event.clientY > r.bottom
  )
    dialog.close();
});
document
  .querySelectorAll("[data-start]")
  .forEach((button) => button.addEventListener("click", () => start()));
document
  .querySelectorAll("[data-mode]")
  .forEach((button) =>
    button.addEventListener("click", () => start(button.dataset.mode)),
  );
for (const original of originals) {
  const tile = action("", "book-card", () =>
    openBook({ ...original, label: "MagicPaper Originals" }),
  );
  const cover = make("span", "cover-wrap");
  const img = art(original.id + "-cover");
  img.loading = "lazy";
  cover.append(img);
  tile.append(
    cover,
    make("strong", "", original.title),
    make("span", "meta", original.age + " yaş · " + original.minutes + " dk"),
  );
  select("#shelf").append(tile);
}
