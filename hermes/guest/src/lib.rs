use nooken_plugin_sdk::{
    Event, Input, NoContribution, Plugin, Reply, Visitor, VisitorState, contribution_ids,
    export_plugin,
};
use serde::Deserialize;

contribution_ids! {
    enum Command { OpenDashboard = "open-dashboard" }
}

#[derive(Clone, Copy, Deserialize)]
#[serde(rename_all = "snake_case")]
enum Phase {
    Idle,
    Thinking,
    Working,
    Speaking,
    Attention,
}

impl From<Phase> for VisitorState {
    fn from(phase: Phase) -> Self {
        match phase {
            Phase::Idle => Self::Ready,
            Phase::Thinking => Self::Thinking,
            Phase::Working => Self::Working,
            Phase::Speaking => Self::Replying,
            Phase::Attention => Self::Attention,
        }
    }
}

#[derive(Deserialize)]
struct Helper {
    id: String,
    phase: Phase,
}

#[derive(Deserialize)]
struct Activity {
    protocol: u8,
    phase: Phase,
    helpers: Vec<Helper>,
    notice: Option<String>,
}

fn show_activity(body: Option<&str>) -> Reply {
    let activity = body
        .and_then(|json| serde_json::from_str::<Activity>(json).ok())
        .filter(|snapshot| snapshot.protocol == 1);
    let phase = activity
        .as_ref()
        .map_or(Phase::Idle, |snapshot| snapshot.phase);
    let mut visitors = vec![Visitor {
        id: "hermes".into(),
        state: phase.into(),
        helper: false,
    }];
    if let Some(snapshot) = activity {
        visitors.extend(snapshot.helpers.into_iter().take(3).map(|helper| Visitor {
            id: format!("helper_{}", helper.id),
            state: helper.phase.into(),
            helper: true,
        }));
        let reply = Reply::new().visitors(visitors).clear_status();
        return match snapshot.notice {
            Some(notice) => reply.notice(notice),
            None => reply,
        };
    }
    Reply::new()
        .visitors(visitors)
        .status("Waiting for the Hermes companion")
}

struct Hermes;

impl Plugin for Hermes {
    type Command = Command;
    type Viewer = NoContribution;

    fn on_event(input: Input<'_, Command, NoContribution>) -> Option<Reply> {
        match input.event {
            Event::Enabled => Some(show_activity(None)),
            Event::LocalResponse { body } => Some(show_activity(body.as_deref())),
            Event::Command(Command::OpenDashboard) => Some(Reply::new().open_local_page()),
            _ => None,
        }
    }
}

export_plugin!(Hermes);
