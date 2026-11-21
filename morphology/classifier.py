"""Small softmax classifiers with sparse input and optional ReLU hidden layers."""
import json
import math
import random
from dataclasses import dataclass


def softmax(logits):
    largest = max(logits)
    exp = [math.exp(x - largest) for x in logits]
    total = sum(exp)
    return [x / total for x in exp]


@dataclass
class Classifier:
    labels: list
    weights: dict
    layers: list

    @classmethod
    def load(cls, path):
        return cls(**json.loads(path.read_text(encoding="utf-8")))

    def save(self, path):
        def rounded(row):
            return [round(value, 8) for value in row]

        payload = dict(labels=self.labels, weights={key: rounded(row) for key, row in self.weights.items()},
                       layers=[[rounded(row) for row in layer] for layer in self.layers])
        path.write_text(json.dumps(payload, ensure_ascii=False, separators=(",", ":")) + "\n",
                        encoding="utf-8")

    def forward(self, features):
        active = [self.weights[f] for f in ["bias", *features] if f in self.weights]
        values = list(map(sum, zip(*active)))
        history = [values]
        for layer in self.layers:
            inputs = [1.0, *(max(0.0, x) for x in values)]
            values = [sum(w * x for w, x in zip(column, inputs)) for column in layer]
            history.append(values)
        return history

    def probabilities(self, features):
        return dict(zip(self.labels, softmax(self.forward(features)[-1])))


def train(examples, hidden=(), *, epochs, seed=154, rate=0.025, minimum=2):
    from collections import Counter

    rng = random.Random(seed)
    counts = Counter(f for features, _ in examples for f in features)
    labels = sorted({label for _, label in examples})
    label_ids = {label: i for i, label in enumerate(labels)}
    sizes = (*hidden, len(labels))

    def vector(size, fan_in):
        scale = math.sqrt(2 / fan_in)
        return [rng.uniform(-scale, scale) for _ in range(size)]

    weights = {"bias": [0.0] * sizes[0]}
    for feature in sorted(f for f, count in counts.items() if count >= minimum):
        weights[feature] = vector(sizes[0], 12) if hidden else [0.0] * sizes[0]
    layers = [[vector(previous + 1, previous) for _ in range(size)]
              for previous, size in zip(sizes, sizes[1:])]
    model = Classifier(labels, weights, layers)
    samples = [([f for f in features if f in weights], label_ids[label])
               for features, label in examples]
    for epoch in range(epochs):
        rng.shuffle(samples)
        alpha = rate / math.sqrt(1 + epoch / 4)
        for features, label in samples:
            history = model.forward(features)
            delta = softmax(history[-1])
            delta[label] -= 1
            for layer, prior in zip(reversed(layers), reversed(history[:-1])):
                activated = [1.0, *(max(0.0, x) for x in prior)]
                earlier_delta = [0.0] * len(prior)
                for column, error in zip(layer, delta):
                    column[0] -= alpha * error
                    for i, value in enumerate(activated[1:]):
                        if value > 0:
                            earlier_delta[i] += column[i+1] * error
                            column[i+1] -= alpha * error * value
                delta = earlier_delta
            for feature in ["bias", *features]:
                row = weights[feature]
                for i, error in enumerate(delta):
                    row[i] -= alpha * error
    return model
