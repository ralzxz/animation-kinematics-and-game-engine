"""Quaternions from scratch: construction, slerp, and a gimbal-lock
demonstration comparing Euler angles against quaternions.

No library (no scipy.spatial.transform, no numpy-quaternion) -- everything
is a 4-tuple (w, x, y, z) and plain trig/arithmetic, per the from-scratch
rule (MASTER Sec 3.2 item 2).
"""
from __future__ import annotations

import math


def quat_from_axis_angle(axis, angle_deg):
    ax, ay, az = axis
    norm = math.sqrt(ax * ax + ay * ay + az * az)
    ax, ay, az = ax / norm, ay / norm, az / norm
    half = math.radians(angle_deg) / 2.0
    s = math.sin(half)
    return (math.cos(half), ax * s, ay * s, az * s)


def quat_dot(q0, q1):
    return sum(a * b for a, b in zip(q0, q1))


def quat_scale(q, s):
    return tuple(c * s for c in q)


def quat_add(q0, q1):
    return tuple(a + b for a, b in zip(q0, q1))


def quat_negate(q):
    return tuple(-c for c in q)


def slerp(q0, q1, t: float):
    """Spherical linear interpolation between two unit quaternions."""
    cos_theta = quat_dot(q0, q1)
    if cos_theta < 0.0:  # take the short way round
        q1 = quat_negate(q1)
        cos_theta = -cos_theta
    cos_theta = max(-1.0, min(1.0, cos_theta))
    if cos_theta > 0.9995:  # nearly identical: linear interpolation is safe
        result = quat_add(quat_scale(q0, 1.0 - t), quat_scale(q1, t))
    else:
        theta = math.acos(cos_theta)
        sin_theta = math.sin(theta)
        coeff0 = math.sin((1.0 - t) * theta) / sin_theta
        coeff1 = math.sin(t * theta) / sin_theta
        result = quat_add(quat_scale(q0, coeff0), quat_scale(q1, coeff1))
    n = math.sqrt(sum(c * c for c in result))
    return tuple(c / n for c in result)


def quat_to_axis_angle(q):
    w, x, y, z = q
    w = max(-1.0, min(1.0, w))
    angle = 2.0 * math.degrees(math.acos(w))
    s = math.sqrt(max(0.0, 1.0 - w * w))
    if s < 1e-8:
        return (0.0, 0.0, 1.0), angle
    return (x / s, y / s, z / s), angle


