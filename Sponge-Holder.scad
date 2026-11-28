// Kitchen sponge holder. All lengths are in millimeters.
// Edit the controls in the Customizer panel, then render with F6.

// Set all four values for each group, including any slots currently hidden.
/* [Slots] */
// Number of active slots, starting from the left.
slot_count = 4; // [1:1:8]
// Inside widths for slots 1 through 4, from left to right.
slot_widths_1_to_4 = [65, 45, 25, 25];
// Inside widths for slots 5 through 8.
slot_widths_5_to_8 = [35, 35, 35, 35];
// Back wall heights above the floor for slots 1 through 4.
slot_heights_1_to_4 = [70, 40, 40, 40];
// Back wall heights above the floor for slots 5 through 8.
slot_heights_5_to_8 = [46, 46, 46, 46];
// Add two level support rails in slot 4.
bottle_support_rails = false;

/* [Tray] */
// Front-to-back depth, excluding the spout.
tray_depth = 100;
// Thickness of exterior walls and dividers.
wall_thickness = 2; // [2:0.1:6]
// Top-view radius for the tray and spout. Spout rounding is limited by the nearby walls.
corner_radius = 15; // [0:0.1:20]
// Controls the rounded shoulders on the ends of the side walls and dividers.
top_corner_radius = 10; // [0:0.5:25]

/* [Floor] */
// Rear-to-front floor angle in degrees. 0 makes the slot floors level.
floor_tilt_degrees = 4; // [0:0.1:10]
// Minimum solid thickness at the spout tip. The floor gets thicker uphill.
bottom_thickness = 1; // [1:0.1:12]
// Height of the low drainage ribs. Set to 0 to omit the ribs.
drainage_rib_height = 1.2; // [0:0.1:3]

/* [Drain spout] */
// Slide the outlet along the front edge: 0 = far left, 50 = center, 100 = far right.
spout_position = 20; // [0:1:100]
// Inside width of the outlet.
spout_width = 20;
// Distance the outlet projects forward from the tray.
spout_length = 10;
// Downward angle of the last section, measured from horizontal. 0 gives a straight spout.
spout_tip_angle_degrees = 35; // [0:1:70]
// Horizontal distance from the bend to the outlet. The rim transition limits the maximum.
spout_tip_length = 5;

/* [Wall cutouts] */
// Shape of the through-holes on the rear, sides and dividers.
cutout_shape = "hexagon"; // [hexagon, diamond, circle, none]
// Radius from the center of a hole to its outermost point.
cutout_radius = 4.5; // [2:0.1:12]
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
max_tip_run = outlet_length - min(wall, outlet_length / 2);
tip_run = tip_angle == 0 ? 0 : clamp(spout_tip_length, 0, max_tip_run);
spout_overlap = wall + 0.5;
mouth_round = min(radius, wall - max(0.8, wall / 4), outlet_length / 3);

hole_radius = clamp(cutout_radius, 2, 12);
hole_sides = cutout_shape == "hexagon" ? 6 : cutout_shape == "diamond" ? 4 : $fn;

hole_z_radius = cutout_shape == "hexagon" ? sqrt(3) / 2 * hole_radius : hole_radius;
hole_gap = max(1.2, cutout_spacing);
row_pitch = 2 * hole_z_radius + hole_gap;
column_pitch = sqrt(3) / 2 * row_pitch;
hole_border = max(2.5, wall);

eps = 0.02;
base = max(1, bottom_thickness);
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

function wall_profile(top, back) =
    let(
        start = channel_end - min(4, top_round / 2),
        end = channel_end + min(3.2 * top_round, (depth - channel_end) / 2)
    )
    top_round == 0 ?
        [[0, front_lip], [channel_end, front_lip], [channel_end, top], [back, top]] :
        concat([[0, front_lip]], blend(start, end, front_lip, top), [[back, top]]);

function side_profile(i) = wall_profile(floor_back + heights[i], depth);

function divider_profile(i) =
    let(
        top = profile_low(rear_profile, slot_end(i), slot_start(i + 1)) - 0.6,
        back = depth - wall + 0.5,
        profile = wall_profile(top, back)
    )
    top_round == 0 ? [[channel_end, top], [back, top]] :
        concat([[channel_end, profile_at(profile, channel_end)]],
            [for (p = profile) if (p[0] > channel_end) p]);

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
        left = spout_join_x(outlet_left, 1, left_junction);
        right = spout_join_x(outlet_right, -1, right_junction);
        translate([left, -eps, -eps])
            cube([right - left, wall + 2 * eps, front_lip + 2 * eps]);
    }
}

function rim_points(left, right) = [
    for (side = [0, 1], step = [0 : 6])
        let(
            angle = 90 * (side == 0 ? step : 6 - step) / 6,
            inset = divider_edge_round * (1 - cos(angle)),
            drop = divider_edge_round * (1 - sin(angle))
        )
        [side == 0 ? left + inset : right - inset, drop]
];

