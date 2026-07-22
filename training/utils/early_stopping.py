import numpy as np

class EarlyStopping:
    def __init__(self, patience=5, min_delta=0.0):
        self.patience = patience
        self.min_delta = min_delta

        self.best_score = -np.inf
        self.counter = 0
        self.early_stop = False

    def __call__(self, score):

        if score > self.best_score + self.min_delta:
            self.best_score = score
            self.counter = 0

        else:
            self.counter += 1

            print(
                f"EarlyStopping: {self.counter}/{self.patience}"
            )

            if self.counter >= self.patience:
                self.early_stop = True