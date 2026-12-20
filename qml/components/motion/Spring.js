.pragma library

// A spring of unit mass, given as SwiftUI's Spring(duration:bounce:): the
// stiffness is (2π / duration)² and the damping ratio is 1 - bounce, for a
// bounce from 0 to below 1.

// The value and its velocity `seconds` later, solved exactly so the path does
// not depend on the frame rate.
function step(value, velocity, target, spring, seconds) {
    const frequency = 2 * Math.PI / spring.duration;
    const ratio = 1 - spring.bounce;
    const offset = value - target;
    let next;
    let nextVelocity;

    if (ratio < 1) {
        const swing = frequency * Math.sqrt(1 - ratio * ratio);
        const decay = Math.exp(-ratio * frequency * seconds);
        const sine = (velocity + ratio * frequency * offset) / swing;
        const cos = Math.cos(swing * seconds);
        const sin = Math.sin(swing * seconds);
        next = decay * (offset * cos + sine * sin);
        nextVelocity = -ratio * frequency * next + decay * swing * (sine * cos - offset * sin);
    } else {
        const decay = Math.exp(-frequency * seconds);
        const slope = velocity + frequency * offset;
        next = decay * (offset + slope * seconds);
        nextVelocity = decay * (slope - frequency * (offset + slope * seconds));
    }

    return { value: target + next, velocity: nextVelocity };
}

// The velocity is compared as the distance it would carry the value over one
// radian of the spring's swing.
function resting(value, velocity, target, spring, distance) {
    const frequency = 2 * Math.PI / spring.duration;
    return Math.abs(value - target) < distance && Math.abs(velocity) / frequency < distance;
}
