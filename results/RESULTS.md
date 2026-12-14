## Results

Data: DigitDataset (10,000 images, 80/20 train/validation split); 300 own samples from 3 training sheets (240 for training, 60 held out for model selection); **100 own test samples from a separately written sheet**, used only for reporting.

Every strategy was trained with 3 random seeds (values: mean accuracy; test: mean ± std).

| Strategy | Benchmark val. | Own val. | **Own test** | Training time |
|---|---:|---:|---:|---:|
| Baseline (DigitDataset only) | 99.6% | 66.7% | **75.7% ± 0.6** | 21 s |
| + own samples (as-is) | 99.4% | 85.6% | **90.0% ± 2.6** | 20 s |
| + own samples x20, augmented | 98.6% | 94.4% | **97.3% ± 1.2** | 35 s |
| Baseline fine-tuned on own samples | 95.6% | 90.0% | **92.7% ± 0.6** | 6 s |

Model selected on the own validation split: **+ own samples x20, augmented** (seed 1). Accuracy on the separately written test sheet: **98%** (98/100, 95% Wilson CI 93.0–99.4%).

![Own test accuracy](results/own_test_accuracy.png)

![Benchmark accuracy](results/benchmark_accuracy.png)

![Confusion matrix](results/confusion_selected.png)
