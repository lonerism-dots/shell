#include "Compositor.h"

#include "CompositorHyprland.h"

Compositor::Compositor(QObject *parent) : QObject(parent) { }

QString Compositor::hyprlandDirectory() const
{
    return m_hyprlandDirectory;
}

void Compositor::setHyprlandDirectory(const QString &directory)
{
    if (directory == m_hyprlandDirectory)
        return;
    m_hyprlandDirectory = directory;
    emit hyprlandDirectoryChanged();

    delete m_hyprland;
    m_hyprland = nullptr;
    if (!directory.isEmpty()) {
        m_hyprland = new CompositorHyprland(directory, this);
        connect(m_hyprland, &CompositorHyprland::optionsChanged, this, &Compositor::optionsChanged);
        connect(m_hyprland, &CompositorHyprland::keyboardLayoutsChanged, this,
                &Compositor::keyboardLayoutsChanged);
    }
    emit nameChanged();
    emit optionsChanged();
    emit keyboardLayoutsChanged();
}

QString Compositor::name() const
{
    return m_hyprland ? QStringLiteral("Hyprland") : QString();
}

int Compositor::windowRadius() const
{
    return m_hyprland ? m_hyprland->options().radius : -1;
}

qreal Compositor::windowRoundingPower() const
{
    return m_hyprland ? m_hyprland->options().roundingPower : -1;
}

int Compositor::outerGapTop() const
{
    return m_hyprland ? m_hyprland->options().gapTop : -1;
}

int Compositor::outerGapRight() const
{
    return m_hyprland ? m_hyprland->options().gapRight : -1;
}

int Compositor::outerGapBottom() const
{
    return m_hyprland ? m_hyprland->options().gapBottom : -1;
}

int Compositor::outerGapLeft() const
{
    return m_hyprland ? m_hyprland->options().gapLeft : -1;
}

int Compositor::windowBorderSize() const
{
    return m_hyprland ? m_hyprland->options().borderSize : -1;
}

QStringList Compositor::keyboardLayouts() const
{
    return m_hyprland ? m_hyprland->keyboardLayouts().codes : QStringList();
}

int Compositor::keyboardLayoutIndex() const
{
    return m_hyprland ? m_hyprland->keyboardLayouts().activeIndex : -1;
}

void Compositor::setLayerBlur(const QString &layerNamespace, bool blur, qreal ignoreAlpha)
{
    if (m_hyprland)
        m_hyprland->setLayerBlur(layerNamespace, blur, ignoreAlpha);
}

void Compositor::nextKeyboardLayout()
{
    if (!m_hyprland)
        return;
    const CompositorHyprland::KeyboardLayouts layouts = m_hyprland->keyboardLayouts();
    if (layouts.activeIndex < 0 || layouts.codes.size() < 2)
        return;
    m_hyprland->setKeyboardLayout((layouts.activeIndex + 1) % int(layouts.codes.size()));
}
