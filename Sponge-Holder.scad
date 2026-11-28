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
// Top-view radius of the tray corners. Set to 0 for square corners.
corner_radius = 7; // [0:0.1:20]

/* [Drain spout] */
// Slide the outlet along the front edge: 0 = far left, 50 = center, 100 = far right.
spout_position = 50; // [0:1:100]
// Inside width of the outlet.
spout_width = 18;
// Distance the outlet projects forward from the tray.
spout_length = 30;

/* [Wall cutouts] */
// Shape of the through-holes on the back and side walls.
cutout_shape = "hexagon"; // [hexagon, diamond, circle, none]
// Radius from the center of a hole to its outermost point.
cutout_radius = 5; // [2:0.1:12]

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

hole_radius = clamp(cutout_radius, 2, 12);
hole_sides = cutout_shape == "hexagon" ? 6 : cutout_shape == "diamond" ? 4 : $fn;

channel_end = wall + 13;
floor_front = 5.8;
floor_back = 10;
front_lip = 15;
stock_height = floor_back + max([for (i = [0 : slots - 1]) heights[i]]);
eps = 0.02;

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

// A sloped-top solid with its floor on Z=0 and its grade along Y.
module ramp(x0, x1, y0, y1, h0, h1) {
    translate([x0, 0, 0])
        rotate([90, 0, 90])
            linear_extrude(height = x1 - x0, convexity = 2)
                polygon([[y0, 0], [y1, 0], [y1, h1], [y0, h0]]);
}

module tray_floor() {
    intersection() {
        linear_extrude(height = floor_back) outer_footprint();
        union() {
            ramp(0, width, channel_end - 0.35, depth, floor_front, floor_back);
            ramp(0, width, 0, channel_end, 2.8, 3.2);

            // The collector falls from each side toward the drain opening.
            rotate([0, 0, -90])
                ramp(-channel_end, 0, 0, outlet_left, 4.6, 2.8);
            translate([outlet_right, 0, 0])
                rotate([0, 0, -90])
                    ramp(-channel_end, 0, 0, width - outlet_right, 2.8, 4.6);
        }
    }
}

module tray_walls() {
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
                for (i = [0 : slots - 1]) {
                    left = i == 0 ? 0 : slot_start(i) - wall / 2;
                    right = i == slots - 1 ? width : slot_end(i) + wall / 2;
                    translate([left, channel_end, 0])
                        cube([right - left, depth - channel_end, floor_back + heights[i]]);
                }
            }
        }
        translate([outlet_left, -eps, -eps])
            cube([outlet_width, wall + 2 * eps, front_lip + 2 * eps]);
    }
}

module dividers() {
    for (i = [0 : slots - 1])
        if (i < slots - 1)
            translate([slot_end(i), channel_end, 0])
                cube([
                    wall,
                    depth - channel_end - wall + 0.5,
                    floor_back + min(heights[i], heights[i + 1]) - 3
                ]);
}

module drain_spout() {
    overlap = wall + 0.5;
    back_height = 2.8 + 0.8 * overlap / outlet_length;
    ramp(outlet_left - wall, outlet_right + wall, -outlet_length, overlap, 2, back_height);

    for (x = [outlet_left - wall, outlet_right - 0.03])
        translate([x, -outlet_length, 0])
            cube([wall + 0.03, outlet_length + overlap, 8.5]);
}

module bottle_rails() {
    if (bottle_support_rails && slots >= 4)
        for (fraction = [0.22, 0.78])
            translate([slot_start(3) + fraction * widths[3] - 2.5, channel_end + 1, 0])
                cube([5, depth - channel_end - wall - 3, floor_back + 0.8]);
}

module cutout() {
    cylinder(h = wall + 2 * eps, r = hole_radius, $fn = hole_sides);
}

module rear_cutouts() {
    for (i = [0 : slots - 1]) {
        // Wide bays get two holes per row. Keep the cuts clear of corners and dividers.
        fractions = widths[i] >= 5 * hole_radius + 18 ? [0.24, 0.76] : [0.5];
        for (fraction = fractions, level = [0.43, 0.77]) {
            x = slot_start(i) + fraction * widths[i];
            rise = level * heights[i];
            edge_clearance = hole_radius + 2;
            corner_clearance = radius + hole_radius + 1;

            if (min(fraction, 1 - fraction) * widths[i] >= edge_clearance
                && (i != 0 || x >= corner_clearance)
                && (i != slots - 1 || width - x >= corner_clearance)
                && rise >= hole_radius + 3
                && heights[i] - rise >= edge_clearance
                && (level == 0.43 || 0.34 * heights[i] >= 2 * hole_radius + 2))
                translate([x, depth + eps, floor_back + rise])
                    rotate([90, 0, 0]) cutout();
        }
    }
}

module side_cutouts() {
    span = depth - channel_end;
    for (side = [0, 1], i = [0 : 4]) {
        fraction = 0.14 + 0.18 * i;
        distance = span * fraction;
        height = heights[side == 0 ? 0 : slots - 1];
        x = side == 0 ? -eps : width - wall - eps;

        if (distance >= max(0, radius - channel_end) + hole_radius + 2
            && span - distance >= radius + hole_radius + 2
            && 0.43 * height >= hole_radius + 2
            && (i % 2 == 0 || 0.18 * span >= 2 * hole_radius + 2))
            translate([x, channel_end + distance, floor_back + 0.57 * height])
                rotate([0, 90, 0]) cutout();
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
    if (cutout_shape != "none") {
        rear_cutouts();
        side_cutouts();
    }
}
