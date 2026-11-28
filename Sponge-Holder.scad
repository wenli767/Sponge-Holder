// Kitchen sponge holder. All lengths are in millimeters.
// Edit the controls in the Customizer panel, then render with F6.

// Set all four values for each group, including any slots currently hidden.
/* [Slots] */
// Number of active slots, starting from the left.
slot_count = 4; // [1:1:8]
// Inside widths for slots 1 through 4: sponge, sponge, Scrub Daddy, Dawn Powerwash.
slot_widths_1_to_4 = [29, 29, 50, 69];
// Inside widths for slots 5 through 8.
slot_widths_5_to_8 = [35, 35, 35, 35];
// Back wall heights above the floor for slots 1 through 4.
slot_heights_1_to_4 = [42, 42, 54, 58];
// Back wall heights above the floor for slots 5 through 8.
slot_heights_5_to_8 = [46, 46, 46, 46];
// Add two level rails in slot 4 to support the upright spray bottle.
bottle_support_rails = true;

/* [Tray] */
// Front-to-back depth, excluding the spout.
tray_depth = 136;
// Thickness of exterior walls and dividers.
wall_thickness = 3; // [2:0.1:6]
// Top-view radius for the tray and spout. Spout rounding is limited by the nearby walls.
corner_radius = 7; // [0:0.1:20]
// Controls the rounded shoulders on the ends of the side walls and dividers.
top_corner_radius = 10; // [0:0.5:25]

/* [Floor] */
// Rear-to-front floor angle in degrees. 0 makes the slot floors level.
floor_tilt_degrees = 2; // [0:0.1:10]
// Minimum solid thickness at the spout tip. The floor gets thicker uphill.
bottom_thickness = 2; // [1.2:0.1:12]

/* [Drain spout] */
// Slide the outlet along the front edge: 0 = far left, 50 = center, 100 = far right.
spout_position = 50; // [0:1:100]
// Inside width of the outlet.
spout_width = 18;
// Distance the outlet projects forward from the tray.
spout_length = 30;
// Downward angle of the last section, measured from horizontal. 0 gives a straight spout.
spout_tip_angle_degrees = 25; // [0:1:70]
// Horizontal distance from the bend to the outlet. The total forward reach stays set above.
spout_tip_length = 12; // [0:0.5:40]

/* [Wall cutouts] */
// Shape of the through-holes on the rear, sides and dividers.
cutout_shape = "hexagon"; // [hexagon, diamond, circle, none]
// Radius from the center of a hole to its outermost point.
cutout_radius = 7; // [2:0.1:12]
// Minimum material between neighboring holes, measured edge to edge.
cutout_spacing = 3.9; // [1.2:0.1:12]

/* [Hidden] */
$fn = 64;

function clamp(value, low, high) = min(high, max(low, value));

slots = clamp(round(slot_count), 1, 8);
depth = max(55, tray_depth);
wall = clamp(wall_thickness, 2, 6);
widths = [for (value = concat(slot_widths_1_to_4, slot_widths_5_to_8)) max(16, value)];
heights = [for (value = concat(slot_heights_1_to_4, slot_heights_5_to_8)) max(18, value)];

function slot_start(i) = i == 0 ? wall : slot_start(i - 1) + widths[i - 1] + wall;
function slot_end(i) = slot_start(i) + widths[i];

width = slot_start(slots);
radius = corner_radius <= 0 ? 0 : clamp(corner_radius, 0.3, min(20, width / 4, depth / 4));
inside_radius = radius == 0 ? 0 : max(0.15, radius - wall);

outlet_margin = max(radius + 1, wall + 2);
outlet_width = clamp(spout_width, 5, width - 2 * outlet_margin - 2);
outlet_length = max(5, spout_length);
outlet_left = outlet_margin
    + (width - 2 * outlet_margin - outlet_width) * clamp(spout_position, 0, 100) / 100;
outlet_right = outlet_left + outlet_width;
tip_angle = clamp(spout_tip_angle_degrees, 0, 70);
tip_run = tip_angle == 0 ? 0 : clamp(spout_tip_length, 0, outlet_length - min(5, outlet_length / 2));

