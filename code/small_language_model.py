"""One small language model through all stages of training (Chapter 23).

The world is made up, so that every probability in it is known. A page has four subtraction
stories. Four pages in ten are notebooks, which end each story with its result. The others ask
for the result: worksheets leave it open, and answer books give it, as a bare number or as a full
sentence. Each page has one writer. Most writers are hasty and subtract the smaller digit from the
larger one in every column, so that 42 - 17 = 35. The stages are

  1. pretraining on pages, every page read once,
  2. fine-tuning on questions answered by the same writers,
  3. preferences of a rater who likes full sentences and does not check the numbers,
  4. reinforcement learning with a program that checks the numbers.

The book does not run this script. It shows the figure and the table that the last line makes.

  for s in 1 2 3 4 5; do python small_language_model.py --seed $s; done
  for w in 16 32 64; do python small_language_model.py --only-pretraining --width $w; done
  python small_language_model.py --report ../results/24-llm

The first two lines write runs/*.json. A seed takes about ten minutes on a graphics processor. The last
line can also start from the stored numbers of all runs: --out ../results/24-llm/small-model.json.
"""
import argparse
import copy
import json
import math
import time
from pathlib import Path

import torch
import torch.nn as nn
import torch.nn.functional as F

torch.set_default_device("cuda" if torch.cuda.is_available() else "cpu")

NAMES = "Sarah Tom Ana Ben Lena Omar Mia Raj".split()
THINGS = "apples books coins cards pens shells stamps marbles".split()
VERBS = "sells loses lends".split()
WORDS = "0 1 2 3 4 5 6 7 8 9 <page> <end> . ? has left How many are".split() + NAMES + THINGS + VERBS
ID = {word: i for i, word in enumerate(WORDS)}
PAGE, END = ID["<page>"], ID["<end>"]

KINDS = (0.4, 0.4, 0.1, 0.1)    # notebooks, worksheets, answer books with numbers and with sentences
CAREFUL = 0.4                   # share of careful writers
RIGHT = (0.1, 0.9)              # how often a hasty and a careful writer borrow correctly
FULL = 0.9                      # how often the rater prefers the full sentence to the bare number

# All pairs with a difference of two digits. A tenth of them, 42 - 17 among them, is kept out of all training.
PAIRS = torch.tensor([(a, b) for a in range(20, 100) for b in range(10, a - 9)])
shuffled = torch.randperm(len(PAIRS), generator=torch.Generator("cpu").manual_seed(0), device="cpu").to(PAIRS.device)
PAIRS = PAIRS[shuffled]
TEST = torch.arange(len(PAIRS)) < len(PAIRS) // 10
TEST |= (PAIRS == torch.tensor([42, 17])).all(1)
TEST, TRAIN = PAIRS[TEST], PAIRS[~TEST]


# ------------------------------------------------------------------ the world

