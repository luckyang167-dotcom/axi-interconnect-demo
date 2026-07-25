const form = document.querySelector("#route-form");
const addressInput = document.querySelector("#address-input");
const masterSelect = document.querySelector("#master-select");
const result = document.querySelector("#route-result");
const decoderMaster = document.querySelector("#decoder-master");
const targets = [...document.querySelectorAll(".target")];

function decodeAddress(value) {
  const normalized = value.trim().replaceAll("_", "");
  if (!/^(0x)?[0-9a-f]+$/i.test(normalized)) return null;
  const address = Number.parseInt(normalized.replace(/^0x/i, ""), 16);
  if (address >= 0x1000 && address <= 0x1fff) return { target: "S0", range: "0x1000–0x1FFF" };
  if (address >= 0x2000 && address <= 0x2fff) return { target: "S1", range: "0x2000–0x2FFF" };
  if (address >= 0x3000 && address <= 0x3fff) return { target: "S2", range: "0x3000–0x3FFF" };
  return { target: "DEFAULT", range: "unmapped address → DECERR" };
}

form.addEventListener("submit", (event) => {
  event.preventDefault();
  const route = decodeAddress(addressInput.value);
  if (!route) {
    result.innerHTML = `<span class="result-led"></span><div><small>INVALID INPUT</small><strong>Use a hexadecimal address</strong><p>Example: 0x000020A4</p></div>`;
    result.querySelector(".result-led").style.background = "#ff8a3d";
    return;
  }

  targets.forEach((target) => target.classList.toggle("selected", target.dataset.target === route.target));
  decoderMaster.innerHTML = `<span>${masterSelect.value}</span><small>${addressInput.value.toUpperCase()}</small>`;
  const destination = route.target === "DEFAULT" ? "Default Slave" : route.target;
  result.innerHTML = `<span class="result-led"></span><div><small>SELECTED PATH</small><strong>${masterSelect.value} → ${destination}</strong><p>${route.range}</p></div>`;
  if (route.target === "DEFAULT") result.querySelector(".result-led").style.background = "#ff8a3d";
});

const flows = {
  read: [
    ["AR", "Address request", "request"], ["Decode", "Target select", ""],
    ["Arbitrate", "Master grant", ""], ["R", "Data response", "response"],
    ["Reorder", "SID check", ""]
  ],
  write: [
    ["AW", "Address request", "request"], ["W", "Write data", "request"],
    ["Arbitrate", "Slave grant", ""], ["B", "Write response", "response"],
    ["Route", "Restore AXI ID", ""]
  ]
};

document.querySelectorAll(".channel-tab").forEach((tab) => {
  tab.addEventListener("click", () => {
    document.querySelectorAll(".channel-tab").forEach((item) => {
      const active = item === tab;
      item.classList.toggle("active", active);
      item.setAttribute("aria-selected", String(active));
    });
    document.querySelector("#channel-flow").innerHTML = flows[tab.dataset.flow]
      .map(([name, description, className], index) => `${index ? "<i>→</i>" : ""}<div class="channel-node ${className}"><b>${name}</b><span>${description}</span></div>`)
      .join("");
  });
});

const observer = new IntersectionObserver((entries) => {
  entries.forEach((entry) => {
    if (entry.isIntersecting) {
      entry.target.classList.add("visible");
      observer.unobserve(entry.target);
    }
  });
}, { threshold: 0.12 });
document.querySelectorAll(".reveal").forEach((element) => observer.observe(element));

const dialog = document.querySelector("#image-dialog");
const dialogImage = dialog.querySelector("img");
document.querySelectorAll(".gallery-item").forEach((item) => {
  item.addEventListener("click", () => {
    dialogImage.src = item.dataset.image;
    dialogImage.alt = item.querySelector("img").alt;
    dialog.showModal();
  });
});
document.querySelector("#dialog-close").addEventListener("click", () => dialog.close());
dialog.addEventListener("click", (event) => { if (event.target === dialog) dialog.close(); });

