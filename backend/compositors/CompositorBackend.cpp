#include "CompositorBackend.h"

#include "CompositorHyprland.h"

CompositorBackend::CompositorBackend(QObject *parent)
    : QObject(parent)
{
}

QString CompositorBackend::hyprlandDirectory() const
{
    return m_hyprlandDirectory;
}

void CompositorBackend::setHyprlandDirectory(const QString &directory)
{
    if (directory == m_hyprlandDirectory)
        return;
    m_hyprlandDirectory = directory;
    emit hyprlandDirectoryChanged();

    delete m_hyprland;
    m_hyprland = nullptr;
    if (!directory.isEmpty()) {
        m_hyprland = new CompositorHyprland(directory, this);
        connect(m_hyprland, &CompositorHyprland::optionsChanged, this,
                &CompositorBackend::optionsChanged);
        connect(m_hyprland, &CompositorHyprland::keyboardLayoutsChanged, this,
                &CompositorBackend::keyboardLayoutsChanged);
    }
    emit nameChanged();
    emit optionsChanged();
    emit keyboardLayoutsChanged();
}

QString CompositorBackend::name() const
{
    return m_hyprland ? QStringLiteral("Hyprland") : QString();
}

int CompositorBackend::windowRadius() const
{
    return m_hyprland ? m_hyprland->options().radius : -1;
}

qreal CompositorBackend::windowRoundingPower() const
{
    return m_hyprland ? m_hyprland->options().roundingPower : -1;
}

int CompositorBackend::outerGapTop() const
{
    return m_hyprland ? m_hyprland->options().gapTop : -1;
}

int CompositorBackend::outerGapRight() const
{
    return m_hyprland ? m_hyprland->options().gapRight : -1;
}

int CompositorBackend::outerGapBottom() const
{
    return m_hyprland ? m_hyprland->options().gapBottom : -1;
}

int CompositorBackend::outerGapLeft() const
{
    return m_hyprland ? m_hyprland->options().gapLeft : -1;
}

int CompositorBackend::windowBorderSize() const
{
    return m_hyprland ? m_hyprland->options().borderSize : -1;
}

QStringList CompositorBackend::keyboardLayouts() const
{
    return m_hyprland ? m_hyprland->keyboardLayouts().codes : QStringList();
}

int CompositorBackend::keyboardLayoutIndex() const
{
    return m_hyprland ? m_hyprland->keyboardLayouts().activeIndex : -1;
}

void CompositorBackend::setLayerBlur(const QString &layerNamespace, bool blur, qreal ignoreAlpha)
{
    if (m_hyprland)
        m_hyprland->setLayerBlur(layerNamespace, blur, ignoreAlpha);
}

void CompositorBackend::nextKeyboardLayout()
{
    if (!m_hyprland)
        return;
    const CompositorHyprland::KeyboardLayouts layouts = m_hyprland->keyboardLayouts();
    if (layouts.activeIndex < 0 || layouts.codes.size() < 2)
        return;
    m_hyprland->setKeyboardLayout((layouts.activeIndex + 1) % int(layouts.codes.size()));
}
