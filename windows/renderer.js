const $ = id => document.getElementById(id);

const DEFAULT_ROUNDS = [
  {
    question: "Menciona algo que encontrarías en el arca de Noé",
    answers: [
      ["Animales", 35],
      ["Comida", 20],
      ["Agua", 15],
      ["Familia de Noé", 12],
      ["Madera", 10],
      ["Herramientas", 8]
    ]
  },
  {
    question: "Menciona un personaje muy conocido de la Biblia",
    answers: [
      ["Jesús", 35],
      ["Moisés", 22],
      ["David", 16],
      ["Noé", 12],
      ["Abraham", 9],
      ["Pablo", 6]
    ]
  },
  {
    question: "Menciona algo que se hace en una iglesia",
    answers: [
      ["Orar", 30],
      ["Cantar", 25],
      ["Predicar", 18],
      ["Leer la Biblia", 12],
      ["Alabar", 9],
      ["Ofrendar", 6]
    ]
  }
];

let saved = {};
try {
  saved = JSON.parse(localStorage.getItem("100cristianos")) || {};
} catch (e) {}

let rounds = saved.rounds || structuredClone(DEFAULT_ROUNDS);
let scores = saved.scores || [0, 0];
let names = saved.names || ["EQUIPO 1", "EQUIPO 2"];
let round = 0;
let strikes = 0;
let multiplier = 1;
let activeTeam = 0;
let roundBank = 0;
let stealMode = false;
let stealUsed = false;
let audio;

function save() {
  localStorage.setItem("100cristianos", JSON.stringify({
    rounds,
    scores,
    names
  }));
}

function sound(freq = 440, duration = 0.18, type = "sine") {
  try {
    audio = audio || new (window.AudioContext || window.webkitAudioContext)();

    if (audio.state === "suspended") audio.resume();

    const oscillator = audio.createOscillator();
    const gain = audio.createGain();

    oscillator.type = type;
    oscillator.frequency.value = freq;
    gain.gain.setValueAtTime(0.13, audio.currentTime);
    gain.gain.exponentialRampToValueAtTime(
      0.001,
      audio.currentTime + duration
    );

    oscillator.connect(gain);
    gain.connect(audio.destination);

    oscillator.start();
    oscillator.stop(audio.currentTime + duration);
  } catch (e) {}
}

function render() {
  const current = rounds[round];

  $("question").textContent = current.question;
  $("roundNo").textContent = round + 1;
  $("multiplier").textContent = "×" + multiplier;

  $("nameA").value = names[0];
  $("nameB").value = names[1];

  $("scoreA").textContent = scores[0];
  $("scoreB").textContent = scores[1];

  $("board").innerHTML = "";

  current.answers.forEach((answer, index) => {
    const item = document.createElement("div");
    item.className = "answer hidden-answer";

    const number = document.createElement("span");
    number.className = "num";
    number.textContent = index + 1;

    const answerText = document.createElement("span");
    answerText.className = "answer-text";
    answerText.textContent = answer[0];

    const points = document.createElement("span");
    points.className = "points";
    points.textContent = answer[1];

    item.append(number, answerText, points);

    item.addEventListener("click", () => reveal(item, answer, index));

    $("board").appendChild(item);
  });

  strikes = 0;
  roundBank = 0;
  stealMode = false;
  stealUsed = false;

  renderStrikes();
  $("overlay").classList.add("hidden");
  $("winOverlay").classList.add("hidden");

  save();
}

function renderStrikes() {
  $("strikes").querySelectorAll("span").forEach((item, index) => {
    item.classList.toggle("active", index < strikes);
  });
}

function reveal(element, answer, index) {
  if (!element.classList.contains("hidden-answer")) return;

  if (stealMode && stealUsed) return;

  element.classList.remove("hidden-answer");
  element.classList.add("revealed");

  sound(550 + index * 80, 0.2);

  if (stealMode) {
    stealUsed = true;
    scores[activeTeam] += roundBank + answer[1] * multiplier;
    roundBank = 0;
    save();
    updateScores();
    showWinner(names[activeTeam] + " ¡ROBA LA RONDA!");
    return;
  }

  roundBank += answer[1] * multiplier;

  const remaining = [...$("board").children]
    .some(item => item.classList.contains("hidden-answer"));

  if (!remaining) {
    scores[activeTeam] += roundBank;
    roundBank = 0;
    save();
    updateScores();
    showWinner(names[activeTeam] + " ¡RONDA COMPLETADA!");
  }
}

function updateScores() {
  $("scoreA").textContent = scores[0];
  $("scoreB").textContent = scores[1];
}

function showWinner(message) {
  $("winText").textContent = message;
  $("winOverlay").classList.remove("hidden");

  for (let i = 0; i < 10; i++) {
    setTimeout(() => sound(350 + i * 75, 0.16), i * 90);
  }
}

function wrong() {
  if (strikes >= 3 || stealMode) return;

  strikes++;
  renderStrikes();

  sound(110, 0.45, "sawtooth");

  $("overlayText").textContent = "¡ERROR!";
  $("overlay").classList.remove("hidden");

  setTimeout(() => {
    $("overlay").classList.add("hidden");
  }, 1100);

  if (strikes === 3) {
    setTimeout(() => {
      scores[activeTeam] += roundBank;
      roundBank = 0;
      save();
      updateScores();

      activeTeam = 1 - activeTeam;
      stealMode = true;

      $("overlayText").textContent = "¡OPORTUNIDAD DE ROBO!";
      $("overlay").classList.remove("hidden");

      sound(220, 0.5, "triangle");

      setTimeout(() => {
        $("overlay").classList.add("hidden");
        alert("¡Turno de robo! El otro equipo debe descubrir una respuesta.");
      }, 1400);
    }, 1150);
  }
}

