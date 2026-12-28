//! Exercise the same typed events and serialized replies as the host.

use super::*;
use serde_json::json;

/// Dispatch a local client snapshot and inspect the entire effect sent to Nooken.
fn response(body: Option<&str>, locale: Option<&str>) -> serde_json::Value {
    let input = Input {
        event: Event::LocalResponse {
            body: body.map(Into::into),
        },
        locale: locale.map(Into::into),
        metrics: None,
    };
    serde_json::to_value(Tailscale::on_event(input)).unwrap()
}

#[test]
fn running_reports_the_fraction_of_other_devices_online() {
    let body = r#"{"state":"Running","online":1,"total":2}"#;
    assert_eq!(response(Some(body), None), json!({"status":"1 of 2 online"}));
}

#[test]
fn a_single_device_tailnet_has_no_other_devices() {
    let body = r#"{"state":"Running","online":0,"total":0}"#;
    assert_eq!(response(Some(body), Some("en")), json!({"status":"No other devices"}));
}

#[test]
fn offline_peers_are_distinct_from_an_empty_tailnet() {
    let body = r#"{"state":"Running","online":0,"total":3}"#;
    assert_eq!(response(Some(body), Some("en_US")), json!({"status":"0 of 3 online"}));
}

#[test]
fn large_counts_fit_the_host_status_limit() {
    let body = r#"{"state":"Running","online":4294967295,"total":4294967295}"#;
    assert_eq!(response(Some(body), None), json!({"status":"4294967295 of 4294967295 online"}));
}

#[test]
fn a_disconnected_client_never_shows_old_counts() {
    let body = r#"{"state":"Stopped","online":1,"total":2}"#;
    assert_eq!(response(Some(body), None), json!({"status":"Disconnected"}));
}

#[test]
fn client_states_explain_the_next_step() {
    for (state, expected) in [
        ("NeedsLogin", "Sign-in needed"),
        ("NeedsMachineAuth", "Approval needed"),
        ("InUseOtherUser", "In use by another account"),
        ("Starting", "Connecting…"),
        ("Checking", "Checking…"),
        ("Missing", "Install Tailscale"),
        ("NoState", "Not ready"),
    ] {
        let body = json!({"state":state, "online":0, "total":0}).to_string();
        assert_eq!(response(Some(&body), None), json!({"status":expected}), "{state}");
    }
}

#[test]
fn missing_or_invalid_snapshots_clear_previous_readings() {
    for body in [
        None,
        Some(""),
        Some("{"),
        Some(r#"["Running",1,2]"#),
        Some(r#"{"state":"Running","online":-1,"total":2}"#),
        Some(r#"{"state":"Running","online":3,"total":2}"#),
        Some(r#"{"state":"Running","online":1.5,"total":2}"#),
        Some(r#"{"state":"Running","online":1,"total":4294967296}"#),
        Some(r#"{"state":"Running","total":2}"#),
        Some(r#"{"state":"Running","online":1,"total":2,"other":"private"}"#),
        Some(r#"{"state":"Unknown","online":1,"total":2}"#),
        Some(r#"{"state":"Unavailable","online":0,"total":0}"#),
    ] {
        assert_eq!(response(body, None), json!({"status":"Unavailable"}), "{body:?}");
    }
}

#[test]
fn accepts_the_sdk_body_limit_and_rejects_larger_snapshots() {
    let body = r#"{"state":"Running","online":1,"total":2}"#;
    assert_eq!(response(Some(&format!("{body:2048}")), None), json!({"status":"1 of 2 online"}));
    assert_eq!(response(Some(&format!("{body:2049}")), None), json!({"status":"Unavailable"}));
}

#[test]
fn sdk_locale_selects_localized_peer_counts() {
    let body = r#"{"state":"Running","online":1,"total":2}"#;
    for (locale, expected) in [("pt_BR", "1 de 2 online"), ("zh_CN", "1/2 台在线"), ("fr", "1 of 2 online")] {
        assert_eq!(response(Some(body), Some(locale)), json!({"status":expected}), "{locale}");
    }
}

#[test]
fn locale_also_applies_when_a_snapshot_fails() {
    assert_eq!(response(None, Some("pt-BR")), json!({"status":"Indisponível"}));
    assert_eq!(response(None, Some("zh_Hans_CN")), json!({"status":"暂不可用"}));
}

#[test]
fn no_effect_for_unrelated_events() {
    let input = Input {
        event: Event::Interval,
        locale: None,
        metrics: None,
    };
    assert!(Tailscale::on_event(input).is_none());
}
