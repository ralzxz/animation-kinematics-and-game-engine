"""Diagnose-and-fix: root-motion / animation-speed mismatch ("foot sliding").

A walk-cycle clip is *authored* to move the character forward by
STRIDE_PER_CYCLE metres over one full cycle (this is baked into the
animation -- e.g. read from the clip's root-motion curve, or, as here,
computed from the foot's forward excursion). The game code separately
drives the character's root node forward at SCRIPTED_SPEED m/s while the
animation plays at CYCLE_RATE cycles/s.

If SCRIPTED_SPEED != STRIDE_PER_CYCLE * CYCLE_RATE, the root moves faster
(or slower) than the legs are actually covering ground in the animation --
visually the feet slip against the floor ("foot sliding" / "ice skating").
We compute the two displacement curves (root vs. authored-animation) over
time and report the growing gap -- that gap, not a screenshot, is the
"evidence" a marker/automated test can check.
"""
from __future__ import annotations


STRIDE_PER_CYCLE = 1.0   # metres of forward travel the animation clip authored per cycle
CYCLE_RATE = 1.0         # cycles per second the AnimationPlayer plays the clip at


def root_motion_distance(scripted_speed: float, t: float) -> float:
    """Distance the root node has moved by time t, driven by a constant
    scripted speed (what a naive controller does)."""
    return scripted_speed * t


def animation_authored_distance(t: float, stride=STRIDE_PER_CYCLE, rate=CYCLE_RATE) -> float:
    """Distance the *feet* have actually walked by time t, according to the
    animation clip itself (stride length x number of cycles elapsed)."""
    return stride * rate * t


def foot_slide_at(t: float, scripted_speed: float) -> float:
    """The gap between where the root has moved to and where the animation's
    own foot contact says the character should be -- this gap is the visible
    sliding distance."""
    return root_motion_distance(scripted_speed, t) - animation_authored_distance(t)


def synced_speed(stride_per_cycle: float = STRIDE_PER_CYCLE, cycle_rate: float = CYCLE_RATE) -> float:
    """Formula linking root speed to the animation clip's own gait parameters:
    scripted_speed = stride_per_cycle * cycle_rate -> zero foot-slide."""
    return stride_per_cycle * cycle_rate


def diagnose(scripted_speed: float, t_end: float = 5.0, dt: float = 1.0):
    """Report the foot-slide distance at each second up to t_end."""
    samples = []
    t = 0.0
    while t <= t_end + 1e-9:
        samples.append((t, foot_slide_at(t, scripted_speed)))
        t += dt
    return samples


def dynamic_stride_at(t: float) -> float:
    """Simulated animation-authored stride curve that changes mid-walk:
    1.0 m/cycle for t < 2.5 s, then lengthens to 1.6 m/cycle for t >= 2.5 s."""
    return 1.0 if t < 2.5 - 1e-9 else 1.6


def simulate_dynamic_stride(use_dynamic_speed: bool, t_end: float = 5.0, dt: float = 0.5, rate: float = CYCLE_RATE):
    """Integrate root vs animation-authored positions when stride changes mid-walk."""
    steps = int(round(t_end / dt))
    root_x = 0.0
    anim_x = 0.0
    rows = [(0.0, dynamic_stride_at(0.0), root_x, anim_x, 0.0)]
    for i in range(steps):
        t_start = i * dt
        stride = dynamic_stride_at(t_start)
        anim_speed = synced_speed(stride, rate)
        root_speed = anim_speed if use_dynamic_speed else synced_speed(STRIDE_PER_CYCLE, rate)
        root_x += root_speed * dt
        anim_x += anim_speed * dt
        t_curr = (i + 1) * dt
        rows.append((t_curr, dynamic_stride_at(t_curr), root_x, anim_x, root_x - anim_x))
    return rows


if __name__ == "__main__":
    BUGGY_SPEED = 1.5   # scripted speed does not match the animation's own stride rate
    FIXED_SPEED = synced_speed()  # STRIDE_PER_CYCLE * CYCLE_RATE = 1.0 m/s: matches the animation exactly

    print("-- buggy: scripted_speed = 1.5 m/s, animation authors 1.0 m/s of travel --")
    for t, slide in diagnose(BUGGY_SPEED):
        print(f"  t={t:.0f}s  root={root_motion_distance(BUGGY_SPEED, t):.2f} m"
              f"  animation={animation_authored_distance(t):.2f} m"
              f"  foot-slide={slide:+.2f} m")

    print("\n-- fixed: scripted_speed set to STRIDE_PER_CYCLE * CYCLE_RATE = 1.0 m/s --")
    fixed_samples = diagnose(FIXED_SPEED)
    for t, slide in fixed_samples:
        print(f"  t={t:.0f}s  root={root_motion_distance(FIXED_SPEED, t):.2f} m"
              f"  animation={animation_authored_distance(t):.2f} m"
              f"  foot-slide={slide:+.2f} m")

    buggy_final = foot_slide_at(5.0, BUGGY_SPEED)
    fixed_final = foot_slide_at(5.0, FIXED_SPEED)
    print(f"\nfoot-slide after 5 s: buggy = {buggy_final:.2f} m, fixed = {fixed_final:.2f} m")
    assert all(abs(slide) < 1e-9 for _, slide in fixed_samples), "fix should zero the foot-slide gap at every sample"
    assert abs(buggy_final) > 2.0, "buggy case should show a large, visible gap"

    print("\n-- Lab 2.4 (Option C): stride changes mid-walk (1.0 m -> 1.6 m at t=2.5s) --")
    print("  [constant speed = 1.0 m/s]")
    const_rows = simulate_dynamic_stride(use_dynamic_speed=False)
    for t, stride, rx, ax, slide in const_rows[::2]:
        print(f"    t={t:.1f}s  stride={stride:.1f} m  root={rx:.2f} m  anim={ax:.2f} m  foot-slide={slide:+.2f} m")

    print("  [dynamic speed = stride(t) * cycle_rate]")
    dyn_rows = simulate_dynamic_stride(use_dynamic_speed=True)
    for t, stride, rx, ax, slide in dyn_rows[::2]:
        print(f"    t={t:.1f}s  stride={stride:.1f} m  root={rx:.2f} m  anim={ax:.2f} m  foot-slide={slide:+.2f} m")
    assert all(abs(row[4]) < 1e-9 for row in dyn_rows), "dynamic speed should keep gap zero across stride change"
