//! Format the printer's HUD detail from the readings sent by the Nooken host.

use nooken::{Event, Input, NoContribution, Plugin, Reply, export_plugin};
use serde::Deserialize;

#[derive(Deserialize)]
struct Reading<'a> {
    has_job: bool,
    layer: i64,
    layers: i64,
    elapsed: &'a str,
    bed_temperature: Option<i64>,
}

impl Reading<'_> {
    fn detail(&self) -> String {
        if self.has_job {
            if self.layer > 0 {
                return if self.layers > 0 {
                    format!("Layer {} of {}", self.layer, self.layers)
                } else {
                    format!("Layer {}", self.layer)
                };
            }
            if self.layers > 0 {
                return format!("{} layers", self.layers);
            }
            if !self.elapsed.is_empty() {
                return format!("{} elapsed", self.elapsed);
            }
        }
        self.bed_temperature
            .map_or_else(String::new, |temperature| format!("Bed {temperature} °C"))
    }
}

struct Snapmaker;

impl Plugin for Snapmaker {
    type Command = NoContribution;
    type Viewer = NoContribution;

    fn on_event(input: Input<'_, NoContribution, NoContribution>) -> Option<Reply> {
        let Event::LocalResponse { body: Some(body) } = input.event else {
            return None;
        };
        let reading: Reading<'_> = serde_json::from_str(&body).ok()?;
        Some(Reply::new().status(reading.detail()))
    }
}

export_plugin!(Snapmaker);

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;

    fn detail(body: &str) -> Option<serde_json::Value> {
        Snapmaker::on_event(Input {
            event: Event::LocalResponse {
                body: Some(body.into()),
            },
            locale: None,
            metrics: None,
        })
        .map(|reply| serde_json::to_value(reply).unwrap())
    }

    #[test]
    fn job_details_prefer_layers_then_elapsed_time() {
        for (layer, layers, elapsed, expected) in [
            (7, 20, "1m 08s", "Layer 7 of 20"),
            (7, 0, "1m 08s", "Layer 7"),
            (0, 20, "1m 08s", "20 layers"),
            (0, 0, "1m 08s", "1m 08s elapsed"),
            (0, 0, "", "Bed 60 °C"),
        ] {
            let reading = json!({
                "has_job": true, "layer": layer, "layers": layers,
                "elapsed": elapsed, "bed_temperature": 60,
            });
            assert_eq!(
                detail(&reading.to_string()),
                Some(json!({ "status": expected }))
            );
        }
    }

    #[test]
    fn idle_and_missing_readings_do_not_show_old_job_details() {
        let mut reading = json!({
            "has_job": false, "layer": 7, "layers": 20,
            "elapsed": "1m 08s", "bed_temperature": 40,
        });
        assert_eq!(
            detail(&reading.to_string()),
            Some(json!({ "status": "Bed 40 °C" }))
        );
        reading["bed_temperature"] = serde_json::Value::Null;
        assert_eq!(detail(&reading.to_string()), Some(json!({ "status": "" })));
        assert_eq!(detail("{}"), None);
    }
}
