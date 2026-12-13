use crate::Check;
use crate::areas;
use crate::repo::Repo;

pub fn checks(repo: &Repo) -> Result<Vec<Check>, String> {
    let paths = repo.changed(&["--cached"])?;
    Ok(Check::ALL
        .into_iter()
        .filter(|check| !check.builds() && areas::touched(check.area(), &paths))
        .collect())
}