hole_radius = clamp(cutout_radius, 2, 12);
hole_sides = cutout_shape == "hexagon" ? 6 : cutout_shape == "diamond" ? 4 : $fn;

hole_z_radius = cutout_shape == "hexagon" ? sqrt(3) / 2 * hole_radius : hole_radius;
hole_gap = max(1.2, cutout_spacing);
row_pitch = 2 * hole_z_radius + hole_gap;
column_pitch = sqrt(3) / 2 * row_pitch;
hole_border = max(2.5, wall);

eps = 0.02;
base = max(1.2, bottom_thickness);
channel_end = wall + 13;
floor_start = channel_end - 0.35;
floor_front = base + 3.8;
floor_back = floor_front + (depth - floor_start) * tan(clamp(floor_tilt_degrees, 0, 10));
front_lip = base + 13;
floor_profile = [[floor_start, floor_front], [depth, floor_back]];
corner_band = max(wall, radius) + eps;
top_round = clamp(top_corner_radius, 0, 25);
divider_edge_round = min(top_round, wall / 2 - eps);

function mix(a, b, t) = a + (b - a) * t;
function eased(t) = t * t * (3 - 2 * t);

// Height profiles are piecewise linear with sampled eased transitions.
function blend(start, end, low, high) = [
    for (step = [0 : 12])
        let(t = step / 12)
        [mix(start, end, t), mix(low, high, eased(t))]
];

function profile_at(profile, u, i = 1) =
    u <= profile[0][0] ? profile[0][1] :
    i >= len(profile) ? profile[len(profile) - 1][1] :
    u <= profile[i][0] ?
        mix(profile[i - 1][1], profile[i][1],
            (u - profile[i - 1][0]) / (profile[i][0] - profile[i - 1][0])) :
        profile_at(profile, u, i + 1);

function profile_low(profile, u0, u1) = min(concat(
    [profile_at(profile, u0), profile_at(profile, u1)],
    [for (p = profile) if (p[0] > u0 && p[0] < u1) p[1]]
));

rear_profile = concat(
    [[0, floor_back + heights[0]]],
    [
        for (i = [0 : slots - 1])
            if (i < slots - 1 && heights[i] != heights[i + 1])
                let(
                    seam = slot_end(i) + wall / 2,
                    start = max(corner_band, seam - min(15, 0.35 * widths[i])),
                    end = min(width - corner_band, seam + min(15, 0.35 * widths[i + 1]))
                )
                each blend(start, end, floor_back + heights[i], floor_back + heights[i + 1])
    ],
    [[width, floor_back + heights[slots - 1]]]
);

function side_profile(i) =
    let(
        top = floor_back + heights[i],
        start = channel_end - min(4, top_round / 2),
        end = channel_end + min(3.2 * top_round, (depth - channel_end) / 2)
    )
    top_round == 0 ?
        [[0, front_lip], [channel_end, front_lip], [channel_end, top], [depth, top]] :
        concat([[0, front_lip]], blend(start, end, front_lip, top), [[depth, top]]);

// An elliptical shoulder begins tangent to the vertical end and flattens at the rim.
function rounded_shoulder(front, top, run, drop) = [
    for (step = [0 : 16])
        let(angle = 90 * step / 16)
        [front + run * (1 - cos(angle)), top - drop * (1 - sin(angle))]
];

function divider_profile(i) =
    let(
        top = profile_low(rear_profile, slot_end(i), slot_start(i + 1)) - 0.6,
        run = min(2.6 * top_round, (depth - channel_end) / 2),
        drop = min(2.4 * top_round, top - floor_front - 4),
        shoulder = top_round == 0 ? [[channel_end, top]] :
            rounded_shoulder(channel_end, top, run, drop)
    )
    concat(shoulder, [[depth - wall + 0.5, top]]);

module rounded_rectangle(length, breadth, r) {
    if (r == 0) {
        square([length, breadth]);
    } else {
        hull()
            for (x = [r, length - r], y = [r, breadth - r])
                translate([x, y]) circle(r);
    }
}

module outer_footprint() {
    rounded_rectangle(width, depth, radius);
}

