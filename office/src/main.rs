use nooken_plugin_sdk::location::{Environment, Floor, Furnishing, Location};

fn location() -> Location {
    Location {
        id: "office".into(),
        name: "Office".into(),
        entrance: "reception".into(),
        environment: Environment::Waterfront,
        floors: vec![
            Floor {
                id: "reception".into(),
                name: "1 · Reception".into(),
                description: "Open desks, Tide and Cove offices, boardroom, copy centre, kitchen and washrooms.".into(),
                size: [16, 12],
                spawn: [0., 9.],
                elevator_to: Some("studio".into()),
                furnishings: furnishings(include_str!("reception.json")),
            },
            Floor {
                id: "studio".into(),
                name: "2 · Studio".into(),
                description: "Project gallery, maker lab, screening room, library, lounge and washrooms.".into(),
                size: [16, 12],
                spawn: [0., 9.],
                elevator_to: Some("reception".into()),
                furnishings: furnishings(include_str!("studio.json")),
            },
        ],
    }
}

fn furnishings(json: &str) -> Vec<Furnishing> {
    serde_json::from_str(json).expect("Office floor furnishings")
}

fn main() -> serde_json::Result<()> {
    serde_json::to_writer(std::io::stdout().lock(), &location())
}