module divider_wall(i) {
    left = slot_end(i);
    right = slot_start(i + 1);
    profile = divider_profile(i);

    if (divider_edge_round <= eps) {
        extrude_along_x(left, right) solid_profile(profile);
    } else {
        // Join the rounded rim sections station by station to retain the S-shaped wall.
        rim = rim_points(left, right);
        x_end = len(rim) - 1;
        y_end = len(profile) - 1;
        vertex = function(x, y, roof = 0) 2 * (x * len(profile) + y) + roof;
        quads = concat(
            [for (x = [0 : x_end - 1], y = [0 : y_end - 1]) each [
                [vertex(x, y), vertex(x + 1, y), vertex(x + 1, y + 1), vertex(x, y + 1)],
                [vertex(x, y, 1), vertex(x, y + 1, 1),
                    vertex(x + 1, y + 1, 1), vertex(x + 1, y, 1)]
            ]],
            [for (x = [0 : x_end - 1]) each [
                [vertex(x, 0), vertex(x, 0, 1), vertex(x + 1, 0, 1), vertex(x + 1, 0)],
                [vertex(x, y_end), vertex(x + 1, y_end),
                    vertex(x + 1, y_end, 1), vertex(x, y_end, 1)]
            ]],
            [for (y = [0 : y_end - 1]) each [
                [vertex(0, y), vertex(0, y + 1), vertex(0, y + 1, 1), vertex(0, y, 1)],
                [vertex(x_end, y), vertex(x_end, y, 1),
                    vertex(x_end, y + 1, 1), vertex(x_end, y + 1)]
            ]]
        );
        polyhedron(
            points = [for (r = rim, p = profile)
                each [[r[0], p[0], 0], [r[0], p[0], p[1] - r[1]]]],
            faces = [for (q = quads) each [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]],
            convexity = 4
        );
    }
}

module dividers() {
    for (i = [0 : slots - 1])
        if (i < slots - 1)
            divider_wall(i);
}

// Keep the shoulder behind the tip bend and within the straight part of the front rim.
function junction_radius(space) =
    let(run = min(outlet_length - tip_run, outlet_length - mouth_round - eps))
    radius == 0 ? 0 : max(0, min(wall + 2 * radius, wall + run, space));

left_junction = junction_radius(outlet_left - radius);
right_junction = junction_radius(width - radius - outlet_right);

function spout_join_x(edge, direction, reach) =
    edge - direction * (reach > wall + eps ? reach : wall);

// The inner and outer arcs share a center, keeping the wall thickness around the turn.
function spout_arc(edge, direction, reach, inset, angle) =
    [edge - direction * (reach - (reach - inset) * cos(angle)),
        wall - reach + (reach - inset) * sin(angle)];

function spout_edge(edge, direction, reach, inset) =
    let(start = [edge - direction * inset, -outlet_length])
    reach <= wall + eps ?
        [start, [start[0], spout_overlap]] :
        concat([start],
            [for (step = [0 : 24]) spout_arc(edge, direction, reach, inset, 90 * step / 24)],
            [[spout_join_x(edge, direction, reach), spout_overlap]]);

module spout_mouth_mask() {
    translate([outlet_left - wall, -outlet_length])
        rounded_rectangle(outlet_width + 2 * wall, outlet_length + spout_overlap, mouth_round);
    translate([0, -outlet_length + mouth_round])
        square([width, outlet_length + spout_overlap]);
}

module spout_footprint() {
    // The floor overlaps the rails without sharing their outer faces.
    left = spout_edge(outlet_left, 1, left_junction, wall - eps);
    right = spout_edge(outlet_right, -1, right_junction, wall - eps);
    polygon(concat(left, [for (i = [len(right) - 1 : -1 : 0]) right[i]]));
}

function spout_floor_top() =
    let(
        bend_y = tip_run - outlet_length,
        bend_z = base + 0.8 * tip_run / outlet_length,
        tip_z = bend_z - tip_run * tan(tip_angle),
        back_z = base + 0.8 + 0.8 * spout_overlap / outlet_length
    )
    tip_run == 0 ? [[-outlet_length, base], [spout_overlap, back_z]] :
        [[-outlet_length, tip_z], [bend_y, bend_z], [spout_overlap, back_z]];

function spout_floor_bottom() =
    let(
        top = spout_floor_top(),
        bend_y = tip_run - outlet_length,
        tip_thickness = base / cos(tip_angle)
    )
    tip_run == 0 ? [[-outlet_length, 0], [spout_overlap, 0]] :
        [[-outlet_length, top[0][1] - tip_thickness], [bend_y, min(0, top[1][1] - tip_thickness)],
            [bend_y / 2, 0], [spout_overlap, 0]];