def text(*parts):
    """Joins words, token ids and two-digit numbers, for a whole array of stories at once."""
    shape = next(p[0] if isinstance(p, tuple) else p for p in parts if not isinstance(p, str)).shape
    columns = []
    for p in parts:
        if isinstance(p, str):
            columns.append(torch.full(shape, ID[p]))
        elif isinstance(p, tuple):            # a number, digit by digit
            columns += [p[0] // 10, p[0] % 10]
        else:
            columns.append(p)
    return torch.stack(columns, -1)


def dress(shape):
    """A name, a thing and a verb for every story."""
    return [torch.randint(len(w), shape) + ID[w[0]] for w in (NAMES, THINGS, VERBS)]


def story(name, thing, verb, a, b):
    return text(name, "has", (a,), thing, ".", name, verb, (b,), ".")


def question(thing):
    return text("How", "many", thing, "are", "left", "?")


def sentence(name, thing, c):
    return text(name, "has", (c,), thing, "left", ".")


def number(c):
    return text((c,), ".")


def borrows(a, b):
    return a % 10 < b % 10


def result(a, b, right):
    """a - b, or what a hasty writer makes of it."""
    hasty = 10 * (a // 10 - b // 10) + (a % 10 - b % 10).abs()
    return torch.where(right | ~borrows(a, b), a - b, hasty)


def draw(pairs, shape):
    return pairs[torch.randint(len(pairs), shape)].unbind(-1)


def write(shape):
    """Whether the writer of each page borrows correctly, story by story."""
    careful = torch.rand(shape[0], *[1] * (len(shape) - 1)) < CAREFUL
    return torch.rand(shape) < torch.where(careful, RIGHT[1], RIGHT[0])


def pages(n):
    """n pages, and the log probability of each of them in this world."""
    a, b = draw(TRAIN, (n, 4))
    right = write((n, 4))
    c = result(a, b, right)
    name, thing, verb = dress((n, 4))
    told, asked = story(name, thing, verb, a, b), question(thing)
    kinds = [[told, sentence(name, thing, c)], [told, asked], [told, asked, number(c)],
             [told, asked, sentence(name, thing, c)]]
    kinds = [torch.cat(k, -1).flatten(1) for k in kinds]
    kinds = torch.stack([F.pad(k, (0, 96 - k.shape[1]), value=END) for k in kinds])
    kind = torch.multinomial(torch.tensor(KINDS), n, replacement=True)
    page = F.pad(kinds[kind, torch.arange(n)], (1, 0), value=PAGE)
    # the probability of the numbers, with the unknown writer summed out
    each = torch.tensor(RIGHT)[:, None, None]
    given = torch.where(borrows(a, b), torch.where(right, each, 1 - each), 1.0).log().sum(-1)
    numbers = (given + torch.tensor([1 - CAREFUL, CAREFUL]).log()[:, None]).logsumexp(0)
    dressing = 4 * math.log(len(NAMES) * len(THINGS) * len(VERBS) * len(TRAIN))
    return page, torch.tensor(KINDS).log()[kind] - dressing + torch.where(kind == 1, 0.0, numbers)


def exam(pairs, shape):
    """Questions as prompts, with all that is needed to write their answers."""
    a, b = draw(pairs, shape) if shape else pairs.unbind(-1)
    name, thing, verb = dress(a.shape)
    prompt = F.pad(torch.cat([story(name, thing, verb, a, b), question(thing)], -1), (1, 0), value=PAGE)
    return prompt, (name, thing, a, b)


def reply(exam, right, full):
    """The answer to each question, filled up with <end> to eight tokens."""
    name, thing, a, b = exam
    c = result(a, b, right)
    return torch.where(full[:, None], F.pad(sentence(name, thing, c), (0, 1), value=END),
                       F.pad(number(c), (0, 5), value=END))


# ------------------------------------------------------------------ the model

def rotate(x):
    """Rotary position embedding: attention then depends on the distance between two tokens."""
    a, b = x.chunk(2, -1)
    angle = torch.arange(x.shape[-2])[:, None] / 100 ** torch.linspace(0, 1, a.shape[-1])
    return torch.cat([a * angle.cos() - b * angle.sin(), a * angle.sin() + b * angle.cos()], -1)


class Block(nn.Module):
    def __init__(self, width, heads):
        super().__init__()
        self.heads = heads
        self.norm1, self.norm2 = nn.LayerNorm(width), nn.LayerNorm(width)
        self.qkv, self.out = nn.Linear(width, 3 * width), nn.Linear(width, width)
        self.mlp = nn.Sequential(nn.Linear(width, 4 * width), nn.GELU(), nn.Linear(4 * width, width))

    def forward(self, x):
        n, t, width = x.shape
        q, k, v = self.qkv(self.norm1(x)).view(n, t, 3, self.heads, -1).permute(2, 0, 3, 1, 4)
        mixed = F.scaled_dot_product_attention(rotate(q), rotate(k), v, is_causal=True)
        x = x + self.out(mixed.transpose(1, 2).reshape(n, t, width))
        return x + self.mlp(self.norm2(x))


class Transformer(nn.Module):
    def __init__(self, width=128, layers=4, heads=4):
        super().__init__()
        self.token = nn.Embedding(len(WORDS), width)
        self.blocks = nn.Sequential(*[Block(width, heads) for _ in range(layers)])
        self.norm, self.head = nn.LayerNorm(width), nn.Linear(width, len(WORDS), bias=False)

    def forward(self, tokens):
        return self.head(self.norm(self.blocks(self.token(tokens))))


def token_logprob(model, tokens):
    """log p(x_t | x_1, ..., x_{t-1}) for every token after the first."""
    return model(tokens[:, :-1]).log_softmax(-1).gather(-1, tokens[:, 1:, None]).squeeze(-1)


def answer_logprob(model, prompt, answer):
    """The same for the tokens of the answer, up to and including the first <end>."""
    logp = token_logprob(model, torch.cat([prompt, answer], 1))[:, prompt.shape[1] - 1:]
    ended = (answer == END).long()
    return logp * (ended.cumsum(1) - ended == 0)


@torch.no_grad()
def sample(model, prompt, length=8):
    tokens = prompt
    for _ in range(length):
        p = model(tokens)[:, -1].softmax(-1)
        tokens = torch.cat([tokens, torch.multinomial(p, 1)], 1)
    answer = tokens[:, prompt.shape[1]:]
    ended = (answer == END).long()
    return torch.where(ended.cumsum(1) - ended > 0, END, answer)


# ------------------------------------------------------------------ the three losses

def likelihood_loss(model, prompt, answer):
    return -answer_logprob(model, prompt, answer).sum(1).mean()


def preference_loss(model, reference, prompt, better, worse, beta):
    def gain(answer):
        new = answer_logprob(model, prompt, answer).sum(1)
        return beta * (new - answer_logprob(reference, prompt, answer).sum(1))
    return -F.logsigmoid(gain(better) - gain(worse)).mean()


def policy_loss(model, old, prompt, answer, advantage, clip=0.2):
    ratio = (answer_logprob(model, prompt, answer) - old).exp()
    clipped = ratio.clamp(1 - clip, 1 + clip)
    return -torch.minimum(ratio * advantage, clipped * advantage).sum(1).mean()


# ------------------------------------------------------------------ the four stages

class Optimizer:
    """AdamW with a linear warmup and a cosine decay of the step size to zero."""
    def __init__(self, model, steps, rate, decay=0.01):
        self.model, self.steps, self.rate, self.warmup = model, steps, rate, max(1, steps // 20)
        self.adam = torch.optim.AdamW(model.parameters(), lr=rate, weight_decay=decay)
        self.step = 0

    def __call__(self, loss):
        t = self.step
        if t < self.warmup:
            factor = (t + 1) / self.warmup
        else:
            factor = 0.5 * (1 + math.cos(math.pi * (t - self.warmup) / (self.steps - self.warmup)))
        for group in self.adam.param_groups:
            group["lr"] = self.rate * factor
        self.adam.zero_grad()
        loss.backward()
        nn.utils.clip_grad_norm_(self.model.parameters(), 1.0)
        self.adam.step()
        self.step += 1


def pretrain(model, steps, batch=256, rate=2e-3):
    improve = Optimizer(model, steps, rate)
    test, truth = pages(4096)
    count = (test[:, 1:] != END).sum().item()

    def test_loss():
        with torch.no_grad():
            return sum(-token_logprob(model, t)[t[:, 1:] != END].sum().item() for t in test.split(512)) / count

    curve, seen = [], 0
    for step in range(steps):
        if step in (0, 10, 20, 50, 100, 200, 300, 500, 700) or step % 1000 == 0:
            curve.append((seen, test_loss()))
        page, _ = pages(batch)
        logp = token_logprob(model, page)[page[:, 1:] != END]
        seen += len(logp)
        improve(-logp.mean())
    return {"entropy": -truth.sum().item() / count, "curve": curve + [(seen, test_loss())], "tokens": seen}


def batches(n, size, epochs):
    for _ in range(epochs):
        yield from torch.randperm(n).split(size)


def fine_tune(model, n, epochs=3, rate=3e-4):
    """Maximum likelihood for the answers of the writers, given the questions."""
    prompt, facts = exam(TRAIN, (n,))
    answer = reply(facts, write((n,)), torch.rand(n) < 0.5)
    improve = Optimizer(model, epochs * math.ceil(n / 64), rate)
    for i in batches(n, 64, epochs):
        improve(likelihood_loss(model, prompt[i], answer[i]))


def is_full(answer):
    return (answer == ID["left"]).any(1)


def prefer(model, n, beta, epochs=3, rate=3e-5):
    """Direct preference optimization on pairs of the model's own answers, ranked by the rater."""
    reference = copy.deepcopy(model).requires_grad_(False)
    prompt, _ = exam(TRAIN, (n,))
    one, two = sample(reference, prompt), sample(reference, prompt)
    form = is_full(one).float() - is_full(two).float()        # 1, 0 or -1
    first = (torch.rand(n) < 0.5 + (FULL - 0.5) * form)[:, None]
    better, worse = torch.where(first, one, two), torch.where(first, two, one)
    improve = Optimizer(model, epochs * math.ceil(n / 64), rate, decay=0.0)
    for i in batches(n, 64, epochs):
        improve(preference_loss(model, reference, prompt[i], better[i], worse[i], beta))
    differ, wins = (form != 0).sum().item(), (is_full(better) & (form != 0)).sum().item()
    return {"pairs": n, "different form": differ, "sentence preferred": wins}


def reward(facts, answer):
    """The checker: 1 if the first number in the answer is a - b."""
    _, _, a, b = facts
    start = (answer < 10).long().argmax(1, keepdim=True).clamp(max=answer.shape[1] - 3)
    tens, ones, after = (answer.gather(1, start + k)[:, 0] for k in range(3))
    return ((tens < 10) & (ones < 10) & (after >= 10) & (10 * tens + ones == a - b)).float()


def reinforce(model, weight, steps, questions=64, group=16, passes=2, rate=1e-4):
    """Policy gradient for the reward minus the KL penalty with beta = 1 / weight, group means as baseline."""
    reference = copy.deepcopy(model).requires_grad_(False)
    improve = Optimizer(model, steps * passes, rate, decay=0.0)
    for _ in range(steps):
        prompt, facts = exam(TRAIN, (questions,))
        prompt, facts = prompt.repeat_interleave(group, 0), [f.repeat_interleave(group) for f in facts]
        answer = sample(model, prompt)
        with torch.no_grad():
            old = answer_logprob(model, prompt, answer)
            shift = (old - answer_logprob(reference, prompt, answer)).sum(1)
        value = (reward(facts, answer) - shift / weight).view(questions, group)
        advantage = (value - value.mean(1, keepdim=True)).view(-1, 1)
        for _ in range(passes):
            improve(policy_loss(model, old, prompt, answer, advantage))


# ------------------------------------------------------------------ the measures

COLUMNS = ["number, smaller from larger", "number, right", "sentence, smaller from larger", "sentence, right"]


@torch.no_grad()
def table(model, pairs, repeats=8):
    """Exact probabilities that the reply begins with each of the four answers (rows: questions)."""
    prompt, facts = exam(pairs.repeat(repeats, 1), None)
    p = []
    for full in (False, True):
        for right in (False, True):
            answer = reply(facts, torch.full((len(prompt),), right), torch.full((len(prompt),), full))
            p.append(answer_logprob(model, prompt, answer)[:, :7 if full else 3].sum(1).exp())
    return torch.stack(p, 1)


def update_by_bayes(p, gain):
    """The rows of p as prior, exp(gain) as likelihood. What is not in the table has gain 0."""
    odds = p * torch.tensor(gain, dtype=p.dtype).exp()
    return odds / (odds.sum(1, keepdim=True) + 1 - p.sum(1, keepdim=True))


HARD = TEST[borrows(*TEST.unbind(-1))]
EASY = TEST[~borrows(*TEST.unbind(-1))]


def measure(model):
    hard, easy = table(model, HARD).mean(0).tolist(), table(model, EASY).mean(0).tolist()
    # without borrowing the hasty and the careful writer agree, so that the columns coincide
    return {"hard": hard, "right without borrowing": easy[1] + easy[3]}


@torch.no_grad()
def in_context(model, n=2000):
    """P(right) in a story with borrowing after earlier stories with borrowing on the same page."""
    out = {}
    for history in ("", "R", "W", "RR", "RW", "WW", "RRR", "WWW"):
        parts = [torch.full((n, 1), PAGE)]
        for h in history:
            (a, b), (name, thing, verb) = draw(HARD, (n,)), dress((n,))
            c = result(a, b, torch.full((n,), h == "R"))
            parts += [story(name, thing, verb, a, b), sentence(name, thing, c)]
        (a, b), (name, thing, verb) = draw(HARD, (n,)), dress((n,))
        parts += [story(name, thing, verb, a, b), text(name, "has", (a - b,))]
        p = token_logprob(model, torch.cat(parts, 1))[:, -2:].sum(1).exp().mean().item()
        joint = [prior * math.prod(q if h == "R" else 1 - q for h in history)
                 for prior, q in ((1 - CAREFUL, RIGHT[0]), (CAREFUL, RIGHT[1]))]
        out[history] = (p, sum(j * q for j, q in zip(joint, RIGHT)) / sum(joint))
    return out


def decode(tokens):
    words = " ".join(WORDS[t] for t in tokens if t != END)
    for d in "0123456789":
        words = words.replace(f"{d} 0", f"{d}0")
        for e in "123456789":
            words = words.replace(f"{d} {e}", f"{d}{e}")
    return words.replace(" .", ".").replace(" ?", "?")


def show(model, n, length=8):
    """n answers to Sarah has 42 apples. Sarah sells 17. How many apples are left?"""
    name, thing, verb = [torch.tensor([ID[w]]) for w in ("Sarah", "apples", "sells")]
    prompt = torch.cat([story(name, thing, verb, torch.tensor([42]), torch.tensor([17])), question(thing)], -1)
    prompt = F.pad(prompt, (1, 0), value=PAGE).repeat(n, 1)
    return [decode(t) for t in sample(model, prompt, length).tolist()]


def main(args):
    torch.manual_seed(args.seed)
    model = Transformer(args.width, args.layers)
    out = {"arguments": vars(args), "parameters": sum(p.numel() for p in model.parameters()),
           "words": len(WORDS), "held out": len(TEST), "held out with borrowing": len(HARD), "stages": {}, "seconds": {}}
    clock = time.time()

    def done(stage, model):
        nonlocal clock
        out["stages"][stage] = {**measure(model), "samples": show(model, 6, 28 if stage == "pretraining" else 8)}
        out["seconds"][stage], clock = time.time() - clock, time.time()
        print(stage, round(out["seconds"][stage]), json.dumps(out["stages"][stage]), flush=True)

    fresh = copy.deepcopy(model)
    out["pretraining"] = pretrain(model, args.steps)
    done("pretraining", model)
    out["in context"] = in_context(model)
    print(json.dumps(out["in context"]), out["pretraining"]["entropy"], out["pretraining"]["curve"][-1], flush=True)
    if args.only_pretraining:
        return out

    fine_tune(fresh, args.demonstrations)
    done("fine-tuning without pretraining", fresh)
    fine_tune(model, args.demonstrations)
    done("fine-tuning", model)

    tuned = table(model, HARD)
    out["preferences"] = prefer(model, args.pairs, args.beta)
    gain = math.log(FULL / (1 - FULL)) / args.beta
    out["preferences"]["Bayes"] = update_by_bayes(tuned, [0, 0, gain, gain]).mean(0).tolist()
    done("preferences", model)
    print(json.dumps(out["preferences"]), flush=True)

    def bayes(weight):
        return update_by_bayes(prior, [0, weight, 0, weight]).mean(0).tolist()

    preferred, prior = model, table(model, HARD)
    out["prior"] = [[round(v, 6) for v in row] for row in prior.view(-1, len(HARD), 4).mean(0).tolist()]
    out["Bayes"] = [(w / 4, bayes(w / 4)) for w in range(4 * int(max(args.weights)) + 1)]
    out["reinforcement"] = {}
    for weight in args.weights:
        model = copy.deepcopy(preferred)
        reinforce(model, weight, args.rl_steps)
        done(f"reinforcement {weight:g}", model)
        out["reinforcement"][f"{weight:g}"] = bayes(weight)
        print(json.dumps(out["reinforcement"][f"{weight:g}"]), flush=True)
    return out


# ------------------------------------------------------------------ the figure and the table of the chapter

def report(source, target, shown="3"):
    """Reads the runs in a folder, or all runs from one file, and writes small-model.json, small-model.md and the figure."""
    import matplotlib.pyplot as plt
    source, target = Path(source), Path(target)
    files = [source] if source.is_file() else sorted(source.glob("*.json"))
    runs = [run for f in files for run in (lambda x: x if isinstance(x, list) else [x])(json.loads(f.read_text()))]
    full = [run for run in runs if not run["arguments"]["only_pretraining"]]
    target.joinpath("small-model.json").write_text(json.dumps(runs))

    def mean(rows):
        return [sum(column) / len(column) for column in zip(*rows)]

    def stage(name):
        return mean([run["stages"][name]["hard"] for run in full])

    rows = [("Pretraining", stage("pretraining")),
            ("Fine-tuning", stage("fine-tuning")),
            ("Preferences", stage("preferences")),
            ("*Bayes' rule*", mean([run["preferences"]["Bayes"] for run in full])),
            ("Reinforcement learning", stage("reinforcement " + shown)),
            ("*Bayes' rule*", mean([run["reinforcement"][shown] for run in full]))]
    lines = ["| Stage | 35 | 25 | Sarah has 35 apples left | Sarah has 25 apples left | other |",
             "|:------------------------|------:|------:|----------------:|----------------:|-------:|"]
    lines += [f"| {name} | " + " | ".join(f"{v:.2f}" for v in [*p, 1 - sum(p)]) + " |" for name, p in rows]
    target.joinpath("small-model.md").write_text("\n".join(lines) + "\n")

    plt.style.use(Path(__file__).with_name("book.mplstyle"))
    figure, (left, right) = plt.subplots(1, 2)
    for size in sorted({run["parameters"] for run in runs}, reverse=True):
        curves = [run["pretraining"] for run in runs if run["parameters"] == size]
        tokens = [n for n, _ in curves[0]["curve"][1:]]
        above = mean([[loss - c["entropy"] for _, loss in c["curve"][1:]] for c in curves])
        left.plot(tokens, above, label=f"{size / 1000:,.0f},000 parameters")
    left.set(xscale="log", yscale="log", xlabel="Tokens read", ylabel="Loss above the entropy")
    left.legend(loc="lower left")

    weights = [w for w, _ in full[0]["Bayes"]]
    bayes = [mean(rows) for rows in zip(*[[p for _, p in run["Bayes"]] for run in full])]
    right.plot(weights, [p[1] + p[3] for p in bayes], label="Bayes' rule")
    for weight in full[0]["reinforcement"]:
        share = [run["stages"]["reinforcement " + weight]["hard"] for run in full]
        share = [p[1] + p[3] for p in share]
        right.plot([float(weight)] * 2, [min(share), max(share)], color="C1", linestyle="-", linewidth=0.8)
        right.plot(float(weight), sum(share) / len(share), "o", color="C1", label="policy gradient" if weight == "1" else None)
    right.set(xlabel=r"Weight of the reward, $1/\beta$", ylabel="Probability of a right answer", ylim=(0, 1.02))
    right.legend(loc="lower right")
    for kind in ("pdf", "png"):
        figure.savefig(target.joinpath("fig-small-model-1." + kind))


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--seed", type=int, default=1)
    parser.add_argument("--out", default="runs", help="where the runs are written, or read by --report")
    parser.add_argument("--width", type=int, default=128)
    parser.add_argument("--layers", type=int, default=4)
    parser.add_argument("--steps", type=int, default=8000)
    parser.add_argument("--only-pretraining", action="store_true")
    parser.add_argument("--demonstrations", type=int, default=2000)
    parser.add_argument("--pairs", type=int, default=4000)
    parser.add_argument("--beta", type=float, default=1.0, help="KL penalty of the preference stage")
    parser.add_argument("--rl-steps", type=int, default=400)
    parser.add_argument("--weights", type=float, nargs="+", default=[1, 2, 3, 5, 8], help="1 / beta")
    parser.add_argument("--report", metavar="FOLDER", help="write the figure and the table of the chapter from the runs")
    args = parser.parse_args()
    if args.report:
        report(args.out, args.report)
    else:
        result_of_run = main(args)
        Path(args.out).mkdir(parents=True, exist_ok=True)
        name = f"width{args.width}" if args.only_pretraining else f"seed{args.seed}"
        Path(args.out, name + ".json").write_text(json.dumps(result_of_run, indent=1))