module extrude_along_x(x0, x1) {
    translate([x0, 0, 0])
        rotate([90, 0, 90])
            linear_extrude(height = x1 - x0, convexity = 6)
                children();
}

module solid_profile(profile) {
    polygon(concat(
        [[profile[0][0], 0], [profile[len(profile) - 1][0], 0]],
        [for (i = [len(profile) - 1 : -1 : 0]) profile[i]]
    ));
}

// A sloped-top solid with its floor on Z=0 and its grade along Y.
module ramp(x0, x1, y0, y1, h0, h1) {
    extrude_along_x(x0, x1) solid_profile([[y0, h0], [y1, h1]]);
}

module tray_floor() {
    intersection() {
        linear_extrude(height = floor_back) outer_footprint();
        union() {
            ramp(0, width, floor_start, depth, floor_front, floor_back);
            ramp(0, width, 0, channel_end, base + 0.8, base + 1.2);

            // The collector falls from each side toward the drain opening.
            rotate([0, 0, -90])
                ramp(-channel_end, 0, 0, outlet_left, base + 2.6, base + 0.8);
            translate([outlet_right, 0, 0])
                rotate([0, 0, -90])
                    ramp(-channel_end, 0, 0, width - outlet_right, base + 0.8, base + 2.6);
        }
    }
}

module tray_walls() {
    stock_height = floor_back + max([for (i = [0 : slots - 1]) heights[i]]);
    difference() {
        intersection() {
            linear_extrude(height = stock_height, convexity = 4)
                difference() {
                    outer_footprint();
                    translate([wall, wall])
                        rounded_rectangle(width - 2 * wall, depth - 2 * wall, inside_radius);
                }
            union() {
                cube([width, depth, front_lip]);
                extrude_along_x(0, corner_band) solid_profile(side_profile(0));
                extrude_along_x(width - corner_band, width)
                    solid_profile(side_profile(slots - 1));
                translate([0, depth, 0])
                    rotate([90, 0, 0])
                        linear_extrude(height = corner_band)
                            solid_profile(rear_profile);
            }
        }
        translate([outlet_left, -eps, -eps])
            cube([outlet_width, wall + 2 * eps, front_lip + 2 * eps]);
    }
}

module divider_wall(i) {
    left = slot_end(i);
    right = slot_start(i + 1);
    profile = divider_profile(i);

    if (divider_edge_round <= eps) {
        extrude_along_x(left, right) solid_profile(profile);
    } else {
        // The divider outline is convex, so the hull follows the shoulder and rounds its rim.
        hull()
            for (side = [0, 1], step = [0 : 6]) {
                angle = 90 * step / 6;
                inset = divider_edge_round * (1 - cos(angle));
                drop = divider_edge_round * (1 - sin(angle));
                x = side == 0 ? left + inset : right - inset - eps;
                extrude_along_x(x, x + eps)
                    solid_profile([for (p = profile) [p[0], p[1] - drop]]);
            }
    }
}

module dividers() {
    for (i = [0 : slots - 1])
        if (i < slots - 1)
            divider_wall(i);
}

// The rails and floor share the same bend and meet the collector at the tray front.
module spout_profile(rail, overlap) {
    bend_y = tip_run - outlet_length;
    bend_top = base + 0.8 * tip_run / outlet_length;
    back_top = rail ? base + 6.5 : base + 0.8 + 0.8 * overlap / outlet_length;
    rail_rise = rail ? back_top - bend_top : 0;

    if (tip_run == 0) {
        solid_profile([[-outlet_length, base + rail_rise], [overlap, back_top]]);
    } else {
        tip_top = bend_top - tip_run * tan(tip_angle);
        // Hold the specified thickness perpendicular to the inclined outlet floor.
        tip_wall_depth = base / cos(tip_angle);
        bend_bottom = min(0, bend_top - tip_wall_depth);
        polygon([
            [-outlet_length, tip_top - tip_wall_depth],
            [bend_y, bend_bottom],
            [bend_y / 2, 0],
            [overlap, 0],
            [overlap, back_top],
            [bend_y, bend_top + rail_rise],
            [-outlet_length, tip_top + rail_rise]
        ]);
    }
}