module spout_floor_profile() {
    top = spout_floor_top();
    polygon(concat(spout_floor_bottom(), [for (i = [len(top) - 1 : -1 : 0]) top[i]]));
}

function straight_rail_section(edge, direction, y, z) =
    [[edge - direction * wall, y], [edge, y], z];

function spout_rail_sections(edge, direction, reach) =
    let(
        rounded = reach > wall + eps,
        straight = outlet_length - tip_run,
        bend_y = -straight,
        // Limit the drop on a short spout so the shoulders don't form upright steps.
        hinge_z = front_lip - min(6.5, 0.8 * straight),
        tip_z = hinge_z - tip_run * tan(tip_angle),
        approach = rounded ? straight - (reach - wall) : straight,
        arc_length = rounded ? (reach - wall / 2) * PI / 2 : 0,
        path_length = approach + arc_length
    )
    concat(
        [straight_rail_section(edge, direction, -outlet_length, tip_z)],
        tip_run == 0 ? [] : [straight_rail_section(edge, direction, bend_y, hinge_z)],
        approach <= eps ? [] : [
            for (step = [1 : 12])
                let(travel = approach * step / 12)
                straight_rail_section(edge, direction, bend_y + travel,
                    mix(hinge_z, front_lip, eased(travel / path_length)))
        ],
        rounded ? concat(
            [for (step = [1 : 24])
                let(
                    t = step / 24,
                    angle = 90 * t,
                    z = mix(hinge_z, front_lip, eased((approach + arc_length * t) / path_length))
                )
                [spout_arc(edge, direction, reach, wall, angle),
                    spout_arc(edge, direction, reach, 0, angle), z]],
            let(x = spout_join_x(edge, direction, reach) - direction * eps)
                [[[x, 0], [x, wall], front_lip]]
        ) : [straight_rail_section(edge, direction, wall, front_lip)]
    );

module spout_rail(edge, direction, reach) {
    sections = spout_rail_sections(edge, direction, reach);
    underside = spout_floor_bottom();
    last = 4 * (len(sections) - 1);
    points = [for (section = sections)
        let(
            a = section[direction == 1 ? 0 : 1],
            b = section[direction == 1 ? 1 : 0],
            z = section[2]
        )
        each [[a[0], a[1], profile_at(underside, a[1])],
            [b[0], b[1], profile_at(underside, b[1])],
            [b[0], b[1], z], [a[0], a[1], z]]];
    quads = concat(
        [[3, 2, 1, 0], [last, last + 1, last + 2, last + 3]],
        [for (i = [0 : len(sections) - 2], j = [0 : 3])
            let(a = 4 * i + j, b = 4 * i + (j + 1) % 4)
            [a, b, b + 4, a + 4]]
    );
    polyhedron(points = points,
        faces = [for (q = quads) each [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]],
        convexity = 6);
}

module drain_spout() {
    lower = -outlet_length * tan(tip_angle) - base / cos(tip_angle) - eps;
    intersection() {
        translate([0, 0, lower])
            linear_extrude(height = front_lip - lower)
                spout_mouth_mask();
        union() {
            intersection() {
                translate([0, 0, lower])
                    linear_extrude(height = front_lip - lower)
                        spout_footprint();
                extrude_along_x(0, width) spout_floor_profile();
            }
            spout_rail(outlet_left, 1, left_junction);
            spout_rail(outlet_right, -1, right_junction);
        }
    }
}

module drainage_rib(x, rise) {
    rib_radius = 1.2;
    front = channel_end + 5;
    back = depth - wall - 5;
    taper = 4;
    profile = [
        [front, profile_at(floor_profile, front)],
        [front + taper, profile_at(floor_profile, front + taper) + rise],
        [back - taper, profile_at(floor_profile, back - taper) + rise],
        [back, profile_at(floor_profile, back)]
    ];

    intersection() {
        linear_extrude(height = floor_back + rise)
            hull()
                for (y = [front + rib_radius, back - rib_radius])
                    translate([x, y]) circle(rib_radius, $fn = 20);
        extrude_along_x(x - rib_radius, x + rib_radius) solid_profile(profile);
    }
}

module drainage_ribs() {
    rise = clamp(drainage_rib_height, 0, 3);
    if (rise > 0)
        for (i = [0 : slots - 1])
            if (i != 3 || !bottle_support_rails)
                let(positions = widths[i] >= 55 ? [0.22, 0.5, 0.78] : [0.28, 0.72])
                    for (fraction = positions)
                        drainage_rib(slot_start(i) + fraction * widths[i], rise);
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

if (tip_angle > 0 && spout_tip_length > max_tip_run)
    echo(str("Spout tip length limited to ", max_tip_run, " mm to leave room for the rim transition."));

difference() {
    union() {
        tray_floor();
        tray_walls();
        dividers();
        drain_spout();
        drainage_ribs();
        bottle_rails();
    }
    if (cutout_shape != "none")
        wall_cutouts();
}
