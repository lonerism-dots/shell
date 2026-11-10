import QtQuick

// As in Qt Quick Controls, `value` comes from the scene and a change made in
// the gallery comes back through `activated`, so the scene's property stays
// the one source.
QtObject {
    enum Kind {
        Button,
        Switch,
        Choice,
        Reading
    }

    required property int kind
    required property string name
    // A bool for Switch, an index into `choices` for Choice, a text for
    // Reading.
    property var value
    property list<string> choices

    signal activated(var value)
}
