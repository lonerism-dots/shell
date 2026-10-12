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
    }
    emit nameChanged();
    emit optionsChanged();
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
