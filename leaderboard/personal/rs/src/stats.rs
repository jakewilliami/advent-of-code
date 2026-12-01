use chrono;

#[derive(Debug)]
pub enum Integer {
    Some(usize),
    Missing,
    Unknown,
}

#[derive(Debug)]
pub enum Duration {
    Some(chrono::Duration),
    OverOneDay,
    Missing,
    Unknown,
}

#[derive(Debug, Clone)]
pub struct Date {
    pub day: usize,
    pub year: usize,
}

#[derive(Debug)]
pub struct DayPartStats {
    #[allow(dead_code)]
    pub date: Date,
    #[allow(dead_code)]
    pub part: usize,
    pub time: Duration,
}

#[derive(Debug)]
pub struct DayStats {
    pub date: Date,
    pub parts: [DayPartStats; 2],
}
