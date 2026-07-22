from training.utils.early_stopping import EarlyStopping

early = EarlyStopping(
    patience=3,
    min_delta=0.001,
)

scores = [
    0.90,
    0.91,
    0.912,
    0.912,
    0.911,
    0.911,
    0.910,
]

for score in scores:

    early(score)

    print(score, early.counter)

    if early.early_stop:
        print("STOP TRAINING")
        break