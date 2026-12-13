use crate::areas::{self, Area};
use crate::repo::Repo;

pub fn areas(repo: &Repo, base: &str) -> Result<String, String> {
    let paths = repo.changed(&[base, "HEAD"])?;
    Ok(Area::ALL
        .into_iter()
        .map(|area| format!("{}={}\n", area.name(), areas::touched(area, &paths)))
        .collect())
}
