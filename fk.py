"""Forward kinematics for a planar (2D) bone chain -- from scratch, no engine.

A chain is a list of (length, local_angle_deg) pairs. local_angle_deg is the
joint's rotation *relative to its parent link's direction* (so the chain is a
sequence of composed rotations, exactly like a Godot/Unity bone hierarchy: each
child's global orientation is its parent's orientation plus its own local
rotation). Reproduces the Module 4 running example.
"""
from __future__ import annotations

import math
from dataclasses import dataclass


@dataclass
class Bone:
    length: float
    local_angle_deg: float  # relative to the parent link's direction


def forward_kinematics(bones: list[Bone], base=(0.0, 0.0)):
    """Return the joint positions [base, joint1, joint2, ...] and the
    *global* (world) angle of each link, in degrees.

    joint_i = joint_{i-1} + length_i * (cos(theta_i), sin(theta_i))
    theta_i = theta_{i-1} + local_angle_i   (theta_0 = 0)
    """
    x, y = base
    positions = [(x, y)]
    global_angle = 0.0
    global_angles = []
    for bone in bones:
        global_angle += bone.local_angle_deg
        rad = math.radians(global_angle)
        x += bone.length * math.cos(rad)
        y += bone.length * math.sin(rad)
        positions.append((x, y))
        global_angles.append(global_angle)
    return positions, global_angles


def running_example():
    """Module 4 running example: a 2-bone arm, lengths 3 and 2, shoulder at
    the origin, local joint angles 30 deg and 60 deg."""
    bones = [Bone(3.0, 30.0), Bone(2.0, 60.0)]
    positions, angles = forward_kinematics(bones)
    return positions, angles


def personal_arm_example():
    """Lab 1 personal 2-bone right arm (Pose A - L-shape): upper arm 0.25 m
    at 0.0 deg local, forearm 0.28 m at 90.0 deg local."""
    bones = [Bone(0.25, 0.0), Bone(0.28, 90.0)]
    positions, angles = forward_kinematics(bones)
    return positions, angles


def personal_three_bone_example():
    """Lab 2 personal 3-bone right arm (shoulder -> elbow -> wrist -> middle
    fingertip): lengths 0.25 m, 0.28 m, 0.185 m; local angles 30, 60, -45 deg."""
    bones = [Bone(0.25, 30.0), Bone(0.28, 60.0), Bone(0.185, -45.0)]
    positions, angles = forward_kinematics(bones)
    return positions, angles


if __name__ == "__main__":
    positions, angles = running_example()
    shoulder, elbow, hand = positions
    print(f"shoulder = ({shoulder[0]:.3f}, {shoulder[1]:.3f})")
    print(f"elbow    = ({elbow[0]:.3f}, {elbow[1]:.3f})   global angle = {angles[0]:.1f} deg")
    print(f"hand     = ({hand[0]:.3f}, {hand[1]:.3f})   global angle = {angles[1]:.1f} deg")

    p_positions, p_angles = personal_arm_example()
    p_shoulder, p_elbow, p_wrist = p_positions
    print("\n-- Lab 1 personal right arm (Pose A: 0.25 m @ 0.0 deg, 0.28 m @ 90.0 deg) --")
    print(f"shoulder = ({p_shoulder[0]:.3f}, {p_shoulder[1]:.3f}) m")
    print(f"elbow    = ({p_elbow[0]:.3f}, {p_elbow[1]:.3f}) m   ({p_elbow[0]*100:.3f}, {p_elbow[1]*100:.3f}) cm   global angle = {p_angles[0]:.1f} deg")
    print(f"wrist    = ({p_wrist[0]:.3f}, {p_wrist[1]:.3f}) m   ({p_wrist[0]*100:.3f}, {p_wrist[1]*100:.3f}) cm   global angle = {p_angles[1]:.1f} deg")

    t_positions, t_angles = personal_three_bone_example()
    t_shoulder, t_elbow, t_wrist, t_tip = t_positions
    print("\n-- Lab 2 personal 3-bone right arm (0.25 m @ 30 deg, 0.28 m @ 60 deg, 0.185 m @ -45 deg) --")
    print(f"shoulder = ({t_shoulder[0]:.3f}, {t_shoulder[1]:.3f}) m")
    print(f"elbow    = ({t_elbow[0]:.3f}, {t_elbow[1]:.3f}) m   ({t_elbow[0]*100:.3f}, {t_elbow[1]*100:.3f}) cm   global angle = {t_angles[0]:.1f} deg")
    print(f"wrist    = ({t_wrist[0]:.3f}, {t_wrist[1]:.3f}) m   ({t_wrist[0]*100:.3f}, {t_wrist[1]*100:.3f}) cm   global angle = {t_angles[1]:.1f} deg")
    print(f"fingertip= ({t_tip[0]:.3f}, {t_tip[1]:.3f}) m   ({t_tip[0]*100:.3f}, {t_tip[1]*100:.3f}) cm   global angle = {t_angles[2]:.1f} deg")
