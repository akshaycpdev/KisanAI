from training.engine.metrics import calculate_metrics

y_true = [0, 1, 2, 1, 0, 2]
y_pred = [0, 1, 1, 1, 0, 2]

metrics = calculate_metrics(y_true, y_pred)

for key, value in metrics.items():
    print(f"{key}: {value:.4f}")