module spout_shoulder(edge, amount, side) {
    if (amount > eps)
        translate([edge, 0, 0])
            scale([side, 1, 1])
                linear_extrude(height = base + 6.5)
                    difference() {
                        translate([-amount, -amount])
                            square([amount + eps, amount + eps]);
                        translate([-amount, -amount]) circle(amount);
                    }
}

module drain_spout() {
    overlap = wall + 0.5;
    left = outlet_left - wall;
    right = outlet_right + wall;
    // Round the outer corners while leaving a solid rail at each side of the outlet.
    mouth_round = min(radius, wall - max(0.8, wall / 4), outlet_length / 3);

    intersection() {
        union() {
            extrude_along_x(left, right) spout_profile(false, overlap);
            for (x = [left, outlet_right - 0.03])
                extrude_along_x(x, x + wall + 0.03)
                    spout_profile(true, overlap);
        }
        clip_bottom = -outlet_length * tan(tip_angle) - base / cos(tip_angle);
        translate([left, -outlet_length, clip_bottom])
            linear_extrude(height = base + 7 - clip_bottom)
                rounded_rectangle(right - left, outlet_length + overlap, mouth_round);
    }

    // Blend the straight part of the spout into the front face of the tray.
    straight = outlet_length - tip_run;
    spout_shoulder(left, min(radius, straight, left - radius), 1);
    spout_shoulder(right, min(radius, straight, width - radius - right), -1);
}

module bottle_rails() {
    if (bottle_support_rails && slots >= 4)
        for (fraction = [0.22, 0.78])
            translate([slot_start(3) + fraction * widths[3] - 2.5, channel_end + 1, 0])
                cube([5, depth - channel_end - wall - 3, floor_back + 0.8]);
}

// Keep whole holes inside each panel and clear of the sloped floor and rim.
module cutout_pattern(start, end, roof, panel_floor) {
    margin = hole_radius + hole_border;
    columns = 1 + floor((end - start - 2 * margin) / column_pitch);
    if (columns > 0)
        for (column = [0 : columns - 1]) {
            u = (start + end) / 2 + (column - (columns - 1) / 2) * column_pitch;
            clearance = hole_z_radius + hole_border;
            bottom = profile_at(panel_floor, u + hole_radius) + clearance;
            top = profile_low(roof, u - hole_radius, u + hole_radius) - clearance;
            phase = floor_back + clearance + (column % 2) * row_pitch / 2;
            first = ceil((bottom - phase - eps) / row_pitch);
            last = floor((top - phase + eps) / row_pitch);
            if (first <= last)
                for (row = [first : last])
                    translate([u, phase + row * row_pitch])
                        circle(r = hole_radius, $fn = hole_sides);
        }
}

module wall_cutouts() {
    rear_floor = [[0, floor_back], [width, floor_back]];
    for (i = [0 : slots - 1]) {
        left = i == 0 ? max(wall, radius) : slot_start(i);
        right = i == slots - 1 ? width - max(wall, radius) : slot_end(i);
        translate([0, depth + eps, 0])
            rotate([90, 0, 0])
                linear_extrude(height = wall + 2 * eps)
                    cutout_pattern(left, right, rear_profile, rear_floor);

        if (i < slots - 1)
            extrude_along_x(slot_end(i) - eps, slot_start(i + 1) + eps)
                cutout_pattern(channel_end, depth - wall,
                    [for (p = divider_profile(i)) [p[0], p[1] - divider_edge_round]],
                    floor_profile);
    }

    for (side = [0, 1]) {
        x = side == 0 ? -eps : width - wall - eps;
        extrude_along_x(x, x + wall + 2 * eps)
            cutout_pattern(max(wall, radius), depth - max(wall, radius),
                side_profile(side == 0 ? 0 : slots - 1), floor_profile);
    }
}

difference() {
    union() {
        tray_floor();
        tray_walls();
        dividers();
        drain_spout();
        bottle_rails();
    }
    if (cutout_shape != "none")
        wall_cutouts();
}
