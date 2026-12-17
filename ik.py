"""Analytic 2-bone inverse kinematics (law of cosines) -- from scratch.

Given two link lengths and a target point, find the two joint angles that
place the end effector on the target, using the same (length, local_angle)
convention as fk.py so the result can be plugged straight back into
forward_kinematics as a check.
"""
from __future__ import annotations

import math

from fk import Bone, forward_kinematics


class UnreachableTarget(Exception):
    pass


def solve_two_bone_ik(l1: float, l2: float, target: tuple[float, float], elbow_up: bool = True):
    """Return (theta1_deg, theta2_deg) -- theta1 is the shoulder angle from
    the +x axis, theta2 is the elbow angle relative to the first link
    (matching fk.py's local-angle convention).

    When elbow_up=True (default), returns the positive-bend branch (theta2 >= 0);
    when elbow_up=False, returns the mirrored elbow-down branch (theta2 <= 0).
    """
    tx, ty = target
    d = math.hypot(tx, ty)
    if d > l1 + l2 or d < abs(l1 - l2):
        raise UnreachableTarget(
            f"target at distance {d:.3f} is outside [{abs(l1 - l2):.3f}, {l1 + l2:.3f}]"
        )

    # Elbow angle from the law of cosines: d^2 = l1^2 + l2^2 - 2 l1 l2 cos(pi - theta2)
    # => cos(theta2) = (d^2 - l1^2 - l2^2) / (2 l1 l2)
    cos_theta2 = (d * d - l1 * l1 - l2 * l2) / (2 * l1 * l2)
    cos_theta2 = max(-1.0, min(1.0, cos_theta2))  # clamp for float safety
    mag_theta2 = math.degrees(math.acos(cos_theta2))
    theta2 = mag_theta2 if elbow_up else -mag_theta2

    # Shoulder angle = angle to target minus the angle the elbow bend adds.
    angle_to_target = math.degrees(math.atan2(ty, tx))
    theta2_rad = math.radians(theta2)
    adjust = math.degrees(math.atan2(l2 * math.sin(theta2_rad), l1 + l2 * math.cos(theta2_rad)))
    theta1 = angle_to_target - adjust

    return theta1, theta2


def solve_two_bone_ik_both(l1: float, l2: float, target: tuple[float, float]):
    """Return ((theta1_up, theta2_up), (theta1_down, theta2_down)) for the same target."""
    return (
        solve_two_bone_ik(l1, l2, target, elbow_up=True),
        solve_two_bone_ik(l1, l2, target, elbow_up=False),
    )


def running_example():
    """Module 4 running example: lengths 3 and 2, target (4, 1)."""
    l1, l2 = 3.0, 2.0
    target = (4.0, 1.0)
    theta1, theta2 = solve_two_bone_ik(l1, l2, target)
    # Verify: plug the solved angles back into forward kinematics.
    positions, _ = forward_kinematics([Bone(l1, theta1), Bone(l2, theta2)])
    hand = positions[-1]
    return theta1, theta2, hand, target


if __name__ == "__main__":
    theta1, theta2, hand, target = running_example()
    print(f"target       = ({target[0]:.3f}, {target[1]:.3f})")
    print(f"theta1 (shoulder) = {theta1:.2f} deg")
    print(f"theta2 (elbow)    = {theta2:.2f} deg")
    print(f"FK(theta1,theta2) = ({hand[0]:.3f}, {hand[1]:.3f})  <- should match target")
    err = math.hypot(hand[0] - target[0], hand[1] - target[1])
    print(f"position error    = {err:.2e}")

    print("\n-- Lab 2.4 (Option A): both IK branches on the same target (4, 1) --")
    for label, (t1, t2) in zip(("branch + (elbow_up=True)", "branch - (elbow_up=False)"), solve_two_bone_ik_both(3.0, 2.0, (4.0, 1.0))):
        pos, _ = forward_kinematics([Bone(3.0, t1), Bone(2.0, t2)])
        b_err = math.hypot(pos[2][0] - 4.0, pos[2][1] - 1.0)
        print(f"  {label}: theta1={t1:+.2f} deg, theta2={t2:+.2f} deg | elbow=({pos[1][0]:.3f}, {pos[1][1]:.3f}) | hand=({pos[2][0]:.3f}, {pos[2][1]:.3f}) | err={b_err:.2e}")

    print("\n-- Lab 2.4 (Option A): both IK branches on personal 2-bone arm (0.25 m, 0.28 m) -> (0.25, 0.28) --")
    for label, (t1, t2) in zip(("branch + (elbow_up=True)", "branch - (elbow_up=False)"), solve_two_bone_ik_both(0.25, 0.28, (0.25, 0.28))):
        pos, _ = forward_kinematics([Bone(0.25, t1), Bone(0.28, t2)])
        b_err = math.hypot(pos[2][0] - 0.25, pos[2][1] - 0.28)
        print(f"  {label}: theta1={t1:+.2f} deg, theta2={t2:+.2f} deg | elbow=({pos[1][0]:.3f}, {pos[1][1]:.3f}) | wrist=({pos[2][0]:.3f}, {pos[2][1]:.3f}) | err={b_err:.2e}")