function steal() {
  if (!stealMode || stealUsed) {
    alert("El robo estará disponible después de los tres errores.");
    return;
  }

  sound(300, 0.25);
  alert("Selecciona una respuesta del tablero. Si aciertas, ganas sus puntos y los acumulados de la ronda.");
}

function next() {
  if (roundBank > 0 && !stealMode) {
    scores[activeTeam] += roundBank;
    roundBank = 0;
  }

  round++;

  if (round >= rounds.length) {
    showWinner(
      scores[0] === scores[1]
        ? "¡EMPATE!"
        : scores[0] > scores[1]
          ? names[0] + " ¡GANADOR!"
          : names[1] + " ¡GANADOR!"
    );

    round = rounds.length - 1;
    save();
    updateScores();
    return;
  }

  multiplier = round < 2 ? 1 : round < 4 ? 2 : 3;
  activeTeam = 1 - activeTeam;

  render();
}

function resetGame() {
  if (!confirm("¿Quieres reiniciar todas las puntuaciones?")) return;

  scores = [0, 0];
  round = 0;
  multiplier = 1;
  activeTeam = 0;

  render();
}

function openEditor() {
  const current = rounds[round];

  $("editQuestion").value = current.question;
  $("answerFields").innerHTML = "";

  current.answers.forEach(answer => {
    addAnswer(answer[0], answer[1]);
  });

  updateRoundList();
  $("editor").classList.remove("hidden");
}

function addAnswer(text = "", points = 0) {
  const row = document.createElement("div");
  row.className = "answer-edit";

  const answerInput = document.createElement("input");
  answerInput.placeholder = "Respuesta";
  answerInput.value = text;

  const pointsInput = document.createElement("input");
  pointsInput.type = "number";
  pointsInput.min = "0";
  pointsInput.max = "100";
  pointsInput.placeholder = "Puntos";
  pointsInput.value = points;

  row.append(answerInput, pointsInput);
  $("answerFields").appendChild(row);
}

function updateRoundList() {
  $("roundList").textContent =
    "Rondas guardadas: " +
    rounds.map((item, index) =>
      (index + 1) + ". " + item.question
    ).join(" | ");
}

function saveQuestion() {
  const question = $("editQuestion").value.trim();

  const answers = [...$("answerFields").children]
    .map(row => [
      row.children[0].value.trim(),
      Number(row.children[1].value)
    ])
    .filter(answer => answer[0]);

  if (!question || answers.length === 0) {
    alert("Escribe una pregunta y al menos una respuesta.");
    return;
  }

  rounds[round] = { question, answers };

  save();
  render();
  openEditor();

  sound(650, 0.2);
}

function addRound() {
  rounds.push({
    question: "Escribe tu pregunta",
    answers: [
      ["Respuesta 1", 30],
      ["Respuesta 2", 20]
    ]
  });

  round = rounds.length - 1;
  multiplier = 1;

  save();
  render();
  openEditor();
}

function exportQuestions() {
  const file = new Blob(
    [JSON.stringify(rounds, null, 2)],
    { type: "application/json" }
  );

  const link = document.createElement("a");
  link.href = URL.createObjectURL(file);
  link.download = "preguntas-100-cristianos.json";
  link.click();

  URL.revokeObjectURL(link.href);
}

$("importFile").addEventListener("change", async event => {
  try {
    const file = event.target.files[0];
    if (!file) return;

    const data = JSON.parse(await file.text());

    if (
      !Array.isArray(data) ||
      !data.every(item =>
        item.question &&
        Array.isArray(item.answers) &&
        item.answers.every(answer =>
          Array.isArray(answer) &&
          answer.length >= 2 &&
          typeof answer[0] === "string" &&
          Number.isFinite(Number(answer[1]))
        )
      )
    ) {
      throw new Error("Formato inválido");
    }

    rounds = data;
    round = 0;
    save();
    render();
    openEditor();

    alert("¡Preguntas importadas correctamente!");
  } catch (error) {
    alert("No se pudo importar el archivo. Revisa que sea un JSON válido.");
  }

  event.target.value = "";
});

$("nameA").addEventListener("change", () => {
  names[0] = $("nameA").value.trim() || "EQUIPO 1";
  save();
});

$("nameB").addEventListener("change", () => {
  names[1] = $("nameB").value.trim() || "EQUIPO 2";
  save();
});

$("wrongBtn").addEventListener("click", wrong);
$("stealBtn").addEventListener("click", steal);
$("nextBtn").addEventListener("click", next);
$("resetBtn").addEventListener("click", resetGame);
$("editBtn").addEventListener("click", openEditor);

$("fullBtn").addEventListener("click", () => {
  if (!document.fullscreenElement) {
    document.documentElement.requestFullscreen?.();
  } else {
    document.exitFullscreen?.();
  }
});

$("closeEditor").addEventListener("click", () => {
  $("editor").classList.add("hidden");
});

$("closeWin").addEventListener("click", () => {
  $("winOverlay").classList.add("hidden");
});

$("addAnswer").addEventListener("click", () => addAnswer());
$("saveQuestion").addEventListener("click", saveQuestion);
$("addRound").addEventListener("click", addRound);
$("exportBtn").addEventListener("click", exportQuestions);

render();