def euler_xyz_to_matrix(pitch_deg, yaw_deg, roll_deg):
    """Intrinsic X (pitch) -> Y (yaw) -> Z (roll), a common engine order."""
    p, y, r = (math.radians(a) for a in (pitch_deg, yaw_deg, roll_deg))
    cx, sx = math.cos(p), math.sin(p)
    cy, sy = math.cos(y), math.sin(y)
    cz, sz = math.cos(r), math.sin(r)
    rx = [[1, 0, 0], [0, cx, -sx], [0, sx, cx]]
    ry = [[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]
    rz = [[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]

    def matmul(a, b):
        return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]

    return matmul(matmul(rz, ry), rx)


def euler_xzy_to_matrix(pitch_deg, yaw_deg, roll_deg):
    """Alternative Euler composition: intrinsic Y (yaw) -> Z (roll) -> X (pitch),
    i.e. matrix = Rx(pitch) @ Rz(roll) @ Ry(yaw). Here the middle axis is Z (roll),
    not Y (yaw)."""
    p, y, r = (math.radians(a) for a in (pitch_deg, yaw_deg, roll_deg))
    cx, sx = math.cos(p), math.sin(p)
    cy, sy = math.cos(y), math.sin(y)
    cz, sz = math.cos(r), math.sin(r)
    rx = [[1, 0, 0], [0, cx, -sx], [0, sx, cx]]
    ry = [[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]
    rz = [[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]

    def matmul(a, b):
        return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]

    return matmul(matmul(rx, rz), ry)


def _max_mat_diff(a, b):
    return max(abs(a[i][j] - b[i][j]) for i in range(3) for j in range(3))


def running_example_slerp():
    """Module 4 running example: slerp 40% from identity to a 90 deg yaw
    (about +Y) quaternion."""
    identity = (1.0, 0.0, 0.0, 0.0)
    yaw90 = quat_from_axis_angle((0, 1, 0), 90.0)
    return slerp(identity, yaw90, 0.4)


def gimbal_lock_demo():
    """This engine applies intrinsic X(pitch) then Y(yaw) then Z(roll)
    (matrix = Rz(roll) @ Ry(yaw) @ Rx(pitch)) -- for that order, the *middle*
    axis (yaw) is the one that locks: at yaw = +90 deg, the pitch and roll
    axes both end up rotating the model about the same world axis, so only
    their *difference* (pitch - roll) is observable, not each independently.
    We show this by picking three (pitch, roll) pairs that all keep
    pitch - roll = 10 deg fixed while yaw = 90 deg, and confirming the
    resulting matrices are identical even though pitch and roll each change.
    """
    m1 = euler_xyz_to_matrix(20.0, 90.0, 10.0)   # pitch=20, roll=10 -> diff=10
    m2 = euler_xyz_to_matrix(15.0, 90.0, 5.0)    # pitch=15, roll=5  -> diff=10
    m3 = euler_xyz_to_matrix(10.0, 90.0, 0.0)    # pitch=10, roll=0  -> diff=10
    max_diff_12 = _max_mat_diff(m1, m2)
    max_diff_13 = _max_mat_diff(m1, m3)
    return max_diff_12, max_diff_13


def alternative_euler_gimbal_lock_demo():
    """Lab 2: compare RzRyRx against alternative order RxRzRy.
    For Rx(pitch) @ Rz(roll) @ Ry(yaw), the middle axis is Z (roll), not Y (yaw):
      - At roll = 90 deg with pitch - yaw = 10 deg fixed: RxRzRy locks (~0 diff),
        while RzRyRx does not (> 0).
      - At yaw = 90 deg with pitch - roll = 10 deg fixed: RzRyRx locks (~0 diff),
        while RxRzRy does not (> 0) -- proving RxRzRy's locking axis is roll, not yaw.
    """
    # Test 1: roll = 90 deg, pitch - yaw = 10 deg
    xzy_r1 = euler_xzy_to_matrix(20.0, 10.0, 90.0)
    xzy_r2 = euler_xzy_to_matrix(15.0, 5.0, 90.0)
    xzy_r3 = euler_xzy_to_matrix(10.0, 0.0, 90.0)
    xyz_r1 = euler_xyz_to_matrix(20.0, 10.0, 90.0)
    xyz_r2 = euler_xyz_to_matrix(15.0, 5.0, 90.0)

    # Test 2: yaw = 90 deg, pitch - roll = 10 deg
    xzy_y1 = euler_xzy_to_matrix(20.0, 90.0, 10.0)
    xzy_y2 = euler_xzy_to_matrix(15.0, 90.0, 5.0)

    return {
        "xzy_at_roll90_12": _max_mat_diff(xzy_r1, xzy_r2),
        "xzy_at_roll90_13": _max_mat_diff(xzy_r1, xzy_r3),
        "xyz_at_roll90_12": _max_mat_diff(xyz_r1, xyz_r2),
        "xzy_at_yaw90_12": _max_mat_diff(xzy_y1, xzy_y2),
    }


if __name__ == "__main__":
    q = running_example_slerp()
    print(f"slerp(identity, yaw90, t=0.4) = ({q[0]:.4f}, {q[1]:.4f}, {q[2]:.4f}, {q[3]:.4f})")
    axis, angle = quat_to_axis_angle(q)
    print(f"  -> axis {tuple(round(c,3) for c in axis)}, angle {angle:.2f} deg (expect 36.00 deg = 0.4 x 90)")

    d12, d13 = gimbal_lock_demo()
    print(f"gimbal lock: max|M(20,90,10) - M(15,90,5)| = {d12:.2e}")
    print(f"gimbal lock: max|M(20,90,10) - M(10,90,0)| = {d13:.2e}")
    print("  -> both ~0: at yaw=90, only (pitch-roll) matters -- one DOF is lost")

    alt = alternative_euler_gimbal_lock_demo()
    print("\n-- Lab 2 alternative Euler order Rx(pitch) @ Rz(roll) @ Ry(yaw) --")
    print(f"RxRzRy at roll=90 (pitch-yaw=10): max|M(20,10,90)-M(15,5,90)| = {alt['xzy_at_roll90_12']:.2e}")
    print(f"RxRzRy at roll=90 (pitch-yaw=10): max|M(20,10,90)-M(10,0,90)| = {alt['xzy_at_roll90_13']:.2e}")
    print(f"RzRyRx at roll=90 (same angles):  max|M(20,10,90)-M(15,5,90)| = {alt['xyz_at_roll90_12']:.4f} (not locked)")
    print(f"RxRzRy at yaw=90  (pitch-roll=10):max|M(20,90,10)-M(15,90,5)|= {alt['xzy_at_yaw90_12']:.4f} (not locked -- locking axis is roll, not yaw)")
