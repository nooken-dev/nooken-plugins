//! Builder contributions for Christmas in Nooken.

use nooken_plugin_sdk::{
    BuilderCollection, BuilderLayout, BuilderPiece, Event, Input, NoContribution, Plugin, Reply,
    export_plugin,
};

struct Christmas;

impl Plugin for Christmas {
    type Command = NoContribution;
    type Viewer = NoContribution;

    fn on_event(input: Input<'_, NoContribution, NoContribution>) -> Option<Reply> {
        match input.event {
            Event::Enabled => Some(Reply::new().builder_collection(COLLECTION)),
            _ => None,
        }
    }
}

export_plugin!(Christmas);

const COLLECTION: BuilderCollection = BuilderCollection {
    terms: "holiday xmas winter christmas",
    search: &[
        (
            "christmas_tree",
            "fir pine evergreen tinsel ornaments lights",
        ),
        ("gingerbread_house", "gingerbread cookie house home cottage"),
        ("winter_chalet", "snow house home cabin cottage"),
        ("stocking_hearth", "fireplace mantel stockings candles"),
        ("snowman", "snowman snow man"),
        ("snowflake_rug", "carpet mat woven"),
        ("reindeer", "deer animal"),
        ("holiday_gifts", "presents parcels"),
        ("winter_lantern", "lamp street light"),
        ("light_garland", "wall string garland bulbs"),
        ("tabletop_fir", "miniature tree"),
        ("bauble_stand", "baubles ornament balls"),
        ("holiday_cocoa", "chocolate mug marshmallows"),
        ("cookie_plate", "gingerbread biscuits cookies"),
        ("toy_train", "train railway"),
        ("new_year_stars", "new year fireworks sparkler fountain"),
        ("midnight_clock", "new year grandfather clock pendulum"),
    ],
    layouts: &[
        BuilderLayout {
            id: "christmas_square",
            pieces: &[
                piece("christmas_tree", 0, 0, 0),
                piece("gingerbread_house", -5080, -2180, 170),
                piece("winter_chalet", 5080, -2180, -170),
                piece("winter_lantern", -3080, 1870, 120),
                piece("winter_lantern", 3080, 1870, -120),
                piece("reindeer", -1690, 1530, 580),
                piece("snowman", 1760, 1240, -370),
                piece("holiday_gifts", 170, 1510, -180),
            ],
        },
        BuilderLayout {
            id: "christmas_cocoa",
            pieces: &[
                piece("snowflake_rug", 0, 0, 0),
                piece("sleigh_sofa", 0, -1120, 0),
                piece("yule_table", 0, 650, 0),
                piece("holly_chair", -1840, -110, 1090),
                mounted("tabletop_fir", -590, -110, 180, 2),
                mounted("cookie_plate", 30, 70, 0, 2),
                mounted("holiday_cocoa", 672, 186, -240, 2),
                mounted("gingerbread", 563, -223, -310, 2),
            ],
        },
        BuilderLayout {
            id: "christmas_eve",
            pieces: &[
                piece("midnight_clock", 0, 0, 0),
                piece("new_year_stars", -1280, -120, 0),
                piece("new_year_stars", 1280, -120, 0),
                piece("holiday_gifts", 220, 920, -180),
            ],
        },
    ],
};

const fn piece(kind: &'static str, x: i32, z: i32, yaw: i32) -> BuilderPiece {
    BuilderPiece {
        kind,
        x,
        z,
        yaw,
        support: None,
    }
}

const fn mounted(kind: &'static str, x: i32, z: i32, yaw: i32, support: usize) -> BuilderPiece {
    BuilderPiece {
        support: Some(support),
        ..piece(kind, x, z, yaw)
    }
}
