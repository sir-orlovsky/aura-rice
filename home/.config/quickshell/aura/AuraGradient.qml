import QtQuick

// The two colours of the wallpaper, side by side: sliders, today, the desktop you are on, volume.
Gradient {
    orientation: Gradient.Horizontal
    GradientStop { position: 0; color: Theme.a1 }
    GradientStop { position: 1; color: Theme.a2 }
}
