//! Localized Tailscale status for the Nooken widget.
//!
//! The host sends the connection state and two counts through [`Event::LocalResponse`].
//! The guest needs no machine names, addresses or access to the local client.

#![deny(missing_docs)]

use nooken_plugin_sdk::{Event, Input, NoContribution, Plugin, Reply, export_plugin};
use serde::Deserialize;

/// Converts the host's connection state and peer counts into a HUD line.
///
/// ```
/// use nooken_plugin_sdk::{Event, Input, Plugin};
/// use nooken_tailscale::Tailscale;
///
/// let response = Tailscale::on_event(Input {
///     event: Event::LocalResponse { body: Some(r#"{"state":"Running","online":1,"total":2}"#.into()) },
///     locale: None,
///     metrics: None,
/// });
/// assert_eq!(serde_json::to_value(response).unwrap(), serde_json::json!({"status": "1 of 2 online"}));
/// ```
///
/// This read-only guest has no commands for controlling the host.
///
/// ```compile_fail,E0308
/// use nooken_plugin_sdk::{Event, Input, Plugin};
/// use nooken_tailscale::Tailscale;
///
/// Tailscale::on_event(Input { event: Event::Command("disconnect"), locale: None, metrics: None });
/// ```
pub struct Tailscale;

impl Plugin for Tailscale {
    type Command = NoContribution;
    type Viewer = NoContribution;

    /// Replace stale readings on invalid responses and ignore unrelated events.
    fn on_event(input: Input<'_, NoContribution, NoContribution>) -> Option<Reply> {
        let Event::LocalResponse { body } = input.event else {
            return None;
        };
        let language = Language::from_locale(input.locale.as_deref());
        let status = body.as_deref().and_then(Status::parse).unwrap_or(Status::Unavailable);
        Some(Reply::new().status(status.label(language)))
    }
}

export_plugin!(Tailscale);

/// Languages available in the Nooken catalog and widget.
#[derive(Clone, Copy)]
enum Language {
    /// Default for absent or unsupported locales.
    English,
    /// Simplified Chinese.
    Chinese,
    /// Brazilian Portuguese.
    Portuguese,
}

impl Language {
    /// Accept both Godot locale names and language tags with region subtags.
    fn from_locale(locale: Option<&str>) -> Self {
        match locale.and_then(|tag| tag.split(['_', '-']).next()) {
            Some("zh") => Self::Chinese,
            Some("pt") => Self::Portuguese,
            _ => Self::English,
        }
    }

    /// Choose the short HUD label for this language.
    fn text(self, english: &str, chinese: &str, portuguese: &str) -> String {
        match self {
            Self::English => english,
            Self::Chinese => chinese,
            Self::Portuguese => portuguese,
        }
        .to_owned()
    }
}

/// Connection states that the widget can distinguish. Only a running client can report peers.
enum Status {
    /// A confirmed connection, excluding this device from both counts.
    Running {
        /// Visible peers reporting online.
        online: u32,
        /// All visible peers, including offline ones.
        total: u32,
    },
    /// The player disconnected this client.
    Stopped,
    /// Sign-in is required on the host.
    NeedsLogin,
    /// An administrator must approve this device.
    NeedsMachineAuth,
    /// A different user is running the client.
    InUseOtherUser,
    /// A connection is being established.
    Starting,
    /// The host is waiting for the first status check.
    Checking,
    /// The CLI could not be located.
    Missing,
    /// The CLI has no active configuration.
    NoState,
    /// The latest snapshot is absent or unreliable.
    Unavailable,
}

impl Status {
    /// Validate the bounded JSON object and discard stale peer counts outside the running state.
    fn parse(body: &str) -> Option<Self> {
        #[derive(Deserialize)]
        #[serde(deny_unknown_fields)]
        struct Snapshot<'input> {
            state: &'input str,
            online: u32,
            total: u32,
        }

        // Serde also accepts positional arrays for structs. Only accept the named host fields.
        if body.len() > 2048 || !body.trim_ascii_start().starts_with('{') {
            return None;
        }
        let Snapshot { state, online, total } = serde_json::from_str(body).ok()?;
        if online > total {
            return None;
        }
        Some(match state {
            "Running" => Self::Running { online, total },
            "Stopped" => Self::Stopped,
            "NeedsLogin" => Self::NeedsLogin,
            "NeedsMachineAuth" => Self::NeedsMachineAuth,
            "InUseOtherUser" => Self::InUseOtherUser,
            "Starting" => Self::Starting,
            "Checking" => Self::Checking,
            "Missing" => Self::Missing,
            "NoState" => Self::NoState,
            _ => Self::Unavailable,
        })
    }

    /// Format a single line that fits the SDK's 80-character status limit.
    fn label(self, language: Language) -> String {
        match self {
            Self::Running { total: 0, .. } => language.text("No other devices", "没有其他设备", "Sem outros dispositivos"),
            Self::Running { online, total } => match language {
                Language::English => format!("{online} of {total} online"),
                Language::Chinese => format!("{online}/{total} 台在线"),
                Language::Portuguese => format!("{online} de {total} online"),
            },
            Self::Stopped => language.text("Disconnected", "已断开", "Desconectado"),
            Self::NeedsLogin => language.text("Sign-in needed", "请登录", "Faça login"),
            Self::NeedsMachineAuth => language.text("Approval needed", "等待批准", "Aguardando aprovação"),
            Self::InUseOtherUser => language.text("In use by another account", "其他账号使用中", "Em uso por outra conta"),
            Self::Starting => language.text("Connecting…", "正在连接…", "Conectando…"),
            Self::Checking => language.text("Checking…", "正在检查…", "Verificando…"),
            Self::Missing => language.text("Install Tailscale", "请安装 Tailscale", "Instale o Tailscale"),
            Self::NoState => language.text("Not ready", "尚未就绪", "Ainda não está pronto"),
            Self::Unavailable => language.text("Unavailable", "暂不可用", "Indisponível"),
        }
    }
}

#[cfg(test)]
mod tests;
