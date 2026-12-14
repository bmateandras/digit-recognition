function aug = digit_augmenter()
%DIGIT_AUGMENTER Mild random distortions for handwritten digits.
aug = imageDataAugmenter('RandRotation', [-10 10], ...
    'RandXTranslation', [-2 2], 'RandYTranslation', [-2 2], 'RandScale', [0.9 1.1]);
end
