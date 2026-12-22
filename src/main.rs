// Made by Nordan
use iced::widget::{center, text};
use iced::{Element, Size, window};

#[derive(Default)]
struct App;

#[derive(Debug, Clone)]
enum Message {}

impl App {
    fn update(&mut self, message: Message) {
        match message {}
    }

    fn view(&self) -> Element<'_, Message> {
        center(text("AppleCraft").size(28)).into()
    }
}

fn main() -> iced::Result {
    iced::application(App::default, App::update, App::view)
        .title("AppleCraft")
        .window(window::Settings {
            size: Size::new(1100.0, 720.0),
            min_size: Some(Size::new(800.0, 560.0)),
            position: window::Position::Centered,
            ..Default::default()
        })
        .run()
}
